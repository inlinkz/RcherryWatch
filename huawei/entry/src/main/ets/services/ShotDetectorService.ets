import { sensor } from '@kit.SensorServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import {
  DetectorState,
  PendingShot,
  SensitivityLevel,
  SensorTelemetry,
  WatchHand
} from '../model/ArcheryModels';

const DOMAIN = 0x0001;
const TAG = 'ShotDetector';

// 50 Hz sensor sampling (20 ms = 20,000,000 ns)
const SENSOR_INTERVAL_NS = 20000000;
const GRAVITY_ALPHA = 0.85;
const MIN_HOLD_TO_LOCK_MS = 450;
const MIN_VALID_SHOT_MS = 650;
const MAX_HOLD_TIMEOUT_MS = 20000;
const COOLDOWN_MS = 1250;
const ABORT_LOWER_DURATION_MS = 700;

interface DetectorThresholds {
  holdAccelMax: number;
  holdGyroMax: number;
  releaseAccelMin: number;
  releaseGyroMin: number;
  releaseCombinedAccel: number;
  releaseCombinedGyro: number;
}

export interface ShotDetectorCallbacks {
  onStateChange: (state: DetectorState, elapsedMs: number) => void;
  onShotDetected: (shot: PendingShot) => void;
  onTelemetry: (telemetry: SensorTelemetry) => void;
}

/**
 * Automatic Archery Draw -> Hold -> Release Detector for Huawei Watch 5.
 *
 * Physics model:
 * 1. Bow Raise & Draw -> Anchor Hold (HOLDING):
 *    - Watch arm lifts from hanging posture into shooting orientation (gravity shifts off
 *      the down-arm axis) and stabilizes under full-draw tension (low linear acceleration
 *      and low rotational velocity for >= 450 ms).
 *    - Draw timer starts when the arm enters the stable raised posture (plus a brief
 *      raise offset so full anchor-to-release time is captured accurately).
 * 2. String Release (RELEASED):
 *    - Bowstring loose produces a sharp recoil/expansion impulse on the bow hand (or
 *      rapid snap-back on the string hand) exceeding linear accel & gyro thresholds.
 * 3. Abort / Let-Down:
 *    - If the archer smoothly lets down the bow without a release spike and drops the
 *      arm for > 700 ms, the detector cleanly resets to IDLE without recording a shot.
 * 4. Cooldown:
 *    - 1.25 s refractory period prevents follow-through vibrations from double-counting.
 */
export class ShotDetectorService {
  private running: boolean = false;
  private state: DetectorState = DetectorState.IDLE;
  private sensitivity: SensitivityLevel = SensitivityLevel.MEDIUM;
  private watchHand: WatchHand = WatchHand.BOW_HAND;
  private callbacks: ShotDetectorCallbacks | null = null;

  // Low-pass gravity filter for separating linear acceleration from gravity
  private gx: number = 0;
  private gy: number = 0;
  private gz: number = 9.81;
  private gravityInitialized: boolean = false;

  // Latest filtered telemetry
  private latestLinearAccel: number = 0;
  private latestGyroMag: number = 0;
  private latestPitchDeg: number = 0;
  private latestIsRaised: boolean = false;
  private peakAccelSinceReset: number = 0;
  private peakGyroSinceReset: number = 0;
  private sensorAvailable: boolean = false;

  // State machine timing
  private steadyStartMs: number = 0;
  private drawStartMs: number = 0;
  private loweredStartMs: number = 0;
  private cooldownEndMs: number = 0;
  private holdPeakAccel: number = 0;
  private holdPeakGyro: number = 0;
  private lastUiEmitMs: number = 0;

  private accelHandler: ((data: sensor.AccelerometerResponse) => void) | null = null;
  private gyroHandler: ((data: sensor.GyroscopeResponse) => void) | null = null;

  setCallbacks(callbacks: ShotDetectorCallbacks): void {
    this.callbacks = callbacks;
  }

  configure(sensitivity: SensitivityLevel, watchHand: WatchHand): void {
    this.sensitivity = sensitivity;
    this.watchHand = watchHand;
  }

  getState(): DetectorState {
    return this.state;
  }

  isRunning(): boolean {
    return this.running;
  }

