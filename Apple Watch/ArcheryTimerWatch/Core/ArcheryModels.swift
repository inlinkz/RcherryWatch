import Foundation

public enum DetectorState: String, Codable, Sendable, CaseIterable {
    case IDLE
    case DRAWING
    case HOLDING
    case RELEASED
    case COOLDOWN
}

public struct GravityVector: Codable, Sendable, Equatable {
    public var x: Double
    public var y: Double
    public var z: Double

    public init(x: Double, y: Double, z: Double) {
        self.x = x
        self.y = y
        self.z = z
    }
}

public struct HandCalibration: Codable, Sendable, Equatable {
    public var rest: GravityVector?
    public var anchor: GravityVector?

    public init(rest: GravityVector? = nil, anchor: GravityVector? = nil) {
        self.rest = rest
        self.anchor = anchor
    }
}

public enum SensitivityLevel: String, Codable, Sendable, CaseIterable {
    case LOW
    case MEDIUM
    case HIGH
}

public enum WatchHand: String, Codable, Sendable, CaseIterable {
    case BOW_HAND
    case STRING_HAND
}

public struct ScoreOption: Codable, Sendable, Equatable, Identifiable {
    public var id: String { label }
    public let label: String
    public let value: Int
    public let isX: Bool
    public let bgColor: String
    public let textColor: String
    public let borderColor: String

    public init(
        label: String,
        value: Int,
        isX: Bool,
        bgColor: String,
        textColor: String,
        borderColor: String
    ) {
        self.label = label
        self.value = value
        self.isX = isX
        self.bgColor = bgColor
        self.textColor = textColor
        self.borderColor = borderColor
    }
}

public struct HeartRateSample: Codable, Sendable, Equatable {
    public let timestamp: Int64
    public let bpm: Int

    public init(timestamp: Int64, bpm: Int) {
        self.timestamp = timestamp
        self.bpm = bpm
    }
}

public struct ArrowRecord: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let endNumber: Int
    public let arrowInEnd: Int
    public let drawTimeMs: Int
    public let scoreLabel: String
    public let scoreValue: Int
    public let isX: Bool
    public let timestamp: Int64
    public let peakAccel: Double
    public let peakGyro: Double
    public let hrAtDrawBpm: Int
    public let hrAtReleaseBpm: Int
    public let autoDetected: Bool

    public init(
        id: String,
        endNumber: Int,
        arrowInEnd: Int,
        drawTimeMs: Int,
        scoreLabel: String,
        scoreValue: Int,
        isX: Bool,
        timestamp: Int64,
        peakAccel: Double,
        peakGyro: Double,
        hrAtDrawBpm: Int,
        hrAtReleaseBpm: Int,
        autoDetected: Bool
    ) {
        self.id = id
        self.endNumber = endNumber
        self.arrowInEnd = arrowInEnd
        self.drawTimeMs = drawTimeMs
        self.scoreLabel = scoreLabel
        self.scoreValue = scoreValue
        self.isX = isX
        self.timestamp = timestamp
        self.peakAccel = peakAccel
        self.peakGyro = peakGyro
        self.hrAtDrawBpm = hrAtDrawBpm
        self.hrAtReleaseBpm = hrAtReleaseBpm
        self.autoDetected = autoDetected
    }
}

public struct EndSummary: Codable, Sendable, Equatable, Identifiable {
    public var id: String { "end_\(endNumber)_\(arrows.count)" }
    public let endNumber: Int
    public let arrows: [ArrowRecord]
    public let totalScore: Int
    public let xCount: Int
    public let avgDrawTimeMs: Int
    public let avgHrBpm: Int

    public init(
        endNumber: Int,
        arrows: [ArrowRecord],
        totalScore: Int,
        xCount: Int,
        avgDrawTimeMs: Int,
        avgHrBpm: Int
    ) {
        self.endNumber = endNumber
        self.arrows = arrows
        self.totalScore = totalScore
        self.xCount = xCount
        self.avgDrawTimeMs = avgDrawTimeMs
        self.avgHrBpm = avgHrBpm
    }
}

public struct SessionRecord: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let startedAt: Int64
    public let arrowsPerEnd: Int
    public let distanceMeters: Int
    public var arrows: [ArrowRecord]
    public var heartRateSeries: [HeartRateSample]

    public init(
        id: String,
        startedAt: Int64,
        arrowsPerEnd: Int,
        distanceMeters: Int,
        arrows: [ArrowRecord],
        heartRateSeries: [HeartRateSample]
    ) {
        self.id = id
        self.startedAt = startedAt
        self.arrowsPerEnd = arrowsPerEnd
        self.distanceMeters = distanceMeters
        self.arrows = arrows
        self.heartRateSeries = heartRateSeries
    }
}

