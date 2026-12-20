import { sensor } from '@kit.SensorServiceKit';
import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { HeartRateSample, HeartRateStatus } from '../model/ArcheryModels';

const DOMAIN = 0x0001;
const TAG = 'ArcheryHeartRate';

// 1 Hz heart rate updates (1,000,000,000 ns)
const HR_INTERVAL_NS = 1000000000;
const MIN_RECORD_INTERVAL_MS = 2000;

export interface HeartRateCallbacks {
  onStatusChange: (status: HeartRateStatus) => void;
  onSampleRecorded: (sample: HeartRateSample) => void;
}

export class HeartRateService {
  private active: boolean = false;
  private permissionGranted: boolean = false;
  private currentBpm: number = 0;
  private lastRecordedMs: number = 0;
  private lastRecordedBpm: number = 0;
  private sampleCount: number = 0;
  private callbacks: HeartRateCallbacks | null = null;
  private hrHandler: ((data: sensor.HeartRateResponse) => void) | null = null;

  setCallbacks(callbacks: HeartRateCallbacks): void {
    this.callbacks = callbacks;
  }

  getCurrentBpm(): number {
    return this.currentBpm;
  }

  isActive(): boolean {
    return this.active;
  }

  async requestPermissionAndStart(context: common.UIAbilityContext): Promise<boolean> {
    if (this.active) {
      return true;
    }

    const perms: Array<Permissions> = ['ohos.permission.READ_HEALTH_DATA'];
    try {
      const atManager = abilityAccessCtrl.createAtManager();
      const result = await atManager.requestPermissionsFromUser(context, perms);
      if (result.authResults.length > 0 && result.authResults[0] === 0) {
        this.permissionGranted = true;
        this.startSensor();
        return true;
      }
      this.permissionGranted = false;
      hilog.warn(DOMAIN, TAG, 'READ_HEALTH_DATA permission denied by user.');
      this.emitStatus();
      return false;
    } catch (error) {
      const err = error as BusinessError;
      hilog.warn(DOMAIN, TAG, 'Permission request failed (may be Previewer): %{public}d %{public}s', err.code, err.message);
      this.permissionGranted = false;
      this.emitStatus();
      return false;
    }
  }

  private startSensor(): void {
    if (this.active) {
      return;
    }

    this.hrHandler = (data: sensor.HeartRateResponse) => {
      const bpm = Math.round(data.heartRate);
      if (bpm <= 0 || bpm > 240) {
        return;
      }
      this.currentBpm = bpm;
      const now = Date.now();
      const shouldRecord =
        this.lastRecordedMs === 0 ||
        now - this.lastRecordedMs >= MIN_RECORD_INTERVAL_MS ||
        Math.abs(bpm - this.lastRecordedBpm) >= 2;

      if (shouldRecord) {
        this.lastRecordedMs = now;
        this.lastRecordedBpm = bpm;
        this.sampleCount += 1;
        if (this.callbacks !== null) {
          const sample: HeartRateSample = {
            timestamp: now,
            bpm: bpm
          };
          this.callbacks.onSampleRecorded(sample);
        }
      }
      this.emitStatus();
    };

    try {
      sensor.on(sensor.SensorId.HEART_RATE, this.hrHandler, { interval: HR_INTERVAL_NS });
      this.active = true;
      hilog.info(DOMAIN, TAG, 'Heart rate sensor started.');
    } catch (error) {
      const err = error as BusinessError;
      this.active = false;
      hilog.warn(DOMAIN, TAG, 'Heart rate sensor unavailable: %{public}d %{public}s', err.code, err.message);
    }
    this.emitStatus();
  }

  stop(): void {
    if (!this.active) {
      return;
    }
    try {
      if (this.hrHandler !== null) {
        sensor.off(sensor.SensorId.HEART_RATE, this.hrHandler);
      } else {
        sensor.off(sensor.SensorId.HEART_RATE);
      }
    } catch (error) {
      const err = error as BusinessError;
      hilog.warn(DOMAIN, TAG, 'Heart rate sensor off error: %{public}d', err.code);
    }
    this.hrHandler = null;
    this.active = false;
    this.emitStatus();
  }

  /**
   * Injects a realistic simulated BPM reading when testing on Previewer / Emulator.
   */
  injectSimulatedSample(bpm: number): void {
    this.currentBpm = bpm;
    this.sampleCount += 1;
    if (this.callbacks !== null) {
      const sample: HeartRateSample = {
        timestamp: Date.now(),
        bpm: bpm
      };
      this.callbacks.onSampleRecorded(sample);
    }
    this.emitStatus();
  }

  resetCounter(): void {
    this.sampleCount = 0;
    this.lastRecordedMs = 0;
    this.emitStatus();
  }

  private emitStatus(): void {
    if (this.callbacks === null) {
      return;
    }
    const status: HeartRateStatus = {
      currentBpm: this.currentBpm,
      permissionGranted: this.permissionGranted,
      sensorActive: this.active,
      sampleCount: this.sampleCount
    };
    this.callbacks.onStatusChange(status);
  }
}
