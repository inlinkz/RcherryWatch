import { sensor } from '@kit.SensorServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import {
  DetectorState,
  GravityVector,
  HandCalibration,
  PendingShot,
  SensitivityLevel,
  SensorTelemetry,
  WatchHand
} from '../model/ArcheryModels';
import {
  ABORT_LOWER_DURATION_MS,
  CALIBRATED_ANCHOR_EXIT_ANGLE_DEG,
  CALIBRATED_ANCHOR_MAX_ANGLE_DEG,
  COOLDOWN_MS,
  DRAW_MOTION_WINDOW_MS,
  getDetectorThresholds,
  GRAVITY_ALPHA,
  MAX_HOLD_TIMEOUT_MS,
  MIN_DRAW_MOTION_ACCEL,
  MIN_DRAW_MOTION_ANGLE_DEG,
  MIN_DRAW_MOTION_GYRO,
  MIN_HOLD_TO_LOCK_MS,
  MIN_VALID_SHOT_MS,
  UI_EMIT_INTERVAL_MS,
  UNCALIBRATED_MAX_FLAT_GZ_RATIO,
  UNCALIBRATED_MAX_HANGING_GX_RATIO
} from './ShotDetectorConfig.generated';

const DOMAIN = 0x0001;
const TAG = 'ShotDetector';

// 50 Hz sensor sampling (20 ms = 20,000,000 ns)
const SENSOR_INTERVAL_NS = 20000000;

export interface ShotDetectorCallbacks {
  onStateChange: (state: DetectorState, elapsedMs: number) => void;
  onShotDetected: (shot: PendingShot) => void;
  onTelemetry: (telemetry: SensorTelemetry) => void;
}

function normalizeVec(x: number, y: number, z: number): GravityVector {
  const n = Math.sqrt(x * x + y * y + z * z);
  if (n < 1e-6) {
    return { x: 0, y: 0, z: 1 };
  }
  return { x: x / n, y: y / n, z: z / n };
}

function angleDegBetween(a: GravityVector, b: GravityVector): number {
  const dot = Math.max(-1.0, Math.min(1.0, a.x * b.x + a.y * b.y + a.z * b.z));
  return Math.acos(dot) * (180.0 / Math.PI);
}

/**
 * Automatic Archery Draw -> Anchor -> Release Detector for Huawei Watch 5.
 * Uses constants & thresholds generated from `RcherryWatch/shared/shot_detector_spec.json`
 * for exact parity with Apple Watch `ShotDetectorEngine.swift`.
 */
export class ShotDetectorService {
  private running: boolean = false;
  private state: DetectorState = DetectorState.IDLE;
  private sensitivity: SensitivityLevel = SensitivityLevel.MEDIUM;
  private watchHand: WatchHand = WatchHand.BOW_HAND;
  private calibration: HandCalibration | undefined = undefined;
  private callbacks: ShotDetectorCallbacks | null = null;

  // Low-pass gravity filter for separating linear acceleration from gravity
  private gx: number = 0;
  private gy: number = 0;
  private gz: number = 9.81;
  private gravityInitialized: boolean = false;

  // Draw-transition tracking
  private baselineUnitG: GravityVector | null = null;
  private lastDrawMotionMs: number = 0;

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

