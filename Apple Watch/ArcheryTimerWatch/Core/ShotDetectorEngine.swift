import Foundation

public struct ShotDetectorEvents: Sendable, Equatable {
    public var stateChange: (state: DetectorState, elapsedMs: Int)?
    public var shotDetected: PendingShot?
    public var telemetry: SensorTelemetry?

    public init(
        stateChange: (state: DetectorState, elapsedMs: Int)? = nil,
        shotDetected: PendingShot? = nil,
        telemetry: SensorTelemetry? = nil
    ) {
        self.stateChange = stateChange
        self.shotDetected = shotDetected
        self.telemetry = telemetry
    }

    public static func == (lhs: ShotDetectorEvents, rhs: ShotDetectorEvents) -> Bool {
        let stateEqual: Bool
        switch (lhs.stateChange, rhs.stateChange) {
        case (nil, nil):
            stateEqual = true
        case let (l?, r?):
            stateEqual = l.state == r.state && l.elapsedMs == r.elapsedMs
        default:
            stateEqual = false
        }
        return stateEqual && lhs.shotDetected == rhs.shotDetected && lhs.telemetry == rhs.telemetry
    }
}

/**
 * Pure-Swift Archery Draw -> Anchor -> Release physics state machine.
 * Uses constants & thresholds generated from `RcherryWatch/shared/shot_detector_spec.json`
 * for exact parity with Huawei Watch 5 `ShotDetectorService.ets`:
 *   - 50 Hz IMU input (20 ms interval) with exponential low-pass gravity separation (alpha = 0.85)
 *   - 3D anchor orientation gate (calibrated rest/anchor vectors or uncalibrated 3D window)
 *   - Mandatory DRAWING transition gate (requires recent raise/draw motion before locking HOLDING)
 *   - Retroactive anchor lock after >= 450 ms of steady posture inside anchor zone
 *   - Release detection after >= 650 ms via linear accel spike, gyro spike, or combined impulse
 *   - Smooth let-down abort after >= 700 ms outside anchor zone
 *   - 20 s safety timeout and 1.25 s post-shot cooldown
 */
public final class ShotDetectorEngine: @unchecked Sendable {
    public static let gravityAlpha: Double = ShotDetectorConfig.gravityAlpha
    public static let minHoldToLockMs: Int64 = ShotDetectorConfig.minHoldToLockMs
    public static let minValidShotMs: Int64 = ShotDetectorConfig.minValidShotMs
    public static let maxHoldTimeoutMs: Int64 = ShotDetectorConfig.maxHoldTimeoutMs
    public static let cooldownMs: Int64 = ShotDetectorConfig.cooldownMs
    public static let abortLowerDurationMs: Int64 = ShotDetectorConfig.abortLowerDurationMs
    public static let uiEmitIntervalMs: Int64 = ShotDetectorConfig.uiEmitIntervalMs

    public private(set) var state: DetectorState = .IDLE
    public private(set) var sensitivity: SensitivityLevel = .MEDIUM
    public private(set) var watchHand: WatchHand = .BOW_HAND
    public private(set) var calibration: HandCalibration? = nil
    public var sensorAvailable: Bool = false

    // Low-pass gravity filter state
    private var gx: Double = 0
    private var gy: Double = 0
    private var gz: Double = 9.81
    private var gravityInitialized: Bool = false

    // Draw-transition tracking
    private var baselineUnitG: GravityVector? = nil
    private var lastDrawMotionMs: Int64 = 0

    // Filtered telemetry
    private var latestLinearAccel: Double = 0
    private var latestGyroMag: Double = 0
    private var latestPitchDeg: Double = 0
    private var latestIsRaised: Bool = false
    private var peakAccelSinceReset: Double = 0
    private var peakGyroSinceReset: Double = 0

