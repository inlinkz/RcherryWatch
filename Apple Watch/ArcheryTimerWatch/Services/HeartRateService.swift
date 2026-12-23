import Foundation
@preconcurrency import HealthKit

/**
 * watchOS live optical PPG heart-rate service backed by HealthKit
 * (`HKWorkoutSession(.archery)` + `HKLiveWorkoutBuilder`).
 *
 * Uses the exact sampling/filtering rules of Huawei Watch 5 `HeartRateService.ets`:
 *   - Accepts readings 1...240 BPM
 *   - Records continuous sample if >= 2s elapsed OR BPM changed by >= 2
 *   - Discards workout on stop so practice sessions don't clutter Apple Fitness
 */
final class HeartRateService: NSObject, @unchecked Sendable {
    private static let minRecordIntervalMs: Int64 = 2000

    private let healthStore = HKHealthStore()
    private var session: HKWorkoutSession?
    private var builder: HKLiveWorkoutBuilder?

    private let lock = NSLock()
    private var active = false
    private var permissionGranted = false
    private var currentBpmValue = 0
    private var lastRecordedMs: Int64 = 0
    private var lastRecordedBpm = 0
    private var sampleCount = 0

    var onStatusChange: (@MainActor (HeartRateStatus) -> Void)?
    var onSampleRecorded: (@MainActor (HeartRateSample) -> Void)?

    var currentBpm: Int {
        lock.withLock { currentBpmValue }
    }

    var isActive: Bool {
        lock.withLock { active }
    }

    @discardableResult
    func requestPermissionAndStart(distanceMeters: Int) async -> Bool {
        if isActive {
            return true
        }
        guard HKHealthStore.isHealthDataAvailable() else {
            lock.withLock {
                permissionGranted = false
                active = false
            }
            emitStatus()
            return false
        }

        guard let hrType = HKQuantityType.quantityType(forIdentifier: .heartRate) else {
            emitStatus()
            return false
        }

        let toShare: Set<HKSampleType> = [HKObjectType.workoutType()]
        let toRead: Set<HKObjectType> = [hrType]

        do {
            try await healthStore.requestAuthorization(toShare: toShare, read: toRead)
            lock.withLock { permissionGranted = true }
        } catch {
            lock.withLock { permissionGranted = false }
            emitStatus()
            return false
        }

        return startWorkoutSession(distanceMeters: distanceMeters)
    }

    private func startWorkoutSession(distanceMeters: Int) -> Bool {
        let config = HKWorkoutConfiguration()
        config.activityType = .archery
        config.locationType = distanceMeters <= 25 ? .indoor : .outdoor

        do {
            let newSession = try HKWorkoutSession(healthStore: healthStore, configuration: config)
            let newBuilder = newSession.associatedWorkoutBuilder()
            newBuilder.dataSource = HKLiveWorkoutDataSource(healthStore: healthStore, workoutConfiguration: config)
            newSession.delegate = self
            newBuilder.delegate = self

            session = newSession
            builder = newBuilder

            let startDate = Date()
            newSession.startActivity(with: startDate)
            newBuilder.beginCollection(withStart: startDate) { [weak self] success, _ in
                guard let self else { return }
                self.lock.withLock {
                    self.active = success
                }
                self.emitStatus()
            }
            lock.withLock { active = true }
            emitStatus()
            return true
        } catch {
            lock.withLock { active = false }
            emitStatus()
            return false
        }
    }

    func stop() {
        guard let activeSession = session else {
            lock.withLock { active = false }
            emitStatus()
            return
        }
        let activeBuilder = builder
        session = nil
        builder = nil

        activeSession.end()
        activeBuilder?.endCollection(withEnd: Date()) { _, _ in
            activeBuilder?.discardWorkout()
        }

        lock.withLock { active = false }
        emitStatus()
    }

    func injectSimulatedSample(bpm: Int) {
        let now = currentEpochMs()
        let sample = HeartRateSample(timestamp: now, bpm: bpm)
        lock.withLock {
            currentBpmValue = bpm
            sampleCount += 1
        }
        Task { @MainActor [weak self] in
            self?.onSampleRecorded?(sample)
        }
        emitStatus()
    }

    func resetCounter() {
        lock.withLock {
            sampleCount = 0
            lastRecordedMs = 0
        }
        emitStatus()
    }

    private func handleMeasuredBpm(_ rawBpm: Double) {
        let bpm = Int(rawBpm.rounded())
        guard bpm > 0 && bpm <= 240 else { return }

        let now = currentEpochMs()
        let shouldRecord: Bool = lock.withLock {
            currentBpmValue = bpm
            let record = lastRecordedMs == 0
                || now - lastRecordedMs >= Self.minRecordIntervalMs
                || abs(bpm - lastRecordedBpm) >= 2
            if record {
                lastRecordedMs = now
                lastRecordedBpm = bpm
                sampleCount += 1
            }
            return record
        }

        if shouldRecord {
            let sample = HeartRateSample(timestamp: now, bpm: bpm)
            Task { @MainActor [weak self] in
                self?.onSampleRecorded?(sample)
            }
        }
        emitStatus()
    }

    private func emitStatus() {
        let status = lock.withLock {
            HeartRateStatus(
                currentBpm: currentBpmValue,
                permissionGranted: permissionGranted,
                sensorActive: active,
                sampleCount: sampleCount
            )
        }
        Task { @MainActor [weak self] in
            self?.onStatusChange?(status)
        }
    }
}

extension HeartRateService: HKWorkoutSessionDelegate {
    func workoutSession(
        _ workoutSession: HKWorkoutSession,
        didChangeTo toState: HKWorkoutSessionState,
        from fromState: HKWorkoutSessionState,
        date: Date
    ) {
        if toState == .ended || toState == .stopped {
            lock.withLock { active = false }
            emitStatus()
        }
    }

    func workoutSession(_ workoutSession: HKWorkoutSession, didFailWithError error: Error) {
        lock.withLock { active = false }
        emitStatus()
    }
}

extension HeartRateService: HKLiveWorkoutBuilderDelegate {
    func workoutBuilderDidCollectEvent(_ workoutBuilder: HKLiveWorkoutBuilder) {}

    func workoutBuilder(
        _ workoutBuilder: HKLiveWorkoutBuilder,
        didCollectDataOf collectedTypes: Set<HKSampleType>
    ) {
        guard let hrType = HKQuantityType.quantityType(forIdentifier: .heartRate),
              collectedTypes.contains(hrType),
              let statistics = workoutBuilder.statistics(for: hrType),
              let quantity = statistics.mostRecentQuantity() else {
            return
        }
        let unit = HKUnit.count().unitDivided(by: .minute())
        handleMeasuredBpm(quantity.doubleValue(for: unit))
    }
}
