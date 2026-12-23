import XCTest
import Foundation
@testable import ArcheryCore
#if canImport(CoreImage) && canImport(CoreGraphics)
import CoreImage
import CoreGraphics
#endif

final class ArcheryCoreTests: XCTestCase {
    private func makeSampleSession() -> SessionRecord {
        let baseTs: Int64 = 1_766_500_000_000
        let arrows: [ArrowRecord] = [
            ArrowRecord(id: "a1", endNumber: 1, arrowInEnd: 1, drawTimeMs: 3200, scoreLabel: "X",  scoreValue: 10, isX: true,  timestamp: baseTs + 5_000,  peakAccel: 6.2, peakGyro: 3.3, hrAtDrawBpm: 74, hrAtReleaseBpm: 72, autoDetected: true),
            ArrowRecord(id: "a2", endNumber: 1, arrowInEnd: 2, drawTimeMs: 2800, scoreLabel: "10", scoreValue: 10, isX: false, timestamp: baseTs + 20_000, peakAccel: 5.9, peakGyro: 2.9, hrAtDrawBpm: 76, hrAtReleaseBpm: 75, autoDetected: true),
            ArrowRecord(id: "a3", endNumber: 1, arrowInEnd: 3, drawTimeMs: 3600, scoreLabel: "9",  scoreValue: 9,  isX: false, timestamp: baseTs + 35_000, peakAccel: 7.1, peakGyro: 3.8, hrAtDrawBpm: 78, hrAtReleaseBpm: 76, autoDetected: true),
            ArrowRecord(id: "a4", endNumber: 2, arrowInEnd: 1, drawTimeMs: 3000, scoreLabel: "8",  scoreValue: 8,  isX: false, timestamp: baseTs + 90_000, peakAccel: 5.5, peakGyro: 2.7, hrAtDrawBpm: 80, hrAtReleaseBpm: 78, autoDetected: true),
            ArrowRecord(id: "a5", endNumber: 2, arrowInEnd: 2, drawTimeMs: 3400, scoreLabel: "M",  scoreValue: 0,  isX: false, timestamp: baseTs + 110_000, peakAccel: 4.9, peakGyro: 2.4, hrAtDrawBpm: 82, hrAtReleaseBpm: 79, autoDetected: false),
            ArrowRecord(id: "a6", endNumber: 2, arrowInEnd: 3, drawTimeMs: 3100, scoreLabel: "X",  scoreValue: 10, isX: true,  timestamp: baseTs + 125_000, peakAccel: 6.4, peakGyro: 3.2, hrAtDrawBpm: 75, hrAtReleaseBpm: 73, autoDetected: true)
        ]
        let hrSeries: [HeartRateSample] = [
            HeartRateSample(timestamp: baseTs + 1_000, bpm: 71),
            HeartRateSample(timestamp: baseTs + 5_000, bpm: 72),
            HeartRateSample(timestamp: baseTs + 20_000, bpm: 75),
            HeartRateSample(timestamp: baseTs + 35_000, bpm: 76),
            HeartRateSample(timestamp: baseTs + 90_000, bpm: 78),
            HeartRateSample(timestamp: baseTs + 125_000, bpm: 73)
        ]
        return SessionRecord(
            id: "session_\(baseTs)",
            startedAt: baseTs,
            arrowsPerEnd: 3,
            distanceMeters: 18,
            arrows: arrows,
            heartRateSeries: hrSeries
        )
    }

    // MARK: - Models & Stats

    func testModelsAndFormatting() {
        XCTAssertEqual(TARGET_SCORE_OPTIONS.count, 12)
        XCTAssertEqual(getScoreOption(label: "X").isX, true)
        XCTAssertEqual(getScoreOption(label: "X").value, 10)
        XCTAssertEqual(getScoreOption(label: "M").value, 0)
        XCTAssertEqual(getScoreOption(label: "unknown").label, "M")
        XCTAssertEqual(formatDrawTime(0), "0.00s")
        XCTAssertEqual(formatDrawTime(3280), "3.28s")
        XCTAssertEqual(formatDrawTimeShort(0), "0.0s")
        XCTAssertEqual(formatDrawTimeShort(3280), "3.3s")
    }