    // State machine timers (ms)
    private var steadyStartMs: Int64 = 0
    private var drawStartMs: Int64 = 0
    private var loweredStartMs: Int64 = 0
    private var cooldownEndMs: Int64 = 0
    private var holdPeakAccel: Double = 0
    private var holdPeakGyro: Double = 0
    private var lastUiEmitMs: Int64 = 0

    public init() {}

    public func configure(
        sensitivity: SensitivityLevel,
        watchHand: WatchHand,
        calibration: HandCalibration? = nil
    ) {
        self.sensitivity = sensitivity
        self.watchHand = watchHand
        self.calibration = calibration
    }

    public func reset(nextState: DetectorState = .IDLE, resetGravity: Bool = false) {
        state = nextState
        steadyStartMs = 0
        drawStartMs = 0
        loweredStartMs = 0
        holdPeakAccel = 0
        holdPeakGyro = 0
        if nextState == .IDLE {
            cooldownEndMs = 0
            lastDrawMotionMs = 0
        }
        if resetGravity {
            gravityInitialized = false
            baselineUnitG = nil
            lastDrawMotionMs = 0
            lastUiEmitMs = 0
        }
    }

    public func resetPeaks() {
        peakAccelSinceReset = 0
        peakGyroSinceReset = 0
    }

    public func currentGravityUnitVector() -> GravityVector? {
        guard gravityInitialized else { return nil }
        return Self.normalizeVec(gx, gy, gz)
    }

    public func processGyroscope(x: Double, y: Double, z: Double) {
        let mag = sqrt(x * x + y * y + z * z)
        latestGyroMag = mag
        if mag > peakGyroSinceReset {
            peakGyroSinceReset = mag
        }
        if state == .HOLDING && mag > holdPeakGyro {
            holdPeakGyro = mag
        }
    }

    public func processAccelerometer(ax: Double, ay: Double, az: Double, nowMs: Int64) -> ShotDetectorEvents {
        var events = ShotDetectorEvents()

        if !gravityInitialized {
            gx = ax
            gy = ay
            gz = az
            gravityInitialized = true
            baselineUnitG = Self.normalizeVec(ax, ay, az)
            return events
        }

        let alpha = Self.gravityAlpha
        gx = alpha * gx + (1.0 - alpha) * ax
        gy = alpha * gy + (1.0 - alpha) * ay
        gz = alpha * gz + (1.0 - alpha) * az

        let lx = ax - gx
        let ly = ay - gy
        let lz = az - gz
        let linAccel = sqrt(lx * lx + ly * ly + lz * lz)

        latestLinearAccel = linAccel
        if linAccel > peakAccelSinceReset {
            peakAccelSinceReset = linAccel
        }
        if state == .HOLDING && linAccel > holdPeakAccel {
            holdPeakAccel = linAccel
        }

        let unitG = Self.normalizeVec(gx, gy, gz)
        let forearmSin = max(-1.0, min(1.0, unitG.x))
        let pitchDeg = asin(forearmSin) * (180.0 / .pi)
        latestPitchDeg = pitchDeg

        if baselineUnitG == nil {
            baselineUnitG = unitG
        }
        if let baseline = baselineUnitG {
            let angleFromBaseline = Self.angleDegBetween(unitG, baseline)
            if angleFromBaseline >= ShotDetectorConfig.minDrawMotionAngleDeg
                || linAccel >= ShotDetectorConfig.minDrawMotionAccel
                || latestGyroMag >= ShotDetectorConfig.minDrawMotionGyro
            {
                lastDrawMotionMs = nowMs
            }
        }

        let inAnchor = isInAnchorZone(unitG: unitG, currentlyHolding: state == .HOLDING)
        latestIsRaised = inAnchor

        stepStateMachine(
            nowMs: nowMs,
            linAccel: linAccel,
            gyroMag: latestGyroMag,
            inAnchor: inAnchor,
            unitG: unitG,
            events: &events
        )

        if lastUiEmitMs == 0 || nowMs - lastUiEmitMs >= Self.uiEmitIntervalMs {
            lastUiEmitMs = nowMs
            events.telemetry = currentTelemetry()
            if state == .HOLDING && events.stateChange == nil {
                events.stateChange = (.HOLDING, Int(nowMs - drawStartMs))
            }
        }

        return events
    }

