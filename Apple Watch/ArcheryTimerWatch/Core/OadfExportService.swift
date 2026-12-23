import Foundation

private enum ArrowValueJSON: Encodable {
    case int(Int)
    case string(String)

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .int(let v):
            try container.encode(v)
        case .string(let s):
            try container.encode(s)
        }
    }
}

private struct OadfJsonEnd: Encodable {
    let end: Int
    let arrows: [ArrowValueJSON]
    let draw_times_ms: [Int]
    let heart_rates_bpm: [Int]
    let end_total: Int
}

private struct OadfJsonHeartSample: Encodable {
    let time: String
    let bpm: Int
}

private struct OadfJsonShotDetail: Encodable {
    let time: String
    let end: Int
    let arrow: Int
    let score: String
    let score_value: Int
    let is_x: Bool
    let draw_time_ms: Int
    let hr_draw_bpm: Int
    let hr_release_bpm: Int
    let peak_accel_ms2: Double
    let peak_gyro_rads: Double
    let auto_detected: Bool
}

private struct OadfCombinedJson: Encodable {
    let oadf: Int
    let type: String
    let generator: String
    let date: String
    let started_at: String
    let ended_at: String
    let distance: Int
    let target_face: String
    let arrows_per_end: Int
    let total_score: Int
    let x_count: Int
    let avg_draw_time_ms: Int
    let avg_hr_bpm: Int
    let min_hr_bpm: Int
    let max_hr_bpm: Int
    let ends: [OadfJsonEnd]
    let shots: [OadfJsonShotDetail]
    let heart_rate_series: [OadfJsonHeartSample]
}

/**
 * Generates Open Archery Data Format v1 (https://oadf.dev/) packages matching
 * the Huawei Watch 5 `OadfExportService.ets` byte-for-schema:
 *   oadf.yaml
 *   archers/<archer>/<YYYY-MM-DD>.session.yaml
 *   archers/<archer>/scorecards/<YYYY-MM-DD-HHMM>.scorecard.yaml
 *   archers/<archer>/series/heart-<YYYY-MM-DD-HHMM>.csv
 *   archers/<archer>/series/shots-<YYYY-MM-DD-HHMM>.csv
 * plus a `.oadf.zip` archive and single-file `.oadf.json`.
 */