    func testComputeSessionStatsAndHrFallback() {
        let session = makeSampleSession()
        let stats = computeSessionStats(session)
        XCTAssertEqual(stats.totalScore, 47)
        XCTAssertEqual(stats.maxPossibleScore, 60)
        XCTAssertEqual(stats.arrowCount, 6)
        XCTAssertEqual(stats.xCount, 2)
        XCTAssertEqual(stats.tenCount, 3)
        XCTAssertEqual(stats.minDrawTimeMs, 2800)
        XCTAssertEqual(stats.maxDrawTimeMs, 3600)
        XCTAssertEqual(stats.avgDrawTimeMs, 3183)
        XCTAssertEqual(stats.minHrBpm, 71)
        XCTAssertEqual(stats.maxHrBpm, 78)
        XCTAssertEqual(stats.avgHrBpm, 74)

        var fallbackSession = session
        fallbackSession.heartRateSeries = []
        let fallbackStats = computeSessionStats(fallbackSession)
        XCTAssertEqual(fallbackStats.minHrBpm, 72)
        XCTAssertEqual(fallbackStats.maxHrBpm, 79)
        XCTAssertEqual(fallbackStats.avgHrBpm, 76)
    }

    func testGroupArrowsByEnd() {
        let session = makeSampleSession()
        let ends3 = groupArrowsByEnd(arrows: session.arrows, arrowsPerEnd: 3)
        XCTAssertEqual(ends3.count, 2)
        XCTAssertEqual(ends3[0].totalScore, 29)
        XCTAssertEqual(ends3[0].xCount, 1)
        XCTAssertEqual(ends3[1].totalScore, 18)
        XCTAssertEqual(ends3[1].xCount, 1)
    }

    // MARK: - ShotDetectorEngine Physics

    func testDetectorHoldReleaseAndCooldown() {
        let engine = ShotDetectorEngine()
        engine.configure(sensitivity: .MEDIUM, watchHand: .BOW_HAND)

        // Initialize gravity with raised horizontal forearm (gx=0, gy=0, gz=9.81)
        var t: Int64 = 1000
        _ = engine.processAccelerometer(ax: 0, ay: 0, az: 9.81, nowMs: t)

        var locked = false
        for _ in 0..<25 { // 500 ms steady raised hold
            t += 20
            engine.processGyroscope(x: 0.05, y: 0.02, z: 0.01)
            let ev = engine.processAccelerometer(ax: 0.1, ay: 0.0, az: 9.81, nowMs: t)
            if let change = ev.stateChange, change.state == .HOLDING {
                locked = true
            }
        }
        XCTAssertTrue(locked, "Engine should lock into HOLDING after >= 450 ms steady raised hold")
        XCTAssertEqual(engine.state, .HOLDING)

        // Hold steadily for another 600 ms (total hold > 650 ms)
        for _ in 0..<30 {
            t += 20
            engine.processGyroscope(x: 0.04, y: 0.02, z: 0.01)
            _ = engine.processAccelerometer(ax: 0.05, ay: 0.0, az: 9.81, nowMs: t)
        }

        // Sharp release recoil spike (> 4.6 m/s^2)
        t += 20
        engine.processGyroscope(x: 1.5, y: 1.0, z: 0.5)
        let releaseEvents = engine.processAccelerometer(ax: 6.2, ay: 2.0, az: 9.81, nowMs: t)
        XCTAssertEqual(releaseEvents.stateChange?.state, .RELEASED)
        let shot = releaseEvents.shotDetected
        XCTAssertNotNil(shot)
        XCTAssertTrue(shot?.autoDetected == true)
        XCTAssertGreaterThanOrEqual(shot?.drawTimeMs ?? 0, 1000)
        XCTAssertEqual(engine.state, .COOLDOWN)

        // Wait through 1250 ms cooldown
        var rearmed = false
        for _ in 0..<65 {
            t += 20
            let ev = engine.processAccelerometer(ax: 0, ay: 0, az: 9.81, nowMs: t)
            if ev.stateChange?.state == .IDLE {
                rearmed = true
                break
            }
        }
        XCTAssertTrue(rearmed)
        XCTAssertEqual(engine.state, .IDLE)
    }