    public func simulateShot(
        drawTimeMs: Int = 3450,
        hrDraw: Int = 74,
        hrRelease: Int = 72,
        nowMs: Int64 = currentEpochMs()
    ) -> ShotDetectorEvents {
        let shot = PendingShot(
            drawTimeMs: drawTimeMs,
            peakAccel: 6.8,
            peakGyro: 3.1,
            hrAtDrawBpm: hrDraw,
            hrAtReleaseBpm: hrRelease,
            autoDetected: false,
            timestamp: nowMs
        )
        state = .COOLDOWN
        cooldownEndMs = nowMs + Self.cooldownMs
        steadyStartMs = 0
        drawStartMs = 0
        loweredStartMs = 0
        holdPeakAccel = 0
        holdPeakGyro = 0
        return ShotDetectorEvents(
            stateChange: (.RELEASED, drawTimeMs),
            shotDetected: shot,
            telemetry: nil
        )
    }

    public func rearm() -> ShotDetectorEvents {
        reset(nextState: .IDLE)
        return ShotDetectorEvents(stateChange: (.IDLE, 0))
    }

    public func currentTelemetry() -> SensorTelemetry {
        SensorTelemetry(
            linearAccel: Self.round2(latestLinearAccel),
            gyroMag: Self.round2(latestGyroMag),
            pitchDeg: latestPitchDeg.rounded(),
            peakAccel: Self.round2(peakAccelSinceReset),
            peakGyro: Self.round2(peakGyroSinceReset),
            isRaised: latestIsRaised,
            sensorAvailable: sensorAvailable
        )
    }

    private func isInAnchorZone(unitG: GravityVector, currentlyHolding: Bool) -> Bool {
        if let anchorRaw = calibration?.anchor {
            let anchor = Self.normalizeVec(anchorRaw.x, anchorRaw.y, anchorRaw.z)
            let angleToAnchor = Self.angleDegBetween(unitG, anchor)
            let maxDeg = currentlyHolding
                ? ShotDetectorConfig.calibratedAnchorExitAngleDeg
                : ShotDetectorConfig.calibratedAnchorMaxAngleDeg
            if angleToAnchor > maxDeg {
                return false
            }
            if let restRaw = calibration?.rest {
                let rest = Self.normalizeVec(restRaw.x, restRaw.y, restRaw.z)
                let angleToRest = Self.angleDegBetween(unitG, rest)
                if angleToAnchor >= angleToRest {
                    return false
                }
            }
            return true
        }

        // Uncalibrated fallback:
        // Reject arm hanging straight down (|gx| / gNorm > 0.78) and watch lying flat (|gz| / gNorm > 0.92).
        // Allows bow-hand 45 deg diagonal grip (gz / gNorm ~ 0.71) and string-hand anchor tilt.
        if abs(unitG.x) > ShotDetectorConfig.uncalibratedMaxHangingGxRatio {
            return false
        }
        if abs(unitG.z) > ShotDetectorConfig.uncalibratedMaxFlatGzRatio {
            return false
        }
        return true
    }