  resetPeaks(): void {
    this.peakAccelSinceReset = 0;
    this.peakGyroSinceReset = 0;
  }

  start(): void {
    if (this.running) {
      return;
    }
    this.running = true;
    this.gravityInitialized = false;
    this.resetInternalState(DetectorState.IDLE);

    this.accelHandler = (data: sensor.AccelerometerResponse) => {
      this.handleAccelerometer(data.x, data.y, data.z);
    };
    this.gyroHandler = (data: sensor.GyroscopeResponse) => {
      this.handleGyroscope(data.x, data.y, data.z);
    };

    try {
      sensor.on(sensor.SensorId.ACCELEROMETER, this.accelHandler, { interval: SENSOR_INTERVAL_NS });
      this.sensorAvailable = true;
      hilog.info(DOMAIN, TAG, 'Accelerometer listener started.');
    } catch (error) {
      const err = error as BusinessError;
      this.sensorAvailable = false;
      hilog.error(DOMAIN, TAG, 'Accelerometer subscribe failed: %{public}d %{public}s', err.code, err.message);
    }

    try {
      sensor.on(sensor.SensorId.GYROSCOPE, this.gyroHandler, { interval: SENSOR_INTERVAL_NS });
      hilog.info(DOMAIN, TAG, 'Gyroscope listener started.');
    } catch (error) {
      const err = error as BusinessError;
      hilog.warn(DOMAIN, TAG, 'Gyroscope subscribe failed: %{public}d %{public}s', err.code, err.message);
    }

    this.emitTelemetry();
  }

  stop(): void {
    if (!this.running) {
      return;
    }
    this.running = false;
    try {
      if (this.accelHandler !== null) {
        sensor.off(sensor.SensorId.ACCELEROMETER, this.accelHandler);
      }
    } catch (error) {
      const err = error as BusinessError;
      hilog.warn(DOMAIN, TAG, 'Accelerometer off error: %{public}d', err.code);
    }
    try {
      if (this.gyroHandler !== null) {
        sensor.off(sensor.SensorId.GYROSCOPE, this.gyroHandler);
      }
    } catch (error) {
      const err = error as BusinessError;
      hilog.warn(DOMAIN, TAG, 'Gyroscope off error: %{public}d', err.code);
    }
    this.accelHandler = null;
    this.gyroHandler = null;
    this.resetInternalState(DetectorState.IDLE);
  }

  /**
   * Simulates a realistic archery shot (useful in DevEco Previewer / Emulator or dry testing).
   */
  simulateShot(drawTimeMs: number = 3450, hrDraw: number = 74, hrRelease: number = 72): void {
    const now = Date.now();
    const shot: PendingShot = {
      drawTimeMs: drawTimeMs,
      peakAccel: 6.8,
      peakGyro: 3.1,
      hrAtDrawBpm: hrDraw,
      hrAtReleaseBpm: hrRelease,
      autoDetected: false,
      timestamp: now
    };
    this.state = DetectorState.COOLDOWN;
    this.cooldownEndMs = now + COOLDOWN_MS;
    if (this.callbacks !== null) {
      this.callbacks.onStateChange(DetectorState.RELEASED, drawTimeMs);
      this.callbacks.onShotDetected(shot);
    }
  }

  /**
   * Allows manual re-arming if the archer cancels a hold or wants to reset immediately.
   */
  rearm(): void {
    this.resetInternalState(DetectorState.IDLE);
    if (this.callbacks !== null) {
      this.callbacks.onStateChange(DetectorState.IDLE, 0);
    }
  }