public struct AppSettings: Codable, Sendable, Equatable {
    public var arrowsPerEnd: Int
    public var distanceMeters: Int
    public var archerName: String
    public var watchHand: WatchHand
    public var sensitivity: SensitivityLevel
    public var autoPromptScore: Bool
    public var hapticsEnabled: Bool
    public var trackHeartRate: Bool
    public var keepScreenOn: Bool
    public var bowCalibration: HandCalibration?
    public var stringCalibration: HandCalibration?

    public init(
        arrowsPerEnd: Int = 3,
        distanceMeters: Int = 18,
        archerName: String = "archer",
        watchHand: WatchHand = .BOW_HAND,
        sensitivity: SensitivityLevel = .MEDIUM,
        autoPromptScore: Bool = true,
        hapticsEnabled: Bool = true,
        trackHeartRate: Bool = true,
        keepScreenOn: Bool = true,
        bowCalibration: HandCalibration? = nil,
        stringCalibration: HandCalibration? = nil
    ) {
        self.arrowsPerEnd = arrowsPerEnd
        self.distanceMeters = distanceMeters
        self.archerName = archerName
        self.watchHand = watchHand
        self.sensitivity = sensitivity
        self.autoPromptScore = autoPromptScore
        self.hapticsEnabled = hapticsEnabled
        self.trackHeartRate = trackHeartRate
        self.keepScreenOn = keepScreenOn
        self.bowCalibration = bowCalibration
        self.stringCalibration = stringCalibration
    }

    public func calibration(for hand: WatchHand) -> HandCalibration? {
        hand == .BOW_HAND ? bowCalibration : stringCalibration
    }

    public mutating func setCalibration(_ cal: HandCalibration?, for hand: WatchHand) {
        if hand == .BOW_HAND {
            bowCalibration = cal
        } else {
            stringCalibration = cal
        }
    }
}

public struct SessionStats: Codable, Sendable, Equatable {
    public let totalScore: Int
    public let maxPossibleScore: Int
    public let arrowCount: Int
    public let xCount: Int
    public let tenCount: Int
    public let avgDrawTimeMs: Int
    public let minDrawTimeMs: Int
    public let maxDrawTimeMs: Int
    public let avgHrBpm: Int
    public let minHrBpm: Int
    public let maxHrBpm: Int

    public init(
        totalScore: Int,
        maxPossibleScore: Int,
        arrowCount: Int,
        xCount: Int,
        tenCount: Int,
        avgDrawTimeMs: Int,
        minDrawTimeMs: Int,
        maxDrawTimeMs: Int,
        avgHrBpm: Int,
        minHrBpm: Int,
        maxHrBpm: Int
    ) {
        self.totalScore = totalScore
        self.maxPossibleScore = maxPossibleScore
        self.arrowCount = arrowCount
        self.xCount = xCount
        self.tenCount = tenCount
        self.avgDrawTimeMs = avgDrawTimeMs
        self.minDrawTimeMs = minDrawTimeMs
        self.maxDrawTimeMs = maxDrawTimeMs
        self.avgHrBpm = avgHrBpm
        self.minHrBpm = minHrBpm
        self.maxHrBpm = maxHrBpm
    }
}

public struct SensorTelemetry: Codable, Sendable, Equatable {
    public var linearAccel: Double
    public var gyroMag: Double
    public var pitchDeg: Double
    public var peakAccel: Double
    public var peakGyro: Double
    public var isRaised: Bool
    public var sensorAvailable: Bool

    public init(
        linearAccel: Double = 0,
        gyroMag: Double = 0,
        pitchDeg: Double = 0,
        peakAccel: Double = 0,
        peakGyro: Double = 0,
        isRaised: Bool = false,
        sensorAvailable: Bool = false
    ) {
        self.linearAccel = linearAccel
        self.gyroMag = gyroMag
        self.pitchDeg = pitchDeg
        self.peakAccel = peakAccel
        self.peakGyro = peakGyro
        self.isRaised = isRaised
        self.sensorAvailable = sensorAvailable
    }
}

public struct HeartRateStatus: Codable, Sendable, Equatable {
    public var currentBpm: Int
    public var permissionGranted: Bool
    public var sensorActive: Bool
    public var sampleCount: Int

    public init(
        currentBpm: Int = 0,
        permissionGranted: Bool = false,
        sensorActive: Bool = false,
        sampleCount: Int = 0
    ) {
        self.currentBpm = currentBpm
        self.permissionGranted = permissionGranted
        self.sensorActive = sensorActive
        self.sampleCount = sampleCount
    }
}

public struct PendingShot: Codable, Sendable, Equatable {
    public let drawTimeMs: Int
    public let peakAccel: Double
    public let peakGyro: Double
    public let hrAtDrawBpm: Int
    public let hrAtReleaseBpm: Int
    public let autoDetected: Bool
    public let timestamp: Int64