    private func stepStateMachine(
        nowMs: Int64,
        linAccel: Double,
        gyroMag: Double,
        inAnchor: Bool,
        unitG: GravityVector,
        events: inout ShotDetectorEvents
    ) {
        let t = ShotDetectorConfig.thresholds(sensitivity: sensitivity, watchHand: watchHand)

        switch state {
        case .COOLDOWN, .RELEASED:
            if nowMs >= cooldownEndMs {
                reset(nextState: .IDLE)
                baselineUnitG = unitG
                events.stateChange = (.IDLE, 0)
            }

        case .IDLE:
            let hasRecentDrawMotion = lastDrawMotionMs > 0
                && (nowMs - lastDrawMotionMs) <= ShotDetectorConfig.drawMotionWindowMs
            let isSteady = linAccel <= t.holdAccelMax && gyroMag <= t.holdGyroMax

            if hasRecentDrawMotion && inAnchor {
                state = .DRAWING
                steadyStartMs = isSteady ? nowMs : 0
                events.stateChange = (.DRAWING, 0)
            } else if !inAnchor && isSteady {
                // Refresh resting baseline while stationary outside anchor
                baselineUnitG = unitG
            }

        case .DRAWING:
            let hasRecentDrawMotion = lastDrawMotionMs > 0
                && (nowMs - lastDrawMotionMs) <= ShotDetectorConfig.drawMotionWindowMs
            let isSteady = linAccel <= t.holdAccelMax && gyroMag <= t.holdGyroMax

            if !inAnchor {
                if !hasRecentDrawMotion {
                    reset(nextState: .IDLE)
                    events.stateChange = (.IDLE, 0)
                }
                return
            }

            if isSteady {
                if steadyStartMs == 0 {
                    steadyStartMs = nowMs
                } else if nowMs - steadyStartMs >= Self.minHoldToLockMs {
                    state = .HOLDING
                    drawStartMs = steadyStartMs
                    loweredStartMs = 0
                    holdPeakAccel = linAccel
                    holdPeakGyro = gyroMag
                    events.stateChange = (.HOLDING, Int(nowMs - drawStartMs))
                }
            } else {
                steadyStartMs = 0
            }

        case .HOLDING:
            let elapsedMs = nowMs - drawStartMs

            if elapsedMs > Self.maxHoldTimeoutMs {
                reset(nextState: .IDLE)
                baselineUnitG = unitG
                events.stateChange = (.IDLE, 0)
                return
            }

            let strongAccelSpike = linAccel >= t.releaseAccelMin
            let strongGyroSpike = gyroMag >= t.releaseGyroMin
            let combinedImpulse = linAccel >= t.releaseCombinedAccel && gyroMag >= t.releaseCombinedGyro

            if elapsedMs >= Self.minValidShotMs && (strongAccelSpike || strongGyroSpike || combinedImpulse) {
                let shot = PendingShot(
                    drawTimeMs: Int(elapsedMs),
                    peakAccel: Self.round2(max(linAccel, holdPeakAccel)),
                    peakGyro: Self.round2(max(gyroMag, holdPeakGyro)),
                    hrAtDrawBpm: 0,
                    hrAtReleaseBpm: 0,
                    autoDetected: true,
                    timestamp: nowMs
                )
                state = .COOLDOWN
                cooldownEndMs = nowMs + Self.cooldownMs
                steadyStartMs = 0
                loweredStartMs = 0
                holdPeakAccel = 0
                holdPeakGyro = 0
                events.stateChange = (.RELEASED, Int(elapsedMs))
                events.shotDetected = shot
                return
            }

            if !inAnchor {
                if loweredStartMs == 0 {
                    loweredStartMs = nowMs
                } else if nowMs - loweredStartMs >= Self.abortLowerDurationMs {
                    reset(nextState: .IDLE)
                    baselineUnitG = unitG
                    events.stateChange = (.IDLE, 0)
                }
            } else {
                loweredStartMs = 0
            }
        }
    }

    private static func normalizeVec(_ x: Double, _ y: Double, _ z: Double) -> GravityVector {
        let n = sqrt(x * x + y * y + z * z)
        if n < 1e-6 {
            return GravityVector(x: 0, y: 0, z: 1)
        }
        return GravityVector(x: x / n, y: y / n, z: z / n)
    }

    private static func angleDegBetween(_ a: GravityVector, _ b: GravityVector) -> Double {
        let dot = max(-1.0, min(1.0, a.x * b.x + a.y * b.y + a.z * b.z))
        return acos(dot) * (180.0 / .pi)
    }

    private static func round2(_ value: Double) -> Double {
        (value * 100.0).rounded() / 100.0
    }
}
