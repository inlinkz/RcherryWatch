import Foundation
import SwiftUI

/**
 * Central @MainActor state coordinator mirroring Huawei Watch 5 `Index.ets`.
 */
@MainActor
final class ArcheryAppState: ObservableObject {
    static let maxHrSamplesPerSession = 7200

    @Published var settings: AppSettings = createDefaultSettings()
    @Published var currentSession: SessionRecord = createEmptySession(arrowsPerEnd: 3, distanceMeters: 18)
    @Published var pastSessions: [SessionRecord] = []
    @Published var detectorState: DetectorState = .IDLE
    @Published var liveDrawMs: Int = 0
    @Published var lastShotMs: Int = 0
    @Published var trackingActive: Bool = true
    @Published var pendingQueue: [PendingShot] = []
    @Published var showScorePicker: Bool = false
    @Published var exportTargetSession: SessionRecord? = nil
    @Published var activePage: Int = 0
    @Published var telemetry: SensorTelemetry = SensorTelemetry()
    @Published var hrStatus: HeartRateStatus = HeartRateStatus()
    @Published var calibrationStatus: String? = nil

    private let detector = ShotDetectorService()
    private let heartRate = HeartRateService()
    private let storage = StorageService.shared
    private var hrAtCurrentDraw: Int = 0
    private var didStart = false
    private var calibrationTask: Task<Void, Never>? = nil

    func onAppear() {
        guard !didStart else { return }
        didStart = true

        settings = storage.loadSettings()
        currentSession = storage.loadCurrentSession(
            arrowsPerEnd: settings.arrowsPerEnd,
            distanceMeters: settings.distanceMeters
        )
        pastSessions = storage.loadPastSessions()

        heartRate.onStatusChange = { [weak self] status in
            self?.hrStatus = status
        }
        heartRate.onSampleRecorded = { [weak self] sample in
            self?.appendHeartRateSample(sample)
        }

        detector.configure(
            sensitivity: settings.sensitivity,
            watchHand: settings.watchHand,
            calibration: settings.calibration(for: settings.watchHand)
        )
        detector.onStateChange = { [weak self] state, elapsedMs in
            guard let self else { return }
            let previous = self.detectorState
            self.detectorState = state
            self.liveDrawMs = elapsedMs
            if state == .HOLDING && previous != .HOLDING {
                self.hrAtCurrentDraw = self.heartRate.currentBpm
                HapticService.onDrawLocked(enabled: self.settings.hapticsEnabled)
            }
        }
        detector.onShotDetected = { [weak self] shot in
            self?.handleShotCaptured(shot)
        }
        detector.onTelemetry = { [weak self] t in
            self?.telemetry = t
        }

        if trackingActive {
            detector.start()
            if settings.trackHeartRate {
                Task {
                    await heartRate.requestPermissionAndStart(distanceMeters: settings.distanceMeters)
                }
            }
        }
    }

    func onDisappear() {
        detector.stop()
        heartRate.stop()
        didStart = false
    }

    var currentStats: SessionStats {
        computeSessionStats(currentSession)
    }

    var currentEndNumber: Int {
        let perEnd = currentSession.arrowsPerEnd > 0 ? currentSession.arrowsPerEnd : 3
        return (currentSession.arrows.count / perEnd) + 1
    }

    var nextArrowInEnd: Int {
        let perEnd = currentSession.arrowsPerEnd > 0 ? currentSession.arrowsPerEnd : 3
        return (currentSession.arrows.count % perEnd) + 1
    }

    var currentEndArrows: [ArrowRecord] {
        let perEnd = currentSession.arrowsPerEnd > 0 ? currentSession.arrowsPerEnd : 3
        let total = currentSession.arrows.count
        guard total > 0 else { return [] }
        let remainder = total % perEnd
        let startIdx = remainder == 0 ? total - perEnd : total - remainder
        return Array(currentSession.arrows[startIdx..<total])
    }

    var activePendingShot: PendingShot {
        if let first = pendingQueue.first {
            return first
        }
        let bpm = heartRate.currentBpm
        return PendingShot(
            drawTimeMs: lastShotMs,
            peakAccel: 0,
            peakGyro: 0,
            hrAtDrawBpm: bpm,
            hrAtReleaseBpm: bpm,
            autoDetected: false,
            timestamp: currentEpochMs()
        )
    }