    public init(
        drawTimeMs: Int,
        peakAccel: Double,
        peakGyro: Double,
        hrAtDrawBpm: Int,
        hrAtReleaseBpm: Int,
        autoDetected: Bool,
        timestamp: Int64
    ) {
        self.drawTimeMs = drawTimeMs
        self.peakAccel = peakAccel
        self.peakGyro = peakGyro
        self.hrAtDrawBpm = hrAtDrawBpm
        self.hrAtReleaseBpm = hrAtReleaseBpm
        self.autoDetected = autoDetected
        self.timestamp = timestamp
    }
}

public struct OadfExportBundle: Codable, Sendable, Equatable {
    public let stamp: String
    public let dateStr: String
    public let archerSlug: String
    public let oadfYaml: String
    public let sessionYaml: String
    public let scorecardYaml: String
    public let heartCsv: String
    public let shotsCsv: String
    public let combinedJson: String
    public var folderPath: String
    public var zipPath: String
    public var zipReady: Bool

    public init(
        stamp: String,
        dateStr: String,
        archerSlug: String,
        oadfYaml: String,
        sessionYaml: String,
        scorecardYaml: String,
        heartCsv: String,
        shotsCsv: String,
        combinedJson: String,
        folderPath: String = "",
        zipPath: String = "",
        zipReady: Bool = false
    ) {
        self.stamp = stamp
        self.dateStr = dateStr
        self.archerSlug = archerSlug
        self.oadfYaml = oadfYaml
        self.sessionYaml = sessionYaml
        self.scorecardYaml = scorecardYaml
        self.heartCsv = heartCsv
        self.shotsCsv = shotsCsv
        self.combinedJson = combinedJson
        self.folderPath = folderPath
        self.zipPath = zipPath
        self.zipReady = zipReady
    }
}

public let TARGET_SCORE_OPTIONS: [ScoreOption] = [
    ScoreOption(label: "X",  value: 10, isX: true,  bgColor: "#FACC15", textColor: "#000000", borderColor: "#FEF08A"),
    ScoreOption(label: "10", value: 10, isX: false, bgColor: "#FACC15", textColor: "#000000", borderColor: "#EAB308"),
    ScoreOption(label: "9",  value: 9,  isX: false, bgColor: "#FDE047", textColor: "#000000", borderColor: "#CA8A04"),
    ScoreOption(label: "8",  value: 8,  isX: false, bgColor: "#EF4444", textColor: "#FFFFFF", borderColor: "#FCA5A5"),
    ScoreOption(label: "7",  value: 7,  isX: false, bgColor: "#DC2626", textColor: "#FFFFFF", borderColor: "#F87171"),
    ScoreOption(label: "6",  value: 6,  isX: false, bgColor: "#3B82F6", textColor: "#FFFFFF", borderColor: "#93C5FD"),
    ScoreOption(label: "5",  value: 5,  isX: false, bgColor: "#2563EB", textColor: "#FFFFFF", borderColor: "#60A5FA"),
    ScoreOption(label: "4",  value: 4,  isX: false, bgColor: "#1F2937", textColor: "#FFFFFF", borderColor: "#6B7280"),
    ScoreOption(label: "3",  value: 3,  isX: false, bgColor: "#111827", textColor: "#FFFFFF", borderColor: "#4B5563"),
    ScoreOption(label: "2",  value: 2,  isX: false, bgColor: "#F3F4F6", textColor: "#000000", borderColor: "#D1D5DB"),
    ScoreOption(label: "1",  value: 1,  isX: false, bgColor: "#E5E7EB", textColor: "#000000", borderColor: "#9CA3AF"),
    ScoreOption(label: "M",  value: 0,  isX: false, bgColor: "#4B5563", textColor: "#FFFFFF", borderColor: "#9CA3AF")
]

public func currentEpochMs() -> Int64 {
    Int64((Date().timeIntervalSince1970 * 1000.0).rounded())
}

public func createDefaultSettings() -> AppSettings {
    AppSettings()
}

public func createEmptySession(
    arrowsPerEnd: Int,
    distanceMeters: Int = 18,
    nowMs: Int64 = currentEpochMs()
) -> SessionRecord {
    SessionRecord(
        id: "session_\(nowMs)",
        startedAt: nowMs,
        arrowsPerEnd: arrowsPerEnd,
        distanceMeters: distanceMeters,
        arrows: [],
        heartRateSeries: []
    )
}

public func getScoreOption(label: String) -> ScoreOption {
    for option in TARGET_SCORE_OPTIONS where option.label == label {
        return option
    }
    return TARGET_SCORE_OPTIONS[TARGET_SCORE_OPTIONS.count - 1]
}