    func testDetectorSmoothLetDownAbortsWithoutShot() {
        let engine = ShotDetectorEngine()
        var t: Int64 = 1000
        _ = engine.processAccelerometer(ax: 0, ay: 0, az: 9.81, nowMs: t)

        // Lock hold
        for _ in 0..<26 {
            t += 20
            engine.processGyroscope(x: 0, y: 0, z: 0)
            _ = engine.processAccelerometer(ax: 0, ay: 0, az: 9.81, nowMs: t)
        }
        XCTAssertEqual(engine.state, .HOLDING)

        // Smoothly lower arm (gravity along X => |pitch| > 48 deg) for ~1.5 s so low-pass filter crosses threshold and stays lowered >= 700 ms
        var emittedShot = false
        for _ in 0..<90 {
            t += 20
            engine.processGyroscope(x: 0.1, y: 0, z: 0)
            let ev = engine.processAccelerometer(ax: 9.81, ay: 0, az: 0.2, nowMs: t)
            if ev.shotDetected != nil {
                emittedShot = true
            }
        }
        XCTAssertFalse(emittedShot)
        XCTAssertEqual(engine.state, .IDLE)
    }

    func testDetectorStringHandBoost() {
        let bow = ShotDetectorEngine()
        bow.configure(sensitivity: .MEDIUM, watchHand: .BOW_HAND)
        let str = ShotDetectorEngine()
        str.configure(sensitivity: .MEDIUM, watchHand: .STRING_HAND)

        var t: Int64 = 1000
        _ = bow.processAccelerometer(ax: 0, ay: 0, az: 9.81, nowMs: t)
        _ = str.processAccelerometer(ax: 0, ay: 0, az: 9.81, nowMs: t)

        for _ in 0..<50 { // 1000 ms raised steady hold
            t += 20
            bow.processGyroscope(x: 0, y: 0, z: 0)
            str.processGyroscope(x: 0, y: 0, z: 0)
            _ = bow.processAccelerometer(ax: 0, ay: 0, az: 9.81, nowMs: t)
            _ = str.processAccelerometer(ax: 0, ay: 0, az: 9.81, nowMs: t)
        }
        XCTAssertEqual(bow.state, .HOLDING)
        XCTAssertEqual(str.state, .HOLDING)

        // Gravity low-pass filter has alpha=0.85, so raw step 6.0 m/s^2 gives linAccel=5.10 m/s^2,
        // which triggers BOW_HAND (4.6) but NOT STRING_HAND (4.6 * 1.25 = 5.75).
        t += 20
        let bowEv = bow.processAccelerometer(ax: 6.0, ay: 0, az: 9.81, nowMs: t)
        let strEv = str.processAccelerometer(ax: 6.0, ay: 0, az: 9.81, nowMs: t)
        XCTAssertNotNil(bowEv.shotDetected)
        XCTAssertNil(strEv.shotDetected)
    }

    func testDetectorSafetyTimeout() {
        let engine = ShotDetectorEngine()
        var t: Int64 = 1000
        _ = engine.processAccelerometer(ax: 0, ay: 0, az: 9.81, nowMs: t)
        for _ in 0..<30 {
            t += 20
            engine.processGyroscope(x: 0, y: 0, z: 0)
            _ = engine.processAccelerometer(ax: 0, ay: 0, az: 9.81, nowMs: t)
        }
        XCTAssertEqual(engine.state, .HOLDING)

        t += 21_000
        let ev = engine.processAccelerometer(ax: 0, ay: 0, az: 9.81, nowMs: t)
        XCTAssertEqual(ev.stateChange?.state, .IDLE)
        XCTAssertNil(ev.shotDetected)
        XCTAssertEqual(engine.state, .IDLE)
    }

    // MARK: - OADF Export & ZIP