    var ringColorHex: String {
        if !trackingActive {
            return "#374151"
        }
        switch detectorState {
        case .HOLDING:
            return "#FACC15"
        case .DRAWING:
            return "#FB923C"
        case .RELEASED, .COOLDOWN:
            return "#22C55E"
        case .IDLE:
            return "#38BDF8"
        }
    }

    var statusLabel: String {
        if !trackingActive {
            return "PAUSED"
        }
        switch detectorState {
        case .HOLDING:
            return "AT DRAW"
        case .DRAWING:
            return "DRAWING"
        case .RELEASED, .COOLDOWN:
            return "RELEASED"
        case .IDLE:
            return "AUTO READY"
        }
    }

    var ringProgress: Double {
        if !trackingActive {
            return 0
        }
        if detectorState == .HOLDING {
            return min(1.0, Double(liveDrawMs) / 6000.0)
        }
        if detectorState == .DRAWING {
            return 0.5
        }
        return 1.0
    }

    var documentsDirectory: URL {
        storage.documentsDirectory
    }

    private func appendHeartRateSample(_ sample: HeartRateSample) {
        var series = currentSession.heartRateSeries
        if series.count >= Self.maxHrSamplesPerSession {
            let dropCount = series.count - Self.maxHrSamplesPerSession + 1
            series.removeFirst(dropCount)
        }
        series.append(sample)
        currentSession.heartRateSeries = series
    }

    private func handleShotCaptured(_ shot: PendingShot) {
        let releaseBpm = shot.hrAtReleaseBpm > 0 ? shot.hrAtReleaseBpm : heartRate.currentBpm
        let drawBpm = shot.hrAtDrawBpm > 0
            ? shot.hrAtDrawBpm
            : (hrAtCurrentDraw > 0 ? hrAtCurrentDraw : releaseBpm)

        let enriched = PendingShot(
            drawTimeMs: shot.drawTimeMs,
            peakAccel: shot.peakAccel,
            peakGyro: shot.peakGyro,
            hrAtDrawBpm: drawBpm,
            hrAtReleaseBpm: releaseBpm,
            autoDetected: shot.autoDetected,
            timestamp: shot.timestamp
        )

        lastShotMs = enriched.drawTimeMs
        hrAtCurrentDraw = 0
        HapticService.onShotReleased(enabled: settings.hapticsEnabled)

        pendingQueue.append(enriched)
        if settings.autoPromptScore {
            showScorePicker = true
        }
    }

    func logScoreForPending(_ option: ScoreOption) {
        let activeShot = activePendingShot
        let newArrow = ArrowRecord(
            id: "arr_\(currentEpochMs())_\(currentSession.arrows.count)",
            endNumber: currentEndNumber,
            arrowInEnd: nextArrowInEnd,
            drawTimeMs: activeShot.drawTimeMs,
            scoreLabel: option.label,
            scoreValue: option.value,
            isX: option.isX,
            timestamp: activeShot.timestamp,
            peakAccel: activeShot.peakAccel,
            peakGyro: activeShot.peakGyro,
            hrAtDrawBpm: activeShot.hrAtDrawBpm,
            hrAtReleaseBpm: activeShot.hrAtReleaseBpm,
            autoDetected: activeShot.autoDetected
        )
        currentSession.arrows.append(newArrow)
        storage.saveCurrentSession(currentSession)
        HapticService.onScoreLogged(enabled: settings.hapticsEnabled)

        if !pendingQueue.isEmpty {
            pendingQueue.removeFirst()
        }
        if pendingQueue.isEmpty {
            showScorePicker = false
        }
    }

    func discardPendingShot() {
        if !pendingQueue.isEmpty {
            pendingQueue.removeFirst()
        }
        if pendingQueue.isEmpty {
            showScorePicker = false
        }
    }

    func undoLastArrow() {
        guard !currentSession.arrows.isEmpty else { return }
        currentSession.arrows.removeLast()
        storage.saveCurrentSession(currentSession)
    }

