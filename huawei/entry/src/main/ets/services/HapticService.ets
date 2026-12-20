import { vibrator } from '@kit.SensorServiceKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN = 0x0001;
const TAG = 'ArcheryHaptic';

export class HapticService {
  static pulse(durationMs: number, enabled: boolean): void {
    if (!enabled) {
      return;
    }
    try {
      vibrator.startVibration(
        {
          type: 'time',
          duration: durationMs
        },
        {
          id: 0,
          usage: 'notification'
        },
        (err: BusinessError) => {
          if (err) {
            hilog.warn(DOMAIN, TAG, 'Vibrator callback error: %{public}d %{public}s', err.code, err.message);
          }
        }
      );
    } catch (error) {
      const err = error as BusinessError;
      hilog.warn(DOMAIN, TAG, 'Vibrator exception: %{public}d %{public}s', err.code, err.message);
    }
  }

  static onDrawLocked(enabled: boolean): void {
    HapticService.pulse(35, enabled);
  }

  static onShotReleased(enabled: boolean): void {
    HapticService.pulse(95, enabled);
  }

  static onScoreLogged(enabled: boolean): void {
    HapticService.pulse(25, enabled);
  }
}
