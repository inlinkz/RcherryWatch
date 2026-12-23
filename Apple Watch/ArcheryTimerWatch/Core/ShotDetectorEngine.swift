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

private struct DetectorThresholds {
    let holdAccelMax: Double
    let holdGyroMax: Double
    let releaseAccelMin: Double
    let releaseGyroMin: Double
    let releaseCombinedAccel: Double
    let releaseCombinedGyro: Double
}

/**
 * Pure-Swift Archery Draw -> Hold -> Release physics state machine.
 * Exact parity with Huawei Watch 5 `ShotDetectorService.ets`:
 *   - 50 Hz IMU input (20 ms interval) with exponential low-pass gravity separation (alpha = 0.85)
 *   - Forearm elevation gate (|pitch| < 48 deg)
 *   - Retroactive anchor lock after >= 450 ms of steady raised posture
 *   - Release detection after >= 650 ms via linear accel spike, gyro spike, or combined impulse
 *   - Smooth let-down abort after >= 700 ms lowered
 *   - 20 s safety timeout and 1.25 s post-shot cooldown
 */
public final class ShotDetectorEngine: @unchecked Sendable {
    public static let gravityAlpha: Double = 0.85
    public static let minHoldToLockMs: Int64 = 450
    public static let minValidShotMs: Int64 = 650
    public static let maxHoldTimeoutMs: Int64 = 20_000
    public static let cooldownMs: Int64 = 1_250
    public static let abortLowerDurationMs: Int64 = 700
    public static let uiEmitIntervalMs: Int64 = 80

    public private(set) var state: DetectorState = .IDLE
    public private(set) var sensitivity: SensitivityLevel = .MEDIUM
    public private(set) var watchHand: WatchHand = .BOW_HAND
    public var sensorAvailable: Bool = false

    // Low-pass gravity filter state
    private var gx: Double = 0
    private var gy: Double = 0
    private var gz: Double = 9.81
    private var gravityInitialized: Bool = false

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

    public func configure(sensitivity: SensitivityLevel, watchHand: WatchHand) {
        self.sensitivity = sensitivity
        self.watchHand = watchHand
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
        }
        if resetGravity {
            gravityInitialized = false
            lastUiEmitMs = 0
        }
    }

    public func resetPeaks() {
        peakAccelSinceReset = 0
        peakGyroSinceReset = 0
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

        let gNorm = sqrt(gx * gx + gy * gy + gz * gz)
        let safeG = gNorm > 0.1 ? gNorm : 9.81
        let forearmSin = max(-1.0, min(1.0, gx / safeG))
        let pitchDeg = asin(forearmSin) * (180.0 / .pi)
        latestPitchDeg = pitchDeg

        let isRaised = abs(pitchDeg) < 48.0
        latestIsRaised = isRaised

        stepStateMachine(
            nowMs: nowMs,
            linAccel: linAccel,
            gyroMag: latestGyroMag,
            isRaised: isRaised,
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

    private func thresholds() -> DetectorThresholds {
        let handBoost: Double = watchHand == .STRING_HAND ? 1.25 : 1.0
        switch sensitivity {
        case .HIGH:
            return DetectorThresholds(
                holdAccelMax: 1.45,
                holdGyroMax: 0.75,
                releaseAccelMin: 3.4 * handBoost,
                releaseGyroMin: 2.2 * handBoost,
                releaseCombinedAccel: 2.5 * handBoost,
                releaseCombinedGyro: 1.35 * handBoost
            )
        case .LOW:
            return DetectorThresholds(
                holdAccelMax: 1.15,
                holdGyroMax: 0.55,
                releaseAccelMin: 6.5 * handBoost,
                releaseGyroMin: 4.2 * handBoost,
                releaseCombinedAccel: 4.6 * handBoost,
                releaseCombinedGyro: 2.4 * handBoost
            )
        case .MEDIUM:
            return DetectorThresholds(
                holdAccelMax: 1.30,
                holdGyroMax: 0.65,
                releaseAccelMin: 4.6 * handBoost,
                releaseGyroMin: 3.1 * handBoost,
                releaseCombinedAccel: 3.3 * handBoost,
                releaseCombinedGyro: 1.8 * handBoost
            )
        }
    }

    private func stepStateMachine(
        nowMs: Int64,
        linAccel: Double,
        gyroMag: Double,
        isRaised: Bool,
        events: inout ShotDetectorEvents
    ) {
        let t = thresholds()

        switch state {
        case .COOLDOWN, .RELEASED:
            if nowMs >= cooldownEndMs {
                reset(nextState: .IDLE)
                events.stateChange = (.IDLE, 0)
            }

        case .IDLE:
            let isSteady = linAccel <= t.holdAccelMax && gyroMag <= t.holdGyroMax
            if isRaised && isSteady {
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

            if !isRaised {
                if loweredStartMs == 0 {
                    loweredStartMs = nowMs
                } else if nowMs - loweredStartMs >= Self.abortLowerDurationMs {
                    reset(nextState: .IDLE)
                    events.stateChange = (.IDLE, 0)
                }
            } else {
                loweredStartMs = 0
            }
        }
    }

    private static func round2(_ value: Double) -> Double {
        (value * 100.0).rounded() / 100.0
    }
}