public func formatDrawTime(_ ms: Int) -> String {
    if ms <= 0 {
        return "0.00s"
    }
    let seconds = Double(ms) / 1000.0
    return String(format: "%.2fs", seconds)
}

public func formatDrawTimeShort(_ ms: Int) -> String {
    if ms <= 0 {
        return "0.0s"
    }
    let seconds = Double(ms) / 1000.0
    return String(format: "%.1fs", seconds)
}

public func computeSessionStats(_ session: SessionRecord) -> SessionStats {
    let arrows = session.arrows
    var totalScore = 0
    var xCount = 0
    var tenCount = 0
    var totalDrawMs = 0
    var minDrawMs = Int.max
    var maxDrawMs = 0
    var timedCount = 0

    var hrSum = 0
    var hrCount = 0
    var minHr = Int.max
    var maxHr = 0

    for a in arrows {
        totalScore += a.scoreValue
        if a.isX {
            xCount += 1
        }
        if a.scoreValue == 10 {
            tenCount += 1
        }
        if a.drawTimeMs > 0 {
            totalDrawMs += a.drawTimeMs
            timedCount += 1
            if a.drawTimeMs < minDrawMs {
                minDrawMs = a.drawTimeMs
            }
            if a.drawTimeMs > maxDrawMs {
                maxDrawMs = a.drawTimeMs
            }
        }
    }

    for sample in session.heartRateSeries where sample.bpm > 0 {
        hrSum += sample.bpm
        hrCount += 1
        if sample.bpm < minHr {
            minHr = sample.bpm
        }
        if sample.bpm > maxHr {
            maxHr = sample.bpm
        }
    }

    // Fallback to per-arrow HR if continuous series is empty
    if hrCount == 0 {
        for a in arrows {
            let bpm = a.hrAtReleaseBpm > 0 ? a.hrAtReleaseBpm : a.hrAtDrawBpm
            if bpm > 0 {
                hrSum += bpm
                hrCount += 1
                if bpm < minHr {
                    minHr = bpm
                }
                if bpm > maxHr {
                    maxHr = bpm
                }
            }
        }
    }

    let avgDraw = timedCount > 0 ? Int((Double(totalDrawMs) / Double(timedCount)).rounded()) : 0
    let avgHr = hrCount > 0 ? Int((Double(hrSum) / Double(hrCount)).rounded()) : 0

    return SessionStats(
        totalScore: totalScore,
        maxPossibleScore: arrows.count * 10,
        arrowCount: arrows.count,
        xCount: xCount,
        tenCount: tenCount,
        avgDrawTimeMs: avgDraw,
        minDrawTimeMs: timedCount > 0 ? minDrawMs : 0,
        maxDrawTimeMs: timedCount > 0 ? maxDrawMs : 0,
        avgHrBpm: avgHr,
        minHrBpm: hrCount > 0 ? minHr : 0,
        maxHrBpm: hrCount > 0 ? maxHr : 0
    )
}

public func groupArrowsByEnd(arrows: [ArrowRecord], arrowsPerEnd: Int) -> [EndSummary] {
    let safePerEnd = arrowsPerEnd > 0 ? arrowsPerEnd : 3
    if arrows.isEmpty {
        return []
    }

    var maxEnd = 1
    for (idx, arrow) in arrows.enumerated() {
        let endNum = arrow.endNumber > 0 ? arrow.endNumber : (idx / safePerEnd) + 1
        if endNum > maxEnd {
            maxEnd = endNum
        }
    }

    var ends: [EndSummary] = []
    for e in 1...maxEnd {
        var endArrows: [ArrowRecord] = []
        var totalScore = 0
        var xCount = 0
        var totalDraw = 0
        var timed = 0
        var hrSum = 0
        var hrCount = 0

        for (idx, a) in arrows.enumerated() {
            let endNum = a.endNumber > 0 ? a.endNumber : (idx / safePerEnd) + 1
            if endNum == e {
                endArrows.append(a)
                totalScore += a.scoreValue
                if a.isX {
                    xCount += 1
                }
                if a.drawTimeMs > 0 {
                    totalDraw += a.drawTimeMs
                    timed += 1
                }
                let bpm = a.hrAtReleaseBpm > 0 ? a.hrAtReleaseBpm : a.hrAtDrawBpm
                if bpm > 0 {
                    hrSum += bpm
                    hrCount += 1
                }
            }
        }

        if !endArrows.isEmpty {
            ends.append(EndSummary(
                endNumber: e,
                arrows: endArrows,
                totalScore: totalScore,
                xCount: xCount,
                avgDrawTimeMs: timed > 0 ? Int((Double(totalDraw) / Double(timed)).rounded()) : 0,
                avgHrBpm: hrCount > 0 ? Int((Double(hrSum) / Double(hrCount)).rounded()) : 0
            ))
        }
    }

    return ends
}