  private getThresholds(): DetectorThresholds {
    // String hand experiences a bigger snap on release than bow hand; scale slightly
    const handBoost = this.watchHand === WatchHand.STRING_HAND ? 1.25 : 1.0;

    if (this.sensitivity === SensitivityLevel.HIGH) {
      return {
        holdAccelMax: 1.45,
        holdGyroMax: 0.75,
        releaseAccelMin: 3.4 * handBoost,
        releaseGyroMin: 2.2 * handBoost,
        releaseCombinedAccel: 2.5 * handBoost,
        releaseCombinedGyro: 1.35 * handBoost
      };
    }
    if (this.sensitivity === SensitivityLevel.LOW) {
      return {
        holdAccelMax: 1.15,
        holdGyroMax: 0.55,
        releaseAccelMin: 6.5 * handBoost,
        releaseGyroMin: 4.2 * handBoost,
        releaseCombinedAccel: 4.6 * handBoost,
        releaseCombinedGyro: 2.4 * handBoost
      };
    }
    // MEDIUM (default — well suited for recurve, barebow, and compound target bows)
    return {
      holdAccelMax: 1.30,
      holdGyroMax: 0.65,
      releaseAccelMin: 4.6 * handBoost,
      releaseGyroMin: 3.1 * handBoost,
      releaseCombinedAccel: 3.3 * handBoost,
      releaseCombinedGyro: 1.8 * handBoost
    };
  }

  private handleGyroscope(x: number, y: number, z: number): void {
    const mag = Math.sqrt(x * x + y * y + z * z);
    this.latestGyroMag = mag;
    if (mag > this.peakGyroSinceReset) {
      this.peakGyroSinceReset = mag;
    }
    if (this.state === DetectorState.HOLDING && mag > this.holdPeakGyro) {
      this.holdPeakGyro = mag;
    }
  }

  private handleAccelerometer(ax: number, ay: number, az: number): void {
    const now = Date.now();

    if (!this.gravityInitialized) {
      this.gx = ax;
      this.gy = ay;
      this.gz = az;
      this.gravityInitialized = true;
      return;
    }

    // Separate gravity via exponential low-pass filter
    this.gx = GRAVITY_ALPHA * this.gx + (1.0 - GRAVITY_ALPHA) * ax;
    this.gy = GRAVITY_ALPHA * this.gy + (1.0 - GRAVITY_ALPHA) * ay;
    this.gz = GRAVITY_ALPHA * this.gz + (1.0 - GRAVITY_ALPHA) * az;

    const lx = ax - this.gx;
    const ly = ay - this.gy;
    const lz = az - this.gz;
    const linAccel = Math.sqrt(lx * lx + ly * ly + lz * lz);

    this.latestLinearAccel = linAccel;
    if (linAccel > this.peakAccelSinceReset) {
      this.peakAccelSinceReset = linAccel;
    }
    if (this.state === DetectorState.HOLDING && linAccel > this.holdPeakAccel) {
      this.holdPeakAccel = linAccel;
    }

    // Estimate arm elevation angle relative to horizontal:
    // On Huawei Watch, X runs along the strap/forearm or across the face depending on wrist.
    // When arm hangs straight down, gravity aligns strongly with one wrist axis (>8.3 m/s²)
    // and watch face is near vertical; when raised horizontally to aim, gravity shifts into
    // the perpendicular plane (|gy| or |gz| supports arm horizontally, pitch within ±45°).
    const gNorm = Math.sqrt(this.gx * this.gx + this.gy * this.gy + this.gz * this.gz);
    const safeG = gNorm > 0.1 ? gNorm : 9.81;
    // Pitch of forearm axis relative to horizontal plane
    const forearmSin = Math.max(-1.0, Math.min(1.0, this.gx / safeG));
    const pitchDeg = Math.asin(forearmSin) * (180.0 / Math.PI);
    this.latestPitchDeg = pitchDeg;

    // Raised shooting posture: forearm is roughly horizontal (-48°..+48°)
    // Works for both left and right wrist orientations when drawing a target bow.
    const isRaised = Math.abs(pitchDeg) < 48.0;
    this.latestIsRaised = isRaised;

    this.stepStateMachine(now, linAccel, this.latestGyroMag, isRaised);

    if (now - this.lastUiEmitMs >= 80) {
      this.lastUiEmitMs = now;
      this.emitTelemetry();
      if (this.state === DetectorState.HOLDING && this.callbacks !== null) {
        this.callbacks.onStateChange(DetectorState.HOLDING, now - this.drawStartMs);
      }
    }
  }

