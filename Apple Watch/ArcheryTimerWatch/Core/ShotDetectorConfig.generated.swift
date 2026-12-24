// AUTO-GENERATED FROM RcherryWatch/shared/shot_detector_spec.json — DO NOT EDIT MANUALLY.
// Run: node RcherryWatch/shared/sync_shared.mjs

import Foundation

public struct DetectorThresholds: Sendable {
    public let holdAccelMax: Double
    public let holdGyroMax: Double
    public let releaseAccelMin: Double
    public let releaseGyroMin: Double
    public let releaseCombinedAccel: Double
    public let releaseCombinedGyro: Double
}

public enum ShotDetectorConfig {
    public static let specVersion: Int = 2
    public static let sampleIntervalMs: Int64 = 20
    public static let gravityAlpha: Double = 0.85
    public static let minHoldToLockMs: Int64 = 450
    public static let minValidShotMs: Int64 = 650
    public static let maxHoldTimeoutMs: Int64 = 20000
    public static let cooldownMs: Int64 = 1250
    public static let abortLowerDurationMs: Int64 = 700
    public static let uiEmitIntervalMs: Int64 = 80

    public static let drawMotionWindowMs: Int64 = 2500
    public static let minDrawMotionAngleDeg: Double = 22
    public static let minDrawMotionAccel: Double = 1.35
    public static let minDrawMotionGyro: Double = 0.9

    public static let calibratedAnchorMaxAngleDeg: Double = 25
    public static let calibratedAnchorExitAngleDeg: Double = 35

    public static let uncalibratedMaxFlatGzRatio: Double = 0.92
    public static let uncalibratedMaxHangingGxRatio: Double = 0.78

    public static let stringHandBoost: Double = 1.25

    public static func thresholds(sensitivity: SensitivityLevel, watchHand: WatchHand) -> DetectorThresholds {
        let handBoost: Double = watchHand == .STRING_HAND ? stringHandBoost : 1.0
        switch sensitivity {
        case .LOW:
            return DetectorThresholds(
                holdAccelMax: 1.15,
                holdGyroMax: 0.55,
                releaseAccelMin: 6.5 * handBoost,
                releaseGyroMin: 4.2 * handBoost,
                releaseCombinedAccel: 4.6 * handBoost,
                releaseCombinedGyro: 2.4 * handBoost
            )
        case .HIGH:
            return DetectorThresholds(
                holdAccelMax: 1.45,
                holdGyroMax: 0.75,
                releaseAccelMin: 3.4 * handBoost,
                releaseGyroMin: 2.2 * handBoost,
                releaseCombinedAccel: 2.5 * handBoost,
                releaseCombinedGyro: 1.35 * handBoost
            )
        case .MEDIUM:
            return DetectorThresholds(
                holdAccelMax: 1.3,
                holdGyroMax: 0.65,
                releaseAccelMin: 4.6 * handBoost,
                releaseGyroMin: 3.1 * handBoost,
                releaseCombinedAccel: 3.3 * handBoost,
                releaseCombinedGyro: 1.8 * handBoost
            )
        }
    }
}