    func startNewSession() {
        if !currentSession.arrows.isEmpty {
            pastSessions = storage.archiveSession(currentSession)
        }
        let fresh = createEmptySession(
            arrowsPerEnd: settings.arrowsPerEnd,
            distanceMeters: settings.distanceMeters
        )
        currentSession = fresh
        pendingQueue = []
        lastShotMs = 0
        liveDrawMs = 0
        heartRate.resetCounter()
        storage.saveCurrentSession(fresh)
        activePage = 0
    }

    func updateSettings(_ next: AppSettings) {
        let hrChanged = next.trackHeartRate != settings.trackHeartRate
        settings = next
        detector.configure(
            sensitivity: next.sensitivity,
            watchHand: next.watchHand,
            calibration: next.calibration(for: next.watchHand)
        )

        if hrChanged {
            if next.trackHeartRate && trackingActive {
                Task {
                    await heartRate.requestPermissionAndStart(distanceMeters: next.distanceMeters)
                }
            } else if !next.trackHeartRate {
                heartRate.stop()
            }
        }

        if currentSession.arrows.isEmpty {
            currentSession = SessionRecord(
                id: currentSession.id,
                startedAt: currentSession.startedAt,
                arrowsPerEnd: next.arrowsPerEnd,
                distanceMeters: next.distanceMeters,
                arrows: [],
                heartRateSeries: currentSession.heartRateSeries
            )
            storage.saveCurrentSession(currentSession)
        }
        storage.saveSettings(next)
    }

    func toggleTracking() {
        trackingActive.toggle()
        if trackingActive {
            detector.start()
            if settings.trackHeartRate {
                Task {
                    await heartRate.requestPermissionAndStart(distanceMeters: settings.distanceMeters)
                }
            }
        } else {
            detector.stop()
            heartRate.stop()
            detectorState = .IDLE
            liveDrawMs = 0
        }
    }

    func simulateShot() {
        let simDrawHr = 75
        let simReleaseHr = 72
        heartRate.injectSimulatedSample(bpm: simDrawHr)
        heartRate.injectSimulatedSample(bpm: simReleaseHr)
        detector.simulateShot(drawTimeMs: 3280, hrDraw: simDrawHr, hrRelease: simReleaseHr)
    }

    func resetPeaks() {
        detector.resetPeaks()
    }

    func openExport(for session: SessionRecord) {
        exportTargetSession = session
    }

    func closeExport() {
        exportTargetSession = nil
    }

    func calibrateRest() {
        calibrationTask?.cancel()
        calibrationTask = Task {
            calibrationStatus = "Hold rest..."
            try? await Task.sleep(nanoseconds: 700_000_000)
            guard !Task.isCancelled else { return }
            guard let vec = await detector.captureGravityUnitVector() else {
                calibrationStatus = "Sensor unavailable"
                return
            }
            var next = settings
            var cal = next.calibration(for: next.watchHand) ?? HandCalibration()
            cal.rest = vec
            next.setCalibration(cal, for: next.watchHand)
            updateSettings(next)
            HapticService.onDrawLocked(enabled: settings.hapticsEnabled)
            calibrationStatus = "Rest saved"
        }
    }

    func calibrateAnchorWithCountdown() {
        calibrationTask?.cancel()
        calibrationTask = Task {
            for sec in stride(from: 3, through: 1, by: -1) {
                calibrationStatus = "Raise bow... \(sec)"
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard !Task.isCancelled else { return }
            }
            calibrationStatus = "Hold anchor..."
            HapticService.onDrawLocked(enabled: settings.hapticsEnabled)
            try? await Task.sleep(nanoseconds: 500_000_000)
            guard !Task.isCancelled else { return }
            guard let vec = await detector.captureGravityUnitVector() else {
                calibrationStatus = "Sensor unavailable"
                return
            }
            var next = settings
            var cal = next.calibration(for: next.watchHand) ?? HandCalibration()
            cal.anchor = vec
            next.setCalibration(cal, for: next.watchHand)
            updateSettings(next)
            HapticService.onShotReleased(enabled: settings.hapticsEnabled)
            calibrationStatus = "Anchor saved"
        }
    }

    func clearCalibration() {
        calibrationTask?.cancel()
        var next = settings
        next.setCalibration(nil, for: next.watchHand)
        updateSettings(next)
        calibrationStatus = "Reset to default"
    }
}
