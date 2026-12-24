import Foundation
import CoreMotion

/**
 * watchOS 50 Hz CoreMotion wrapper around the pure-Swift `ShotDetectorEngine`.
 * Converts CMDeviceMotion acceleration (g -> m/s²) and rotationRate (rad/s)
 * to match Huawei Watch 5 sensor units identically.
 */
final class ShotDetectorService {
    private static let gravityMs2: Double = 9.80665
    private static let sampleIntervalSec: TimeInterval = 0.02 // 50 Hz

    private let motionManager = CMMotionManager()
    private let sensorQueue: OperationQueue = {
        let q = OperationQueue()
        q.name = "com.archery.watchtracker.motion"
        q.maxConcurrentOperationCount = 1
        q.qualityOfService = .userInteractive
        return q
    }()
    private let engine = ShotDetectorEngine()
    private var running = false

    var onStateChange: (@MainActor (DetectorState, Int) -> Void)?
    var onShotDetected: (@MainActor (PendingShot) -> Void)?
    var onTelemetry: (@MainActor (SensorTelemetry) -> Void)?

    var isRunning: Bool { running }

    func configure(sensitivity: SensitivityLevel, watchHand: WatchHand, calibration: HandCalibration? = nil) {
        sensorQueue.addOperation { [weak self] in
            self?.engine.configure(sensitivity: sensitivity, watchHand: watchHand, calibration: calibration)
        }
    }

    func captureGravityUnitVector() async -> GravityVector? {
        await withCheckedContinuation { continuation in
            sensorQueue.addOperation { [weak self] in
                continuation.resume(returning: self?.engine.currentGravityUnitVector())
            }
        }
    }

    func resetPeaks() {
        sensorQueue.addOperation { [weak self] in
            guard let self else { return }
            self.engine.resetPeaks()
            let t = self.engine.currentTelemetry()
            Task { @MainActor [weak self] in
                self?.onTelemetry?(t)
            }
        }
    }

    func start() {
        guard !running else { return }
        running = true

        guard motionManager.isDeviceMotionAvailable else {
            engine.sensorAvailable = false
            engine.reset(nextState: .IDLE, resetGravity: true)
            let t = engine.currentTelemetry()
            Task { @MainActor [weak self] in
                self?.onTelemetry?(t)
            }
            return
        }

        sensorQueue.addOperation { [weak self] in
            guard let self else { return }
            self.engine.sensorAvailable = true
            self.engine.reset(nextState: .IDLE, resetGravity: true)
            let t = self.engine.currentTelemetry()
            Task { @MainActor [weak self] in
                self?.onTelemetry?(t)
            }
        }

        motionManager.deviceMotionUpdateInterval = Self.sampleIntervalSec
        motionManager.startDeviceMotionUpdates(to: sensorQueue) { [weak self] motion, _ in
            guard let self, let motion, self.running else { return }

            let g = motion.gravity
            let u = motion.userAcceleration
            let ax = (g.x + u.x) * Self.gravityMs2
            let ay = (g.y + u.y) * Self.gravityMs2
            let az = (g.z + u.z) * Self.gravityMs2

            let r = motion.rotationRate
            self.engine.processGyroscope(x: r.x, y: r.y, z: r.z)
            let events = self.engine.processAccelerometer(ax: ax, ay: ay, az: az, nowMs: currentEpochMs())
            self.dispatch(events)
        }
    }

    func stop() {
        guard running else { return }
        running = false
        if motionManager.isDeviceMotionActive {
            motionManager.stopDeviceMotionUpdates()
        }
        sensorQueue.addOperation { [weak self] in
            self?.engine.reset(nextState: .IDLE, resetGravity: true)
        }
    }

    func simulateShot(drawTimeMs: Int = 3280, hrDraw: Int = 75, hrRelease: Int = 72) {
        sensorQueue.addOperation { [weak self] in
            guard let self else { return }
            let events = self.engine.simulateShot(
                drawTimeMs: drawTimeMs,
                hrDraw: hrDraw,
                hrRelease: hrRelease,
                nowMs: currentEpochMs()
            )
            self.dispatch(events)
        }
    }

    func rearm() {
        sensorQueue.addOperation { [weak self] in
            guard let self else { return }
            let events = self.engine.rearm()
            self.dispatch(events)
        }
    }

    private func dispatch(_ events: ShotDetectorEvents) {
        guard events.stateChange != nil || events.shotDetected != nil || events.telemetry != nil else {
            return
        }
        Task { @MainActor [weak self] in
            guard let self else { return }
            if let telemetry = events.telemetry {
                self.onTelemetry?(telemetry)
            }
            if let change = events.stateChange {
                self.onStateChange?(change.state, change.elapsedMs)
            }
            if let shot = events.shotDetected {
                self.onShotDetected?(shot)
            }
        }
    }
}