public enum OadfExportService {
    private static func utcCalendar() -> Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }

    public static func pad2(_ n: Int) -> String {
        n < 10 ? "0\(n)" : "\(n)"
    }

    public static func toUtcIso(_ ts: Int64) -> String {
        let wholeSeconds = Double(ts / 1000)
        var millis = Int(ts % 1000)
        var adjustedSeconds = wholeSeconds
        if millis < 0 {
            millis += 1000
            adjustedSeconds -= 1
        }
        let date = Date(timeIntervalSince1970: adjustedSeconds)
        let comps = utcCalendar().dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        let y = comps.year ?? 1970
        let mo = pad2(comps.month ?? 1)
        let d = pad2(comps.day ?? 1)
        let h = pad2(comps.hour ?? 0)
        let mi = pad2(comps.minute ?? 0)
        let s = pad2(comps.second ?? 0)
        let ms = String(format: "%03d", millis)
        return "\(y)-\(mo)-\(d)T\(h):\(mi):\(s).\(ms)Z"
    }

    public static func toUtcDateStr(_ ts: Int64) -> String {
        let date = Date(timeIntervalSince1970: Double(ts) / 1000.0)
        let comps = utcCalendar().dateComponents([.year, .month, .day], from: date)
        let y = comps.year ?? 1970
        let mo = pad2(comps.month ?? 1)
        let d = pad2(comps.day ?? 1)
        return "\(y)-\(mo)-\(d)"
    }

    public static func toUtcStamp(_ ts: Int64) -> String {
        let date = Date(timeIntervalSince1970: Double(ts) / 1000.0)
        let comps = utcCalendar().dateComponents([.hour, .minute], from: date)
        let datePart = toUtcDateStr(ts)
        let timePart = "\(pad2(comps.hour ?? 0))\(pad2(comps.minute ?? 0))"
        return "\(datePart)-\(timePart)"
    }

    public static func sanitizeSlug(_ name: String) -> String {
        let lower = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var out = ""
        for ch in lower.unicodeScalars {
            let v = ch.value
            let isLowerAlpha = v >= 97 && v <= 122
            let isDigit = v >= 48 && v <= 57
            if isLowerAlpha || isDigit || ch == "-" || ch == "_" {
                out.unicodeScalars.append(ch)
            } else if ch == " " {
                out.append("-")
            }
        }
        return out.isEmpty ? "archer" : out
    }

    public static func formatOadfArrowToken(_ arrow: ArrowRecord) -> String {
        if arrow.isX || arrow.scoreLabel == "X" {
            return "X"
        }
        if arrow.scoreValue <= 0 || arrow.scoreLabel == "M" {
            return "M"
        }
        return "\(arrow.scoreValue)"
    }

    private static func formatDoubleCompact(_ value: Double) -> String {
        if value == value.rounded() {
            return String(format: "%.0f", value)
        }
        var text = String(format: "%.2f", value)
        while text.hasSuffix("0") {
            text.removeLast()
        }
        if text.hasSuffix(".") {
            text.removeLast()
        }
        return text
    }

    public static func buildBundleContents(
        session: SessionRecord,
        archerName: String,
        nowMs: Int64 = currentEpochMs()
    ) -> OadfExportBundle {
        let startTs = session.startedAt > 0 ? session.startedAt : nowMs
        var endTs = startTs
        for arrow in session.arrows where arrow.timestamp > endTs {
            endTs = arrow.timestamp
        }
        for sample in session.heartRateSeries where sample.timestamp > endTs {
            endTs = sample.timestamp
        }

        let dateStr = toUtcDateStr(startTs)
        let stamp = toUtcStamp(startTs)
        let archerSlug = sanitizeSlug(archerName)
        let stats = computeSessionStats(session)
        let ends = groupArrowsByEnd(arrows: session.arrows, arrowsPerEnd: session.arrowsPerEnd)
        let distance = session.distanceMeters > 0 ? session.distanceMeters : 18
        let targetFace = distance <= 25 ? "40cm" : "122cm"

        let scorecardRel = "scorecards/\(stamp).scorecard.yaml"
        let heartRel = "series/heart-\(stamp).csv"
        let shotsRel = "series/shots-\(stamp).csv"

        // 1. Package root manifest: oadf.yaml
        let oadfYaml = [
            "oadf: 1",
            "type: package",
            "created: \"\(toUtcIso(nowMs))\"",
            "generator: \"Archery Timer (Apple Watch)\"",
            "archers:",
            "  - \"\(archerSlug)\"",
            ""
        ].joined(separator: "\n")

        // 2. Session document: archers/<archer>/<YYYY-MM-DD>.session.yaml
        let sessionYaml = [
            "oadf: 1",
            "type: session",
            "date: \"\(dateStr)\"",
            "started_at: \"\(toUtcIso(startTs))\"",
            "ended_at: \"\(toUtcIso(endTs))\"",
            "distance: \(distance)",
            "target_face: \"\(targetFace)\"",
            "device: \"Apple Watch\"",
            "arrows_count: \(stats.arrowCount)",
            "total_score: \(stats.totalScore)",
            "x_count: \(stats.xCount)",
            "avg_draw_time_ms: \(stats.avgDrawTimeMs)",
            "avg_hr_bpm: \(stats.avgHrBpm)",
            "min_hr_bpm: \(stats.minHrBpm)",
            "max_hr_bpm: \(stats.maxHrBpm)",
            "scorecards:",
            "  - \"\(scorecardRel)\"",
            "series:",
            "  - type: heart_rate",
            "    file: \"\(heartRel)\"",
            "  - type: shot_timing",
            "    file: \"\(shotsRel)\"",
            ""
        ].joined(separator: "\n")

        // 3. Scorecard document: archers/<archer>/scorecards/<stamp>.scorecard.yaml
        var scorecardLines: [String] = [
            "oadf: 1",
            "type: scorecard",
            "session: \"\(dateStr)\"",
            "date: \"\(dateStr)\"",
            "started_at: \"\(toUtcIso(startTs))\"",
            "distance: \(distance)",
            "target_face: \"\(targetFace)\"",
            "arrows_per_end: \(session.arrowsPerEnd)",
            "total_score: \(stats.totalScore)",
            "x_count: \(stats.xCount)",
            "ends:"
        ]

        var jsonEnds: [OadfJsonEnd] = []
        for endSummary in ends {
            var arrowTokens: [String] = []
            var arrowJsonValues: [ArrowValueJSON] = []
            var drawTimes: [Int] = []
            var hrValues: [Int] = []

            for arr in endSummary.arrows {
                let tok = formatOadfArrowToken(arr)
                arrowTokens.append(tok)
                if tok == "X" || tok == "M" {
                    arrowJsonValues.append(.string(tok))
                } else {
                    arrowJsonValues.append(.int(arr.scoreValue))
                }
                drawTimes.append(arr.drawTimeMs)
                hrValues.append(arr.hrAtReleaseBpm > 0 ? arr.hrAtReleaseBpm : arr.hrAtDrawBpm)
            }

            scorecardLines.append("  - end: \(endSummary.endNumber)")
            scorecardLines.append("    arrows: [\(arrowTokens.joined(separator: ", "))]")
            scorecardLines.append("    draw_times_ms: [\(drawTimes.map(String.init).joined(separator: ", "))]")
            scorecardLines.append("    heart_rates_bpm: [\(hrValues.map(String.init).joined(separator: ", "))]")

            jsonEnds.append(OadfJsonEnd(
                end: endSummary.endNumber,
                arrows: arrowJsonValues,
                draw_times_ms: drawTimes,
                heart_rates_bpm: hrValues,
                end_total: endSummary.totalScore
            ))
        }
        if ends.isEmpty {
            scorecardLines.append("  []")
        }
        scorecardLines.append("")
        let scorecardYaml = scorecardLines.joined(separator: "\n")

        // 4. Sidecar Heart Rate CSV: archers/<archer>/series/heart-<stamp>.csv
        var heartLines: [String] = ["time,bpm"]
        var jsonHrSeries: [OadfJsonHeartSample] = []
        for sample in session.heartRateSeries {
            let iso = toUtcIso(sample.timestamp)
            heartLines.append("\(iso),\(sample.bpm)")
            jsonHrSeries.append(OadfJsonHeartSample(time: iso, bpm: sample.bpm))
        }
        if session.heartRateSeries.isEmpty {
            for arr in session.arrows {
                let bpm = arr.hrAtReleaseBpm > 0 ? arr.hrAtReleaseBpm : arr.hrAtDrawBpm
                if bpm > 0 {
                    let iso = toUtcIso(arr.timestamp)
                    heartLines.append("\(iso),\(bpm)")
                    jsonHrSeries.append(OadfJsonHeartSample(time: iso, bpm: bpm))
                }
            }
        }
        heartLines.append("")
        let heartCsv = heartLines.joined(separator: "\n")

        // 5. Sidecar Shot Timing & Telemetry CSV: archers/<archer>/series/shots-<stamp>.csv
        var shotLines: [String] = [
            "time,end,arrow,score,score_value,is_x,draw_time_ms,hr_draw_bpm,hr_release_bpm,peak_accel_ms2,peak_gyro_rads,auto_detected"
        ]
        var jsonShots: [OadfJsonShotDetail] = []
        for a in session.arrows {
            let iso = toUtcIso(a.timestamp)
            let tok = formatOadfArrowToken(a)
            let accelStr = formatDoubleCompact(a.peakAccel)
            let gyroStr = formatDoubleCompact(a.peakGyro)
            shotLines.append(
                "\(iso),\(a.endNumber),\(a.arrowInEnd),\(tok),\(a.scoreValue),\(a.isX ? "true" : "false")," +
                "\(a.drawTimeMs),\(a.hrAtDrawBpm),\(a.hrAtReleaseBpm),\(accelStr),\(gyroStr),\(a.autoDetected ? "true" : "false")"
            )
            jsonShots.append(OadfJsonShotDetail(
                time: iso,
                end: a.endNumber,
                arrow: a.arrowInEnd,
                score: tok,
                score_value: a.scoreValue,
                is_x: a.isX,
                draw_time_ms: a.drawTimeMs,
                hr_draw_bpm: a.hrAtDrawBpm,
                hr_release_bpm: a.hrAtReleaseBpm,
                peak_accel_ms2: a.peakAccel,
                peak_gyro_rads: a.peakGyro,
                auto_detected: a.autoDetected
            ))
        }
        shotLines.append("")
        let shotsCsv = shotLines.joined(separator: "\n")

        // 6. Combined single-file OADF JSON
        let combinedObj = OadfCombinedJson(
            oadf: 1,
            type: "scorecard",
            generator: "Archery Timer (Apple Watch)",
            date: dateStr,
            started_at: toUtcIso(startTs),
            ended_at: toUtcIso(endTs),
            distance: distance,
            target_face: targetFace,
            arrows_per_end: session.arrowsPerEnd,
            total_score: stats.totalScore,
            x_count: stats.xCount,
            avg_draw_time_ms: stats.avgDrawTimeMs,
            avg_hr_bpm: stats.avgHrBpm,
            min_hr_bpm: stats.minHrBpm,
            max_hr_bpm: stats.maxHrBpm,
            ends: jsonEnds,
            shots: jsonShots,
            heart_rate_series: jsonHrSeries
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes]
        let combinedData = (try? encoder.encode(combinedObj)) ?? Data("{}".utf8)
        let combinedJson = String(decoding: combinedData, as: UTF8.self)

        return OadfExportBundle(
            stamp: stamp,
            dateStr: dateStr,
            archerSlug: archerSlug,
            oadfYaml: oadfYaml,
            sessionYaml: sessionYaml,
            scorecardYaml: scorecardYaml,
            heartCsv: heartCsv,
            shotsCsv: shotsCsv,
            combinedJson: combinedJson
        )
    }

    public static func writeOadfToStorage(
        baseDirectory: URL?,
        session: SessionRecord,
        archerName: String,
        nowMs: Int64 = currentEpochMs()
    ) -> OadfExportBundle {
        var bundle = buildBundleContents(session: session, archerName: archerName, nowMs: nowMs)
        guard let rootDir = baseDirectory else {
            return bundle
        }

        let fm = FileManager.default
        let exportsDir = rootDir.appendingPathComponent("oadf_exports", isDirectory: true)
        let pkgDir = exportsDir.appendingPathComponent("archery-\(bundle.stamp)", isDirectory: true)
        let archerDir = pkgDir.appendingPathComponent("archers/\(bundle.archerSlug)", isDirectory: true)
        let scorecardsDir = archerDir.appendingPathComponent("scorecards", isDirectory: true)
        let seriesDir = archerDir.appendingPathComponent("series", isDirectory: true)
        let zipUrl = exportsDir.appendingPathComponent("archery-\(bundle.stamp).oadf.zip")
        let jsonUrl = exportsDir.appendingPathComponent("archery-\(bundle.stamp).oadf.json")

        do {
            try fm.createDirectory(at: scorecardsDir, withIntermediateDirectories: true)
            try fm.createDirectory(at: seriesDir, withIntermediateDirectories: true)

            let oadfData = Data(bundle.oadfYaml.utf8)
            let sessionData = Data(bundle.sessionYaml.utf8)
            let scorecardData = Data(bundle.scorecardYaml.utf8)
            let heartData = Data(bundle.heartCsv.utf8)
            let shotsData = Data(bundle.shotsCsv.utf8)
            let jsonData = Data(bundle.combinedJson.utf8)

            try oadfData.write(to: pkgDir.appendingPathComponent("oadf.yaml"), options: .atomic)
            try sessionData.write(to: archerDir.appendingPathComponent("\(bundle.dateStr).session.yaml"), options: .atomic)
            try scorecardData.write(to: scorecardsDir.appendingPathComponent("\(bundle.stamp).scorecard.yaml"), options: .atomic)
            try heartData.write(to: seriesDir.appendingPathComponent("heart-\(bundle.stamp).csv"), options: .atomic)
            try shotsData.write(to: seriesDir.appendingPathComponent("shots-\(bundle.stamp).csv"), options: .atomic)
            try jsonData.write(to: jsonUrl, options: .atomic)

            let zipEntries: [(path: String, data: Data)] = [
                ("oadf.yaml", oadfData),
                ("archers/\(bundle.archerSlug)/\(bundle.dateStr).session.yaml", sessionData),
                ("archers/\(bundle.archerSlug)/scorecards/\(bundle.stamp).scorecard.yaml", scorecardData),
                ("archers/\(bundle.archerSlug)/series/heart-\(bundle.stamp).csv", heartData),
                ("archers/\(bundle.archerSlug)/series/shots-\(bundle.stamp).csv", shotsData)
            ]
            let zipBytes = ZipArchiveWriter.buildArchive(entries: zipEntries)
            try zipBytes.write(to: zipUrl, options: .atomic)

            bundle.folderPath = pkgDir.path
            bundle.zipPath = zipUrl.path
            bundle.zipReady = true
        } catch {
            bundle.folderPath = pkgDir.path
            bundle.zipPath = zipUrl.path
            bundle.zipReady = false
        }

        return bundle
    }
}