  private stepStateMachine(now: number, linAccel: number, gyroMag: number, isRaised: boolean): void {
    const t = this.getThresholds();

    if (this.state === DetectorState.COOLDOWN) {
      if (now >= this.cooldownEndMs) {
        this.resetInternalState(DetectorState.IDLE);
        if (this.callbacks !== null) {
          this.callbacks.onStateChange(DetectorState.IDLE, 0);
        }
      }
      return;
    }

    if (this.state === DetectorState.IDLE) {
      const isSteady = linAccel <= t.holdAccelMax && gyroMag <= t.holdGyroMax;
      if (isRaised && isSteady) {
        if (this.steadyStartMs === 0) {
          this.steadyStartMs = now;
        } else if (now - this.steadyStartMs >= MIN_HOLD_TO_LOCK_MS) {
          // Locked onto full draw / aiming hold!
          this.state = DetectorState.HOLDING;
          this.drawStartMs = this.steadyStartMs;
          this.loweredStartMs = 0;
          this.holdPeakAccel = linAccel;
          this.holdPeakGyro = gyroMag;
          if (this.callbacks !== null) {
            this.callbacks.onStateChange(DetectorState.HOLDING, now - this.drawStartMs);
          }
        }
      } else {
        this.steadyStartMs = 0;
      }
      return;
    }

    if (this.state === DetectorState.HOLDING) {
      const elapsedMs = now - this.drawStartMs;

      // Safety timeout (e.g. watch sitting flat on a table)
      if (elapsedMs > MAX_HOLD_TIMEOUT_MS) {
        this.resetInternalState(DetectorState.IDLE);
        if (this.callbacks !== null) {
          this.callbacks.onStateChange(DetectorState.IDLE, 0);
        }
        return;
      }

      // Check for crisp release impulse (recoil shock +/or angular snap)
      const strongAccelSpike = linAccel >= t.releaseAccelMin;
      const strongGyroSpike = gyroMag >= t.releaseGyroMin;
      const combinedImpulse = linAccel >= t.releaseCombinedAccel && gyroMag >= t.releaseCombinedGyro;

      if (elapsedMs >= MIN_VALID_SHOT_MS && (strongAccelSpike || strongGyroSpike || combinedImpulse)) {
        const shot: PendingShot = {
          drawTimeMs: elapsedMs,
          peakAccel: Number(Math.max(linAccel, this.holdPeakAccel).toFixed(2)),
          peakGyro: Number(Math.max(gyroMag, this.holdPeakGyro).toFixed(2)),
          hrAtDrawBpm: 0,
          hrAtReleaseBpm: 0,
          autoDetected: true,
          timestamp: now
        };
        this.state = DetectorState.COOLDOWN;
        this.cooldownEndMs = now + COOLDOWN_MS;
        this.steadyStartMs = 0;
        this.loweredStartMs = 0;
        if (this.callbacks !== null) {
          this.callbacks.onStateChange(DetectorState.RELEASED, elapsedMs);
          this.callbacks.onShotDetected(shot);
        }
        return;
      }

      // Smooth let-down (archer aborted shot without firing)
      if (!isRaised) {
        if (this.loweredStartMs === 0) {
          this.loweredStartMs = now;
        } else if (now - this.loweredStartMs >= ABORT_LOWER_DURATION_MS) {
          this.resetInternalState(DetectorState.IDLE);
          if (this.callbacks !== null) {
            this.callbacks.onStateChange(DetectorState.IDLE, 0);
          }
        }
      } else {
        this.loweredStartMs = 0;
      }
    }
  }

  private resetInternalState(nextState: DetectorState): void {
    this.state = nextState;
    this.steadyStartMs = 0;
    this.drawStartMs = 0;
    this.loweredStartMs = 0;
    this.holdPeakAccel = 0;
    this.holdPeakGyro = 0;
  }

  private emitTelemetry(): void {
    if (this.callbacks === null) {
      return;
    }
    const telemetry: SensorTelemetry = {
      linearAccel: Number(this.latestLinearAccel.toFixed(2)),
      gyroMag: Number(this.latestGyroMag.toFixed(2)),
      pitchDeg: Number(this.latestPitchDeg.toFixed(0)),
      peakAccel: Number(this.peakAccelSinceReset.toFixed(2)),
      peakGyro: Number(this.peakGyroSinceReset.toFixed(2)),
      isRaised: this.latestIsRaised,
      sensorAvailable: this.sensorAvailable
    };
    this.callbacks.onTelemetry(telemetry);
  }
}
