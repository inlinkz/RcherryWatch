import Foundation
import zlib

public enum QrExportMode: String, Codable, Sendable, CaseIterable {
    case compressedBundle = "COMPRESSED_BUNDLE"
    case scorecardYaml = "SCORECARD_YAML"
    case shotsCsv = "SHOTS_CSV"
    case heartCsv = "HEART_CSV"

    public var modeLabel: String {
        switch self {
        case .compressedBundle: return "ZLIB Pack"
        case .scorecardYaml:    return "OADF YAML"
        case .shotsCsv:         return "Shots CSV"
        case .heartCsv:         return "Heart CSV"
        }
    }

    public var nextMode: QrExportMode {
        switch self {
        case .compressedBundle: return .scorecardYaml
        case .scorecardYaml:    return .shotsCsv
        case .shotsCsv:         return .heartCsv
        case .heartCsv:         return .compressedBundle
        }
    }
}

public struct QrChunkFrame: Sendable, Equatable, Identifiable {
    public var id: String { "\(fileName)_\(index)_\(total)" }
    public let index: Int
    public let total: Int
    public let fileName: String
    public let payload: String
    public let compressed: Bool
    public let rawBytes: Int
    public let encodedBytes: Int

    public init(
        index: Int,
        total: Int,
        fileName: String,
        payload: String,
        compressed: Bool,
        rawBytes: Int,
        encodedBytes: Int
    ) {
        self.index = index
        self.total = total
        self.fileName = fileName
        self.payload = payload
        self.compressed = compressed
        self.rawBytes = rawBytes
        self.encodedBytes = encodedBytes
    }
}

private struct TransportFileEntry: Codable {
    let p: String
    let c: String
}

private struct TransportEnvelope: Codable {
    let v: Int
    let stamp: String
    let archer: String
    let files: [TransportFileEntry]
}

public enum OadfQrError: Error, Equatable {
    case invalidBase45Character
    case invalidBase45Length
    case base45Overflow
    case zlibFailed(Int32)
}

/**
 * Multi-part OADF v1 QR encoder matching Huawei Watch 5 `OadfQrEncoder.ets`
 * and `tools/oadf_qr_receiver.html`:
 *   - Compressed bundle: `OADF1Z:<part>/<total>:<crc32>:<base45>` (RFC 1950 zlib + RFC 9285 Base45)
 *   - Fallback raw bundle: `OADF1R:<part>/<total>:<crc32>:<base45>`
 *   - Plain text modes: `# OADF:<part>/<total>|id:<stamp>|file:<name>\n<body>`
 */
public enum OadfQrEncoder {
    public static let maxPlainChars: Int = 290
    public static let maxBase45Chars: Int = 380

    private static let base45Alphabet: [Character] = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%*+-./:")
    private static let base45Bytes: [UInt8] = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%*+-./:".utf8)

    private static let crcTable: [UInt32] = {
        var table = [UInt32](repeating: 0, count: 256)
        for n in 0..<256 {
            var c = UInt32(n)
            for _ in 0..<8 {
                c = (c & 1) != 0 ? (0xEDB8_8320 ^ (c >> 1)) : (c >> 1)
            }
            table[n] = c
        }
        return table
    }()

    public static func crc32(_ data: Data) -> UInt32 {
        var c: UInt32 = 0xFFFF_FFFF
        for byte in data {
            let idx = Int((c ^ UInt32(byte)) & 0xFF)
            c = crcTable[idx] ^ (c >> 8)
        }
        return c ^ 0xFFFF_FFFF
    }

    public static func crc32Hex(_ data: Data) -> String {
        String(format: "%08X", crc32(data))
    }

    public static func encodeBase45(_ data: Data) -> String {
        let bytes = [UInt8](data)
        var out = String()
        out.reserveCapacity((bytes.count * 3 + 1) / 2)

        var i = 0
        while i < bytes.count {
            if i + 1 < bytes.count {
                let val = (Int(bytes[i]) << 8) + Int(bytes[i + 1])
                let e = val / 2025
                let rem = val % 2025
                let d = rem / 45
                let c = rem % 45
                out.append(base45Alphabet[c])
                out.append(base45Alphabet[d])
                out.append(base45Alphabet[e])
                i += 2
            } else {
                let val = Int(bytes[i])
                let d = val / 45
                let c = val % 45
                out.append(base45Alphabet[c])
                out.append(base45Alphabet[d])
                i += 1
            }
        }
        return out
    }