    func testOadfExportAndZipIntegrity() throws {
        let session = makeSampleSession()
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("oadf_test_\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let bundle = OadfExportService.writeOadfToStorage(
            baseDirectory: tempDir,
            session: session,
            archerName: "Robin Hood",
            nowMs: session.startedAt + 150_000
        )

        XCTAssertTrue(bundle.zipReady)
        XCTAssertEqual(bundle.archerSlug, "robin-hood")
        XCTAssertTrue(bundle.oadfYaml.contains("oadf: 1"))
        XCTAssertTrue(bundle.oadfYaml.contains("generator: \"Archery Timer (Apple Watch)\""))
        XCTAssertTrue(bundle.sessionYaml.contains("device: \"Apple Watch\""))
        XCTAssertTrue(bundle.sessionYaml.contains("total_score: 47"))
        XCTAssertTrue(bundle.scorecardYaml.contains("arrows: [X, 10, 9]"))
        XCTAssertTrue(bundle.scorecardYaml.contains("arrows: [8, M, X]"))
        XCTAssertTrue(bundle.shotsCsv.hasPrefix("time,end,arrow,score,score_value,is_x,draw_time_ms,hr_draw_bpm,hr_release_bpm,peak_accel_ms2,peak_gyro_rads,auto_detected\n"))
        XCTAssertTrue(bundle.heartCsv.hasPrefix("time,bpm\n"))

        XCTAssertTrue(FileManager.default.fileExists(atPath: bundle.zipPath))

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/unzip")
        proc.arguments = ["-t", bundle.zipPath]
        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = pipe
        try proc.run()
        proc.waitUntilExit()
        let output = String(decoding: pipe.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        XCTAssertEqual(proc.terminationStatus, 0, "unzip -t failed: \(output)")
    }

    // MARK: - OadfQrEncoder Round-Trip

    func testOadfQrCompressedAndPlainRoundTrip() throws {
        let session = makeSampleSession()
        let bundle = OadfExportService.buildBundleContents(
            session: session,
            archerName: "archer",
            nowMs: session.startedAt + 150_000
        )

        // 1. Compressed ZLIB Pack round-trip
        let frames = OadfQrEncoder.encodeBundle(bundle, mode: .compressedBundle)
        XCTAssertFalse(frames.isEmpty)
        XCTAssertTrue(frames[0].compressed)
        XCTAssertLessThan(frames[0].encodedBytes, frames[0].rawBytes)

        var joinedBase45 = ""
        var expectedCrc = ""
        for (i, frame) in frames.enumerated() {
            let parts = frame.payload.split(separator: ":", maxSplits: 3, omittingEmptySubsequences: false)
            XCTAssertEqual(parts.count, 4)
            XCTAssertEqual(parts[0], "OADF1Z")
            XCTAssertEqual(parts[1], "\(i + 1)/\(frames.count)")
            expectedCrc = String(parts[2])
            joinedBase45.append(String(parts[3]))
        }

        let compressedBytes = try OadfQrEncoder.decodeBase45(joinedBase45)
        XCTAssertEqual(OadfQrEncoder.crc32Hex(compressedBytes), expectedCrc)
        let inflated = try OadfQrEncoder.zlibDecompress(compressedBytes)
        let envelope = try JSONSerialization.jsonObject(with: inflated) as? [String: Any]
        XCTAssertEqual(envelope?["stamp"] as? String, bundle.stamp)
        let files = envelope?["files"] as? [[String: String]]
        XCTAssertEqual(files?.count, 5)
        let map = Dictionary(uniqueKeysWithValues: (files ?? []).compactMap { entry -> (String, String)? in
            guard let p = entry["p"], let c = entry["c"] else { return nil }
            return (p, c)
        })
        XCTAssertEqual(map["oadf.yaml"], bundle.oadfYaml)
        XCTAssertEqual(map["archers/archer/\(bundle.dateStr).session.yaml"], bundle.sessionYaml)
        XCTAssertEqual(map["archers/archer/scorecards/\(bundle.stamp).scorecard.yaml"], bundle.scorecardYaml)
        XCTAssertEqual(map["archers/archer/series/heart-\(bundle.stamp).csv"], bundle.heartCsv)
        XCTAssertEqual(map["archers/archer/series/shots-\(bundle.stamp).csv"], bundle.shotsCsv)

        // 2. Plain modes chunking & reassembly
        for mode in [QrExportMode.scorecardYaml, .shotsCsv, .heartCsv] {
            let plainFrames = OadfQrEncoder.encodeBundle(bundle, mode: mode)
            XCTAssertFalse(plainFrames.isEmpty)
            var bodies: [String] = []
            for (idx, frame) in plainFrames.enumerated() {
                let split = frame.payload.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false)
                XCTAssertTrue(split[0].hasPrefix("# OADF:\(idx + 1)/\(plainFrames.count)|id:\(bundle.stamp)|file:"))
                bodies.append(split.count > 1 ? String(split[1]) : "")
            }
            let expected: String
            switch mode {
            case .shotsCsv: expected = bundle.shotsCsv.trimmingCharacters(in: .whitespacesAndNewlines)
            case .heartCsv: expected = bundle.heartCsv.trimmingCharacters(in: .whitespacesAndNewlines)
            default:        expected = bundle.scorecardYaml.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            XCTAssertEqual(bodies.joined(separator: "\n"), expected)
        }
    }

    // MARK: - Pure-Swift QR Generator verified via Apple CoreImage

    #if canImport(CoreImage) && canImport(CoreGraphics)
    private func decodeQrWithCoreImage(_ matrix: QrCodeMatrix) -> String? {
        let quiet = 4
        let scale = 6
        let side = (matrix.size + quiet * 2) * scale
        var pixels = [UInt8](repeating: 255, count: side * side)

        for my in 0..<matrix.size {
            for mx in 0..<matrix.size where matrix.isDark(x: mx, y: my) {
                let px0 = (mx + quiet) * scale
                let py0 = (my + quiet) * scale
                for dy in 0..<scale {
                    let row = (py0 + dy) * side
                    for dx in 0..<scale {
                        pixels[row + px0 + dx] = 0
                    }
                }
            }
        }

        let colorSpace = CGColorSpaceCreateDeviceGray()
        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let cgImage = CGImage(
                  width: side,
                  height: side,
                  bitsPerComponent: 8,
                  bitsPerPixel: 8,
                  bytesPerRow: side,
                  space: colorSpace,
                  bitmapInfo: CGBitmapInfo(rawValue: 0),
                  provider: provider,
                  decode: nil,
                  shouldInterpolate: false,
                  intent: .defaultIntent
              ) else {
            return nil
        }

        let ciImage = CIImage(cgImage: cgImage)
        let detector = CIDetector(
            ofType: CIDetectorTypeQRCode,
            context: nil,
            options: [CIDetectorAccuracy: CIDetectorAccuracyHigh]
        )
        let features = detector?.features(in: ciImage) as? [CIQRCodeFeature] ?? []
        return features.first?.messageString
    }

    func testQrGeneratorDecodesWithCoreImage() throws {
        let session = makeSampleSession()
        let bundle = OadfExportService.buildBundleContents(
            session: session,
            archerName: "archer",
            nowMs: session.startedAt + 150_000
        )

        // Short Alphanumeric (V1-V2)
        let shortAlpha = "OADF1Z:1/1:DEADBEEF:0123456789 $%*+-./:"
        let shortMatrix = try QrCodeGenerator.encode(shortAlpha, ecc: .low)
        XCTAssertEqual(decodeQrWithCoreImage(shortMatrix), shortAlpha)

        // Real compressed Base45 OADF1Z frames (Version >= 7, tests Golay version info + Alphanumeric)
        let zFrames = OadfQrEncoder.encodeBundle(bundle, mode: .compressedBundle)
        for frame in zFrames {
            let matrix = try QrCodeGenerator.encode(frame.payload, ecc: .low)
            let decoded = decodeQrWithCoreImage(matrix)
            XCTAssertEqual(decoded, frame.payload, "Failed CoreImage decode on OADF1Z frame \(frame.index)/\(frame.total) (V\(matrix.version))")
        }

        // Real plain UTF-8 multi-line OADF YAML & Shots CSV frames (Byte mode)
        for mode in [QrExportMode.scorecardYaml, .shotsCsv, .heartCsv] {
            let plainFrames = OadfQrEncoder.encodeBundle(bundle, mode: mode)
            for frame in plainFrames {
                let matrix = try QrCodeGenerator.encode(frame.payload, ecc: .low)
                let decoded = decodeQrWithCoreImage(matrix)
                XCTAssertEqual(decoded, frame.payload, "Failed CoreImage decode on \(mode) frame \(frame.index)/\(frame.total) (V\(matrix.version))")
            }
        }
    }
    #endif
}
