// AUTO-GENERATED FROM RcherryWatch/shared/shot_detector_spec.json — DO NOT EDIT MANUALLY.
// Run: node RcherryWatch/shared/sync_shared.mjs

import { SensitivityLevel, WatchHand } from '../model/ArcheryModels';

export interface DetectorThresholds {
  holdAccelMax: number;
  holdGyroMax: number;
  releaseAccelMin: number;
  releaseGyroMin: number;
  releaseCombinedAccel: number;
  releaseCombinedGyro: number;
}

export const SPEC_VERSION = 2;
export const SAMPLE_INTERVAL_MS = 20;
export const GRAVITY_ALPHA = 0.85;
export const MIN_HOLD_TO_LOCK_MS = 450;
export const MIN_VALID_SHOT_MS = 650;
export const MAX_HOLD_TIMEOUT_MS = 20000;
export const COOLDOWN_MS = 1250;
export const ABORT_LOWER_DURATION_MS = 700;
export const UI_EMIT_INTERVAL_MS = 80;

export const DRAW_MOTION_WINDOW_MS = 2500;
export const MIN_DRAW_MOTION_ANGLE_DEG = 22;
export const MIN_DRAW_MOTION_ACCEL = 1.35;
export const MIN_DRAW_MOTION_GYRO = 0.9;

export const CALIBRATED_ANCHOR_MAX_ANGLE_DEG = 25;
export const CALIBRATED_ANCHOR_EXIT_ANGLE_DEG = 35;

export const UNCALIBRATED_MAX_FLAT_GZ_RATIO = 0.92;
export const UNCALIBRATED_MAX_HANGING_GX_RATIO = 0.78;

export const STRING_HAND_BOOST = 1.25;

export function getDetectorThresholds(
  sensitivity: SensitivityLevel,
  watchHand: WatchHand
): DetectorThresholds {
  const handBoost = watchHand === WatchHand.STRING_HAND ? STRING_HAND_BOOST : 1.0;

  if (sensitivity === SensitivityLevel.HIGH) {
    return {
      holdAccelMax: 1.45,
      holdGyroMax: 0.75,
      releaseAccelMin: 3.4 * handBoost,
      releaseGyroMin: 2.2 * handBoost,
      releaseCombinedAccel: 2.5 * handBoost,
      releaseCombinedGyro: 1.35 * handBoost
    };
  }
  if (sensitivity === SensitivityLevel.LOW) {
    return {
      holdAccelMax: 1.15,
      holdGyroMax: 0.55,
      releaseAccelMin: 6.5 * handBoost,
      releaseGyroMin: 4.2 * handBoost,
      releaseCombinedAccel: 4.6 * handBoost,
      releaseCombinedGyro: 2.4 * handBoost
    };
  }
  return {
    holdAccelMax: 1.3,
    holdGyroMax: 0.65,
    releaseAccelMin: 4.6 * handBoost,
    releaseGyroMin: 3.1 * handBoost,
    releaseCombinedAccel: 3.3 * handBoost,
    releaseCombinedGyro: 1.8 * handBoost
  };
}