    public static func decodeBase45(_ string: String) throws -> Data {
        var lookup = [Int](repeating: -1, count: 128)
        for (idx, b) in base45Bytes.enumerated() {
            lookup[Int(b)] = idx
        }
        let chars = Array(string.utf8)
        var out: [UInt8] = []
        out.reserveCapacity((chars.count * 2) / 3 + 1)

        var i = 0
        while i < chars.count {
            let rem = chars.count - i
            if rem >= 3 {
                let b0 = Int(chars[i])
                let b1 = Int(chars[i + 1])
                let b2 = Int(chars[i + 2])
                guard b0 < 128, b1 < 128, b2 < 128 else { throw OadfQrError.invalidBase45Character }
                let c = lookup[b0], d = lookup[b1], e = lookup[b2]
                guard c >= 0, d >= 0, e >= 0 else { throw OadfQrError.invalidBase45Character }
                let v = c + d * 45 + e * 2025
                guard v <= 65535 else { throw OadfQrError.base45Overflow }
                out.append(UInt8((v >> 8) & 0xFF))
                out.append(UInt8(v & 0xFF))
                i += 3
            } else if rem == 2 {
                let b0 = Int(chars[i])
                let b1 = Int(chars[i + 1])
                guard b0 < 128, b1 < 128 else { throw OadfQrError.invalidBase45Character }
                let c = lookup[b0], d = lookup[b1]
                guard c >= 0, d >= 0 else { throw OadfQrError.invalidBase45Character }
                let v = c + d * 45
                guard v <= 255 else { throw OadfQrError.base45Overflow }
                out.append(UInt8(v & 0xFF))
                i += 2
            } else {
                throw OadfQrError.invalidBase45Length
            }
        }
        return Data(out)
    }

    /// Standard RFC 1950 zlib deflate (BEST_COMPRESSION) compatible with browser `DecompressionStream('deflate')`.
    public static func zlibCompress(_ data: Data) throws -> Data {
        let srcBytes = [UInt8](data)
        let bound = Int(compressBound(uLong(srcBytes.count)))
        var destBytes = [UInt8](repeating: 0, count: max(64, bound + 16))
        var destLen = uLongf(destBytes.count)

        let status: Int32 = destBytes.withUnsafeMutableBufferPointer { destPtr in
            if srcBytes.isEmpty {
                var emptyByte: UInt8 = 0
                return withUnsafePointer(to: &emptyByte) { srcPtr in
                    compress2(destPtr.baseAddress, &destLen, srcPtr, 0, Z_BEST_COMPRESSION)
                }
            }
            return srcBytes.withUnsafeBufferPointer { srcPtr in
                compress2(destPtr.baseAddress, &destLen, srcPtr.baseAddress, uLong(srcBytes.count), Z_BEST_COMPRESSION)
            }
        }

        guard status == Z_OK else {
            throw OadfQrError.zlibFailed(status)
        }
        return Data(destBytes.prefix(Int(destLen)))
    }

    /// Standard RFC 1950 zlib inflate (used for verification and tests).
    public static func zlibDecompress(_ data: Data, initialBufferSize: Int = 65_536) throws -> Data {
        let srcBytes = [UInt8](data)
        var bufferSize = max(1024, initialBufferSize)

        for _ in 0..<8 {
            var destBytes = [UInt8](repeating: 0, count: bufferSize)
            var destLen = uLongf(bufferSize)
            let status: Int32 = destBytes.withUnsafeMutableBufferPointer { destPtr in
                srcBytes.withUnsafeBufferPointer { srcPtr in
                    uncompress(destPtr.baseAddress, &destLen, srcPtr.baseAddress, uLong(srcBytes.count))
                }
            }
            if status == Z_OK {
                return Data(destBytes.prefix(Int(destLen)))
            } else if status == Z_BUF_ERROR {
                bufferSize *= 4
            } else {
                throw OadfQrError.zlibFailed(status)
            }
        }
        throw OadfQrError.zlibFailed(Z_BUF_ERROR)
    }