  configure(sensitivity: SensitivityLevel, watchHand: WatchHand, calibration?: HandCalibration): void {
    this.sensitivity = sensitivity;
    this.watchHand = watchHand;
    this.calibration = calibration;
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

  getCurrentGravityUnitVector(): GravityVector | null {
    if (!this.gravityInitialized) {
      return null;
    }
    return normalizeVec(this.gx, this.gy, this.gz);
  }

  start(): void {
    if (this.running) {
      return;
    }
    this.running = true;
    this.gravityInitialized = false;
    this.baselineUnitG = null;
    this.lastDrawMotionMs = 0;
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

  rearm(): void {
    this.resetInternalState(DetectorState.IDLE);
    if (this.callbacks !== null) {
      this.callbacks.onStateChange(DetectorState.IDLE, 0);
    }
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
      this.baselineUnitG = normalizeVec(ax, ay, az);
      return;
    }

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

    const unitG = normalizeVec(this.gx, this.gy, this.gz);
    const forearmSin = Math.max(-1.0, Math.min(1.0, unitG.x));
    const pitchDeg = Math.asin(forearmSin) * (180.0 / Math.PI);
    this.latestPitchDeg = pitchDeg;

    if (this.baselineUnitG === null) {
      this.baselineUnitG = unitG;
    }
    const angleFromBaseline = angleDegBetween(unitG, this.baselineUnitG);
    if (
      angleFromBaseline >= MIN_DRAW_MOTION_ANGLE_DEG ||
      linAccel >= MIN_DRAW_MOTION_ACCEL ||
      this.latestGyroMag >= MIN_DRAW_MOTION_GYRO
    ) {
      this.lastDrawMotionMs = now;
    }

    const inAnchor = this.isInAnchorZone(unitG, this.state === DetectorState.HOLDING);
    this.latestIsRaised = inAnchor;

    this.stepStateMachine(now, linAccel, this.latestGyroMag, inAnchor, unitG);

    if (now - this.lastUiEmitMs >= UI_EMIT_INTERVAL_MS) {
      this.lastUiEmitMs = now;
      this.emitTelemetry();
      if (this.state === DetectorState.HOLDING && this.callbacks !== null) {
        this.callbacks.onStateChange(DetectorState.HOLDING, now - this.drawStartMs);
      }
    }
  }

  private isInAnchorZone(unitG: GravityVector, currentlyHolding: boolean): boolean {
    if (this.calibration !== undefined && this.calibration.anchor !== undefined) {
      const anchor = normalizeVec(
        this.calibration.anchor.x,
        this.calibration.anchor.y,
        this.calibration.anchor.z
      );
      const angleToAnchor = angleDegBetween(unitG, anchor);
      const maxDeg = currentlyHolding ? CALIBRATED_ANCHOR_EXIT_ANGLE_DEG : CALIBRATED_ANCHOR_MAX_ANGLE_DEG;
      if (angleToAnchor > maxDeg) {
        return false;
      }
      if (this.calibration.rest !== undefined) {
        const rest = normalizeVec(
          this.calibration.rest.x,
          this.calibration.rest.y,
          this.calibration.rest.z
        );
        const angleToRest = angleDegBetween(unitG, rest);
        if (angleToAnchor >= angleToRest) {
          return false;
        }
      }
      return true;
    }

    if (Math.abs(unitG.x) > UNCALIBRATED_MAX_HANGING_GX_RATIO) {
      return false;
    }
    if (Math.abs(unitG.z) > UNCALIBRATED_MAX_FLAT_GZ_RATIO) {
      return false;
    }
    return true;
  }

  private stepStateMachine(
    now: number,
    linAccel: number,
    gyroMag: number,
    inAnchor: boolean,
    unitG: GravityVector
  ): void {
    const t = getDetectorThresholds(this.sensitivity, this.watchHand);

    if (this.state === DetectorState.COOLDOWN || this.state === DetectorState.RELEASED) {
      if (now >= this.cooldownEndMs) {
        this.resetInternalState(DetectorState.IDLE);
        this.baselineUnitG = unitG;
        this.lastDrawMotionMs = 0;
        if (this.callbacks !== null) {
          this.callbacks.onStateChange(DetectorState.IDLE, 0);
        }
      }
      return;
    }

    const hasRecentDrawMotion = this.lastDrawMotionMs > 0 && (now - this.lastDrawMotionMs) <= DRAW_MOTION_WINDOW_MS;
    const isSteady = linAccel <= t.holdAccelMax && gyroMag <= t.holdGyroMax;

    if (this.state === DetectorState.IDLE) {
      if (hasRecentDrawMotion && inAnchor) {
        this.state = DetectorState.DRAWING;
        this.steadyStartMs = isSteady ? now : 0;
        if (this.callbacks !== null) {
          this.callbacks.onStateChange(DetectorState.DRAWING, 0);
        }
      } else if (!inAnchor && isSteady) {
        this.baselineUnitG = unitG;
      }
      return;
    }

    if (this.state === DetectorState.DRAWING) {
      if (!inAnchor) {
        if (!hasRecentDrawMotion) {
          this.resetInternalState(DetectorState.IDLE);
          if (this.callbacks !== null) {
            this.callbacks.onStateChange(DetectorState.IDLE, 0);
          }
        }
        return;
      }
      if (isSteady) {
        if (this.steadyStartMs === 0) {
          this.steadyStartMs = now;
        } else if (now - this.steadyStartMs >= MIN_HOLD_TO_LOCK_MS) {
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

      if (elapsedMs > MAX_HOLD_TIMEOUT_MS) {
        this.resetInternalState(DetectorState.IDLE);
        this.baselineUnitG = unitG;
        this.lastDrawMotionMs = 0;
        if (this.callbacks !== null) {
          this.callbacks.onStateChange(DetectorState.IDLE, 0);
        }
        return;
      }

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

      if (!inAnchor) {
        if (this.loweredStartMs === 0) {
          this.loweredStartMs = now;
        } else if (now - this.loweredStartMs >= ABORT_LOWER_DURATION_MS) {
          this.resetInternalState(DetectorState.IDLE);
          this.baselineUnitG = unitG;
          this.lastDrawMotionMs = 0;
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