    public static func encodeBundle(_ bundle: OadfExportBundle, mode: QrExportMode) -> [QrChunkFrame] {
        if mode == .compressedBundle {
            return encodeCompressedBundle(bundle)
        }

        let rawText: String
        let fileName: String
        switch mode {
        case .heartCsv:
            rawText = bundle.heartCsv
            fileName = "heart-\(bundle.stamp).csv"
        case .shotsCsv:
            rawText = bundle.shotsCsv
            fileName = "shots-\(bundle.stamp).csv"
        default:
            rawText = bundle.scorecardYaml
            fileName = "\(bundle.stamp).scorecard.yaml"
        }

        return chunkPlainText(text: rawText, stamp: bundle.stamp, fileName: fileName)
    }

    private static func encodeCompressedBundle(_ bundle: OadfExportBundle) -> [QrChunkFrame] {
        let files: [TransportFileEntry] = [
            TransportFileEntry(p: "oadf.yaml", c: bundle.oadfYaml),
            TransportFileEntry(p: "archers/\(bundle.archerSlug)/\(bundle.dateStr).session.yaml", c: bundle.sessionYaml),
            TransportFileEntry(p: "archers/\(bundle.archerSlug)/scorecards/\(bundle.stamp).scorecard.yaml", c: bundle.scorecardYaml),
            TransportFileEntry(p: "archers/\(bundle.archerSlug)/series/heart-\(bundle.stamp).csv", c: bundle.heartCsv),
            TransportFileEntry(p: "archers/\(bundle.archerSlug)/series/shots-\(bundle.stamp).csv", c: bundle.shotsCsv)
        ]

        let envelope = TransportEnvelope(
            v: 1,
            stamp: bundle.stamp,
            archer: bundle.archerSlug,
            files: files
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.withoutEscapingSlashes]
        let rawBytes = (try? encoder.encode(envelope)) ?? Data("{}".utf8)

        let payloadBytes: Data
        let isCompressed: Bool
        if let compressed = try? zlibCompress(rawBytes), !compressed.isEmpty {
            payloadBytes = compressed
            isCompressed = true
        } else {
            payloadBytes = rawBytes
            isCompressed = false
        }

        let crcHex = crc32Hex(payloadBytes)
        let b45 = encodeBase45(payloadBytes)
        let b45Chars = Array(b45)
        let prefix = isCompressed ? "OADF1Z" : "OADF1R"
        let chunkSize = maxBase45Chars
        let total = max(1, (b45Chars.count + chunkSize - 1) / chunkSize)

        var frames: [QrChunkFrame] = []
        frames.reserveCapacity(total)

        for i in 0..<total {
            let partNum = i + 1
            let start = i * chunkSize
            let end = min(b45Chars.count, start + chunkSize)
            let slice = start < end ? String(b45Chars[start..<end]) : ""
            frames.append(QrChunkFrame(
                index: partNum,
                total: total,
                fileName: "archery-\(bundle.stamp).oadf.zip",
                payload: "\(prefix):\(partNum)/\(total):\(crcHex):\(slice)",
                compressed: isCompressed,
                rawBytes: rawBytes.count,
                encodedBytes: payloadBytes.count
            ))
        }

        return frames
    }

    public static func chunkPlainText(text: String, stamp: String, fileName: String) -> [QrChunkFrame] {
        let normalized = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let lines = normalized.isEmpty ? [""] : normalized.components(separatedBy: "\n")

        var bodyChunks: [String] = []
        var current = ""

        for var line in lines {
            while line.count > maxPlainChars {
                if !current.isEmpty {
                    bodyChunks.append(current)
                    current = ""
                }
                let cutIdx = line.index(line.startIndex, offsetBy: maxPlainChars)
                bodyChunks.append(String(line[..<cutIdx]))
                line = String(line[cutIdx...])
            }

            let candidate = current.isEmpty ? line : "\(current)\n\(line)"
            if candidate.count > maxPlainChars && !current.isEmpty {
                bodyChunks.append(current)
                current = line
            } else {
                current = candidate
            }
        }

        if !current.isEmpty || bodyChunks.isEmpty {
            bodyChunks.append(current)
        }

        let total = bodyChunks.count
        var frames: [QrChunkFrame] = []
        frames.reserveCapacity(total)

        for (idx, body) in bodyChunks.enumerated() {
            let partNum = idx + 1
            let header = "# OADF:\(partNum)/\(total)|id:\(stamp)|file:\(fileName)"
            frames.append(QrChunkFrame(
                index: partNum,
                total: total,
                fileName: fileName,
                payload: "\(header)\n\(body)",
                compressed: false,
                rawBytes: normalized.utf8.count,
                encodedBytes: normalized.utf8.count
            ))
        }

        return frames
    }
}
