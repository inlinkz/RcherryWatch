import Foundation

public enum QrErrorCorrectionLevel: Sendable, Equatable {
    case low
    case medium

    /// 2-bit format indicator per ISO/IEC 18004 Table 12.
    var formatBits: Int {
        switch self {
        case .low:    return 0b01
        case .medium: return 0b00
        }
    }
}

public struct QrCodeMatrix: Sendable, Equatable {
    public let version: Int
    public let size: Int
    public let modules: [Bool]

    public init(version: Int, size: Int, modules: [Bool]) {
        self.version = version
        self.size = size
        self.modules = modules
    }

    public func isDark(x: Int, y: Int) -> Bool {
        guard x >= 0, y >= 0, x < size, y < size else { return false }
        return modules[y * size + x]
    }
}

public enum QrCodeError: Error, Equatable {
    case payloadTooLarge
}

/**
 * Pure-Swift ISO/IEC 18004 QR Code generator (Versions 1–20, ECC L & M).
 * Supports automatic Alphanumeric mode (`0010`) for compact RFC 9285 Base45 payloads
 * (`OADF1Z:...`) and Byte mode (`0100`, UTF-8) for plain YAML/CSV payloads.
 * Requires zero CoreImage dependency so it runs natively on watchOS.
 */
public enum QrCodeGenerator {
    private static let alphanumericChars: [UInt8: Int] = {
        let chars = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%*+-./:".utf8)
        var map: [UInt8: Int] = [:]
        for (idx, byte) in chars.enumerated() {
            map[byte] = idx
        }
        return map
    }()

    private struct BlockSpec {
        let ecPerBlock: Int
        let g1Blocks: Int
        let g1Data: Int
        let g2Blocks: Int
        let g2Data: Int

        var totalDataCodewords: Int {
            g1Blocks * g1Data + g2Blocks * g2Data
        }

        var totalBlocks: Int {
            g1Blocks + g2Blocks
        }
    }

    // ISO/IEC 18004 Table 9 — ECC Level L (Versions 1–20, index 0 = Version 1)
    private static let eccLowTable: [BlockSpec] = [
        BlockSpec(ecPerBlock: 7,  g1Blocks: 1, g1Data: 19,  g2Blocks: 0, g2Data: 0),   // V1
        BlockSpec(ecPerBlock: 10, g1Blocks: 1, g1Data: 34,  g2Blocks: 0, g2Data: 0),   // V2
        BlockSpec(ecPerBlock: 15, g1Blocks: 1, g1Data: 55,  g2Blocks: 0, g2Data: 0),   // V3
        BlockSpec(ecPerBlock: 20, g1Blocks: 1, g1Data: 80,  g2Blocks: 0, g2Data: 0),   // V4
        BlockSpec(ecPerBlock: 26, g1Blocks: 1, g1Data: 108, g2Blocks: 0, g2Data: 0),   // V5
        BlockSpec(ecPerBlock: 18, g1Blocks: 2, g1Data: 68,  g2Blocks: 0, g2Data: 0),   // V6
        BlockSpec(ecPerBlock: 20, g1Blocks: 2, g1Data: 78,  g2Blocks: 0, g2Data: 0),   // V7
        BlockSpec(ecPerBlock: 24, g1Blocks: 2, g1Data: 97,  g2Blocks: 0, g2Data: 0),   // V8
        BlockSpec(ecPerBlock: 30, g1Blocks: 2, g1Data: 116, g2Blocks: 0, g2Data: 0),   // V9
        BlockSpec(ecPerBlock: 18, g1Blocks: 2, g1Data: 68,  g2Blocks: 2, g2Data: 69),  // V10
        BlockSpec(ecPerBlock: 20, g1Blocks: 4, g1Data: 81,  g2Blocks: 0, g2Data: 0),   // V11
        BlockSpec(ecPerBlock: 24, g1Blocks: 2, g1Data: 92,  g2Blocks: 2, g2Data: 93),  // V12
        BlockSpec(ecPerBlock: 26, g1Blocks: 4, g1Data: 107, g2Blocks: 0, g2Data: 0),   // V13
        BlockSpec(ecPerBlock: 30, g1Blocks: 3, g1Data: 115, g2Blocks: 1, g2Data: 116), // V14
        BlockSpec(ecPerBlock: 22, g1Blocks: 5, g1Data: 87,  g2Blocks: 1, g2Data: 88),  // V15
        BlockSpec(ecPerBlock: 24, g1Blocks: 5, g1Data: 98,  g2Blocks: 1, g2Data: 99),  // V16
        BlockSpec(ecPerBlock: 28, g1Blocks: 1, g1Data: 107, g2Blocks: 5, g2Data: 108), // V17
        BlockSpec(ecPerBlock: 30, g1Blocks: 5, g1Data: 120, g2Blocks: 1, g2Data: 121), // V18
        BlockSpec(ecPerBlock: 28, g1Blocks: 3, g1Data: 113, g2Blocks: 4, g2Data: 114), // V19
        BlockSpec(ecPerBlock: 28, g1Blocks: 3, g1Data: 107, g2Blocks: 5, g2Data: 108)  // V20
    ]

    // ISO/IEC 18004 Table 9 — ECC Level M (Versions 1–20, index 0 = Version 1)
    private static let eccMediumTable: [BlockSpec] = [
        BlockSpec(ecPerBlock: 10, g1Blocks: 1, g1Data: 16,  g2Blocks: 0, g2Data: 0),   // V1
        BlockSpec(ecPerBlock: 16, g1Blocks: 1, g1Data: 28,  g2Blocks: 0, g2Data: 0),   // V2
        BlockSpec(ecPerBlock: 26, g1Blocks: 1, g1Data: 44,  g2Blocks: 0, g2Data: 0),   // V3
        BlockSpec(ecPerBlock: 18, g1Blocks: 2, g1Data: 32,  g2Blocks: 0, g2Data: 0),   // V4
        BlockSpec(ecPerBlock: 24, g1Blocks: 2, g1Data: 43,  g2Blocks: 0, g2Data: 0),   // V5
        BlockSpec(ecPerBlock: 16, g1Blocks: 4, g1Data: 27,  g2Blocks: 0, g2Data: 0),   // V6
        BlockSpec(ecPerBlock: 18, g1Blocks: 4, g1Data: 31,  g2Blocks: 0, g2Data: 0),   // V7
        BlockSpec(ecPerBlock: 22, g1Blocks: 2, g1Data: 38,  g2Blocks: 2, g2Data: 39),  // V8
        BlockSpec(ecPerBlock: 22, g1Blocks: 3, g1Data: 36,  g2Blocks: 2, g2Data: 37),  // V9
        BlockSpec(ecPerBlock: 26, g1Blocks: 4, g1Data: 43,  g2Blocks: 1, g2Data: 44),  // V10
        BlockSpec(ecPerBlock: 30, g1Blocks: 1, g1Data: 50,  g2Blocks: 4, g2Data: 51),  // V11
        BlockSpec(ecPerBlock: 22, g1Blocks: 6, g1Data: 36,  g2Blocks: 2, g2Data: 37),  // V12
        BlockSpec(ecPerBlock: 22, g1Blocks: 8, g1Data: 37,  g2Blocks: 1, g2Data: 38),  // V13
        BlockSpec(ecPerBlock: 24, g1Blocks: 4, g1Data: 40,  g2Blocks: 5, g2Data: 41),  // V14
        BlockSpec(ecPerBlock: 24, g1Blocks: 5, g1Data: 41,  g2Blocks: 5, g2Data: 42),  // V15
        BlockSpec(ecPerBlock: 28, g1Blocks: 7, g1Data: 45,  g2Blocks: 3, g2Data: 46),  // V16
        BlockSpec(ecPerBlock: 28, g1Blocks: 10, g1Data: 46, g2Blocks: 1, g2Data: 47),  // V17
        BlockSpec(ecPerBlock: 26, g1Blocks: 9, g1Data: 43,  g2Blocks: 4, g2Data: 44),  // V18
        BlockSpec(ecPerBlock: 26, g1Blocks: 3, g1Data: 44,  g2Blocks: 11, g2Data: 45), // V19
        BlockSpec(ecPerBlock: 26, g1Blocks: 3, g1Data: 41,  g2Blocks: 13, g2Data: 42)  // V20
    ]

    // ISO/IEC 18004 Annex E — Alignment pattern center coordinates (Versions 1–20)
    private static let alignmentCoords: [[Int]] = [
        [],                  // V1
        [6, 18],             // V2
        [6, 22],             // V3
        [6, 26],             // V4
        [6, 30],             // V5
        [6, 34],             // V6
        [6, 22, 38],         // V7
        [6, 24, 42],         // V8
        [6, 26, 46],         // V9
        [6, 28, 50],         // V10
        [6, 30, 54],         // V11
        [6, 32, 58],         // V12
        [6, 34, 62],         // V13
        [6, 26, 46, 66],     // V14
        [6, 26, 48, 70],     // V15
        [6, 26, 50, 74],     // V16
        [6, 30, 54, 78],     // V17
        [6, 30, 56, 82],     // V18
        [6, 30, 58, 86],     // V19
        [6, 34, 62, 90]      // V20
    ]

    private static let remainderBits: [Int] = [
        0, // V1
        7, 7, 7, 7, 7, // V2-V6
        0, 0, 0, 0, 0, 0, 0, // V7-V13
        3, 3, 3, 3, 3, 3, 3  // V14-V20
    ]

    // Precomputed GF(256) log/exp tables with primitive polynomial 0x11D
    private static let gfTables: (exp: [UInt8], log: [Int]) = {
        var exp = [UInt8](repeating: 0, count: 512)
        var log = [Int](repeating: 0, count: 256)
        var x = 1
        for i in 0..<255 {
            exp[i] = UInt8(x)
            log[x] = i
            x <<= 1
            if x >= 256 {
                x ^= 0x11D
            }
        }
        for i in 255..<512 {
            exp[i] = exp[i - 255]
        }
        return (exp, log)
    }()

    public static func encode(
        _ text: String,
        ecc: QrErrorCorrectionLevel = .low
    ) throws -> QrCodeMatrix {
        let utf8 = Array(text.utf8)
        let isAlphanumeric = !utf8.isEmpty && utf8.allSatisfy { alphanumericChars[$0] != nil }

        // Select smallest fitting version (1–20)
        var selectedVersion = 0
        for version in 1...20 {
            let spec = blockSpec(version: version, ecc: ecc)
            let dataCapBits = spec.totalDataCodewords * 8
            let neededBits = estimatedBitLength(count: utf8.count, isAlphanumeric: isAlphanumeric, version: version)
            if neededBits <= dataCapBits {
                selectedVersion = version
                break
            }
        }
        guard selectedVersion > 0 else {
            throw QrCodeError.payloadTooLarge
        }

        let spec = blockSpec(version: selectedVersion, ecc: ecc)
        let dataCodewords = buildDataCodewords(
            bytes: utf8,
            isAlphanumeric: isAlphanumeric,
            version: selectedVersion,
            targetDataCodewords: spec.totalDataCodewords
        )
        let finalCodewords = interleaveWithECC(dataCodewords: dataCodewords, spec: spec)

        let size = 17 + 4 * selectedVersion
        var baseModules = [Bool](repeating: false, count: size * size)
        var isFunction = [Bool](repeating: false, count: size * size)

        // 1. Function patterns
        drawFinderPattern(x: 0, y: 0, size: size, modules: &baseModules, isFunction: &isFunction)
        drawFinderPattern(x: size - 7, y: 0, size: size, modules: &baseModules, isFunction: &isFunction)
        drawFinderPattern(x: 0, y: size - 7, size: size, modules: &baseModules, isFunction: &isFunction)
        drawTimingPatterns(size: size, modules: &baseModules, isFunction: &isFunction)
        drawAlignmentPatterns(version: selectedVersion, size: size, modules: &baseModules, isFunction: &isFunction)

        // Reserve format information areas + always-dark module
        reserveFormatInfo(size: size, isFunction: &isFunction)
        setModule(x: 8, y: 4 * selectedVersion + 9, dark: true, size: size, modules: &baseModules, isFunction: &isFunction)

        // Draw version information for Version >= 7
        if selectedVersion >= 7 {
            drawVersionInfo(version: selectedVersion, size: size, modules: &baseModules, isFunction: &isFunction)
        }

        // 2. Place data + ECC + remainder bits in zigzag order
        var allBits: [Bool] = []
        allBits.reserveCapacity(finalCodewords.count * 8 + remainderBits[selectedVersion - 1])
        for cw in finalCodewords {
            for bit in (0..<8).reversed() {
                allBits.append(((cw >> bit) & 1) == 1)
            }
        }
        allBits.append(contentsOf: repeatElement(false, count: remainderBits[selectedVersion - 1]))
        placeDataBits(bits: allBits, size: size, modules: &baseModules, isFunction: isFunction)

        // 3. Evaluate all 8 masks and select lowest penalty
        var bestMask = 0
        var bestPenalty = Int.max
        var bestModules = baseModules

        for mask in 0..<8 {
            var candidate = baseModules
            applyMask(mask: mask, size: size, modules: &candidate, isFunction: isFunction)
            drawFormatInfo(ecc: ecc, mask: mask, size: size, modules: &candidate)
            let penalty = calculatePenalty(modules: candidate, size: size)
            if penalty < bestPenalty {
                bestPenalty = penalty
                bestMask = mask
                bestModules = candidate
            }
        }
        _ = bestMask

        return QrCodeMatrix(version: selectedVersion, size: size, modules: bestModules)
    }

    private static func blockSpec(version: Int, ecc: QrErrorCorrectionLevel) -> BlockSpec {
        switch ecc {
        case .low:    return eccLowTable[version - 1]
        case .medium: return eccMediumTable[version - 1]
        }
    }

    private static func charCountBits(isAlphanumeric: Bool, version: Int) -> Int {
        if isAlphanumeric {
            return version <= 9 ? 9 : 11
        } else {
            return version <= 9 ? 8 : 16
        }
    }

    private static func estimatedBitLength(count: Int, isAlphanumeric: Bool, version: Int) -> Int {
        let header = 4 + charCountBits(isAlphanumeric: isAlphanumeric, version: version)
        if isAlphanumeric {
            return header + (count / 2) * 11 + (count % 2) * 6
        } else {
            return header + count * 8
        }
    }

    private static func buildDataCodewords(
        bytes: [UInt8],
        isAlphanumeric: Bool,
        version: Int,
        targetDataCodewords: Int
    ) -> [UInt8] {
        var bits: [Bool] = []
        bits.reserveCapacity(targetDataCodewords * 8)

        func appendBits(_ value: Int, count: Int) {
            for i in (0..<count).reversed() {
                bits.append(((value >> i) & 1) == 1)
            }
        }

        if isAlphanumeric {
            appendBits(0b0010, count: 4)
            appendBits(bytes.count, count: charCountBits(isAlphanumeric: true, version: version))
            var i = 0
            while i < bytes.count {
                if i + 1 < bytes.count {
                    let v1 = alphanumericChars[bytes[i]]!
                    let v2 = alphanumericChars[bytes[i + 1]]!
                    appendBits(v1 * 45 + v2, count: 11)
                    i += 2
                } else {
                    appendBits(alphanumericChars[bytes[i]]!, count: 6)
                    i += 1
                }
            }
        } else {
            appendBits(0b0100, count: 4)
            appendBits(bytes.count, count: charCountBits(isAlphanumeric: false, version: version))
            for b in bytes {
                appendBits(Int(b), count: 8)
            }
        }

        // Terminator (up to 4 zero bits)
        let maxBits = targetDataCodewords * 8
        let terminatorLen = min(4, maxBits - bits.count)
        bits.append(contentsOf: repeatElement(false, count: max(0, terminatorLen)))

        // Byte alignment padding
        while bits.count % 8 != 0 {
            bits.append(false)
        }

        var codewords: [UInt8] = []
        codewords.reserveCapacity(targetDataCodewords)
        var idx = 0
        while idx < bits.count {
            var byte: UInt8 = 0
            for b in 0..<8 {
                if bits[idx + b] {
                    byte |= (1 << (7 - b))
                }
            }
            codewords.append(byte)
            idx += 8
        }

        // Alternating pad bytes 0xEC, 0x11
        let pads: [UInt8] = [0xEC, 0x11]
        var padIdx = 0
        while codewords.count < targetDataCodewords {
            codewords.append(pads[padIdx & 1])
            padIdx += 1
        }
        return codewords
    }

    private static func interleaveWithECC(dataCodewords: [UInt8], spec: BlockSpec) -> [UInt8] {
        var dataBlocks: [[UInt8]] = []
        var ecBlocks: [[UInt8]] = []
        let gen = rsGeneratorPoly(degree: spec.ecPerBlock)

        var offset = 0
        for _ in 0..<spec.g1Blocks {
            let block = Array(dataCodewords[offset..<(offset + spec.g1Data)])
            offset += spec.g1Data
            dataBlocks.append(block)
            ecBlocks.append(rsRemainder(data: block, generator: gen))
        }
        for _ in 0..<spec.g2Blocks {
            let block = Array(dataCodewords[offset..<(offset + spec.g2Data)])
            offset += spec.g2Data
            dataBlocks.append(block)
            ecBlocks.append(rsRemainder(data: block, generator: gen))
        }

        var interleaved: [UInt8] = []
        let maxDataLen = max(spec.g1Data, spec.g2Data)
        interleaved.reserveCapacity(dataCodewords.count + spec.totalBlocks * spec.ecPerBlock)

        for col in 0..<maxDataLen {
            for block in dataBlocks where col < block.count {
                interleaved.append(block[col])
            }
        }
        for col in 0..<spec.ecPerBlock {
            for block in ecBlocks {
                interleaved.append(block[col])
            }
        }
        return interleaved
    }

    private static func gfMul(_ a: UInt8, _ b: UInt8) -> UInt8 {
        if a == 0 || b == 0 { return 0 }
        return gfTables.exp[gfTables.log[Int(a)] + gfTables.log[Int(b)]]
    }

    private static func rsGeneratorPoly(degree: Int) -> [UInt8] {
        var poly: [UInt8] = [1]
        for i in 0..<degree {
            let root = gfTables.exp[i]
            var next = [UInt8](repeating: 0, count: poly.count + 1)
            for j in 0..<poly.count {
                next[j] ^= poly[j]
                next[j + 1] ^= gfMul(poly[j], root)
            }
            poly = next
        }
        return poly
    }

    private static func rsRemainder(data: [UInt8], generator: [UInt8]) -> [UInt8] {
        let ecLen = generator.count - 1
        var rem = [UInt8](repeating: 0, count: ecLen)
        for byte in data {
            let factor = byte ^ rem[0]
            if ecLen > 1 {
                for i in 0..<(ecLen - 1) {
                    rem[i] = rem[i + 1]
                }
            }
            rem[ecLen - 1] = 0
            if factor != 0 {
                for i in 0..<ecLen {
                    rem[i] ^= gfMul(generator[i + 1], factor)
                }
            }
        }
        return rem
    }

    private static func setModule(
        x: Int,
        y: Int,
        dark: Bool,
        size: Int,
        modules: inout [Bool],
        isFunction: inout [Bool]
    ) {
        guard x >= 0, y >= 0, x < size, y < size else { return }
        modules[y * size + x] = dark
        isFunction[y * size + x] = true
    }

    private static func drawFinderPattern(
        x originX: Int,
        y originY: Int,
        size: Int,
        modules: inout [Bool],
        isFunction: inout [Bool]
    ) {
        for dy in -1...7 {
            for dx in -1...7 {
                let x = originX + dx
                let y = originY + dy
                guard x >= 0, y >= 0, x < size, y < size else { continue }
                let inOuter = dx >= 0 && dx <= 6 && dy >= 0 && dy <= 6
                let dark: Bool
                if !inOuter {
                    dark = false // separator
                } else {
                    let dist = max(abs(dx - 3), abs(dy - 3))
                    dark = (dist == 3 || dist <= 1)
                }
                setModule(x: x, y: y, dark: dark, size: size, modules: &modules, isFunction: &isFunction)
            }
        }
    }

    private static func drawTimingPatterns(
        size: Int,
        modules: inout [Bool],
        isFunction: inout [Bool]
    ) {
        for i in 8..<(size - 8) {
            let dark = (i % 2 == 0)
            setModule(x: i, y: 6, dark: dark, size: size, modules: &modules, isFunction: &isFunction)
            setModule(x: 6, y: i, dark: dark, size: size, modules: &modules, isFunction: &isFunction)
        }
    }

    private static func drawAlignmentPatterns(
        version: Int,
        size: Int,
        modules: inout [Bool],
        isFunction: inout [Bool]
    ) {
        let coords = alignmentCoords[version - 1]
        let n = coords.count
        for r in 0..<n {
            for c in 0..<n {
                // Skip corners overlapping the three finder patterns
                if (r == 0 && c == 0) || (r == 0 && c == n - 1) || (r == n - 1 && c == 0) {
                    continue
                }
                let cx = coords[c]
                let cy = coords[r]
                for dy in -2...2 {
                    for dx in -2...2 {
                        let dist = max(abs(dx), abs(dy))
                        let dark = (dist == 2 || dist == 0)
                        setModule(x: cx + dx, y: cy + dy, dark: dark, size: size, modules: &modules, isFunction: &isFunction)
                    }
                }
            }
        }
    }

    private static func reserveFormatInfo(size: Int, isFunction: inout [Bool]) {
        for i in 0...8 {
            if i != 6 {
                isFunction[8 * size + i] = true
                isFunction[i * size + 8] = true
            }
        }
        for i in 0..<8 {
            isFunction[8 * size + (size - 1 - i)] = true
        }
        for i in 0..<7 {
            isFunction[(size - 1 - i) * size + 8] = true
        }
    }

    private static func drawFormatInfo(
        ecc: QrErrorCorrectionLevel,
        mask: Int,
        size: Int,
        modules: inout [Bool]
    ) {
        let data = (ecc.formatBits << 3) | mask
        var rem = data
        for _ in 0..<10 {
            rem = (rem << 1) ^ (((rem >> 9) & 1) * 0x537)
        }
        let bits = ((data << 10) | rem) ^ 0x5412

        // First copy: around top-left finder
        for i in 0...5 {
            modules[i * size + 8] = ((bits >> i) & 1) == 1
        }
        modules[7 * size + 8] = ((bits >> 6) & 1) == 1
        modules[8 * size + 8] = ((bits >> 7) & 1) == 1
        modules[8 * size + 7] = ((bits >> 8) & 1) == 1
        for i in 9..<15 {
            modules[8 * size + (14 - i)] = ((bits >> i) & 1) == 1
        }

        // Second copy: bottom-left & top-right
        for i in 0..<8 {
            modules[8 * size + (size - 1 - i)] = ((bits >> i) & 1) == 1
        }
        for i in 8..<15 {
            modules[(size - 15 + i) * size + 8] = ((bits >> i) & 1) == 1
        }
        modules[(size - 8) * size + 8] = true // dark module
    }

    private static func drawVersionInfo(
        version: Int,
        size: Int,
        modules: inout [Bool],
        isFunction: inout [Bool]
    ) {
        var rem = version
        for _ in 0..<12 {
            rem = (rem << 1) ^ (((rem >> 11) & 1) * 0x1F25)
        }
        let bits = (version << 12) | rem

        for i in 0..<18 {
            let dark = ((bits >> i) & 1) == 1
            let a = size - 11 + (i % 3)
            let b = i / 3
            setModule(x: a, y: b, dark: dark, size: size, modules: &modules, isFunction: &isFunction)
            setModule(x: b, y: a, dark: dark, size: size, modules: &modules, isFunction: &isFunction)
        }
    }

    private static func placeDataBits(
        bits: [Bool],
        size: Int,
        modules: inout [Bool],
        isFunction: [Bool]
    ) {
        var bitIdx = 0
        var upward = true
        var rightCol = size - 1

        while rightCol >= 1 {
            if rightCol == 6 {
                rightCol -= 1 // Skip vertical timing column
            }
            for step in 0..<size {
                let y = upward ? (size - 1 - step) : step
                for dx in 0..<2 {
                    let x = rightCol - dx
                    let idx = y * size + x
                    if !isFunction[idx] {
                        modules[idx] = bitIdx < bits.count ? bits[bitIdx] : false
                        bitIdx += 1
                    }
                }
            }
            upward.toggle()
            rightCol -= 2
        }
    }

    private static func applyMask(
        mask: Int,
        size: Int,
        modules: inout [Bool],
        isFunction: [Bool]
    ) {
        for y in 0..<size {
            for x in 0..<size {
                let idx = y * size + x
                if isFunction[idx] { continue }
                let invert: Bool
                switch mask {
                case 0: invert = (x + y) % 2 == 0
                case 1: invert = y % 2 == 0
                case 2: invert = x % 3 == 0
                case 3: invert = (x + y) % 3 == 0
                case 4: invert = (y / 2 + x / 3) % 2 == 0
                case 5: invert = ((x * y) % 2 + (x * y) % 3) == 0
                case 6: invert = ((x * y) % 2 + (x * y) % 3) % 2 == 0
                default: invert = ((x + y) % 2 + (x * y) % 3) % 2 == 0
                }
                if invert {
                    modules[idx].toggle()
                }
            }
        }
    }

    private static func calculatePenalty(modules: [Bool], size: Int) -> Int {
        var penalty = 0

        // Rule 1: Runs of 5+ same-color modules in rows and columns
        for y in 0..<size {
            var runColor = modules[y * size]
            var runLen = 1
            for x in 1..<size {
                let c = modules[y * size + x]
                if c == runColor {
                    runLen += 1
                } else {
                    if runLen >= 5 { penalty += 3 + (runLen - 5) }
                    runColor = c
                    runLen = 1
                }
            }
            if runLen >= 5 { penalty += 3 + (runLen - 5) }
        }
        for x in 0..<size {
            var runColor = modules[x]
            var runLen = 1
            for y in 1..<size {
                let c = modules[y * size + x]
                if c == runColor {
                    runLen += 1
                } else {
                    if runLen >= 5 { penalty += 3 + (runLen - 5) }
                    runColor = c
                    runLen = 1
                }
            }
            if runLen >= 5 { penalty += 3 + (runLen - 5) }
        }

        // Rule 2: 2x2 blocks of same color
        for y in 0..<(size - 1) {
            for x in 0..<(size - 1) {
                let c = modules[y * size + x]
                if c == modules[y * size + x + 1] &&
                   c == modules[(y + 1) * size + x] &&
                   c == modules[(y + 1) * size + x + 1] {
                    penalty += 3
                }
            }
        }

        // Rule 3: Finder-like 1:1:3:1:1 patterns with 4 light modules on either side
        let pA: [Bool] = [true, false, true, true, true, false, true, false, false, false, false]
        let pB: [Bool] = [false, false, false, false, true, false, true, true, true, false, true]
        if size >= 11 {
            for y in 0..<size {
                let row = y * size
                for x in 0...(size - 11) {
                    var matchA = true
                    var matchB = true
                    for k in 0..<11 {
                        let m = modules[row + x + k]
                        if m != pA[k] { matchA = false }
                        if m != pB[k] { matchB = false }
                        if !matchA && !matchB { break }
                    }
                    if matchA || matchB { penalty += 40 }
                }
            }
            for x in 0..<size {
                for y in 0...(size - 11) {
                    var matchA = true
                    var matchB = true
                    for k in 0..<11 {
                        let m = modules[(y + k) * size + x]
                        if m != pA[k] { matchA = false }
                        if m != pB[k] { matchB = false }
                        if !matchA && !matchB { break }
                    }
                    if matchA || matchB { penalty += 40 }
                }
            }
        }

        // Rule 4: Dark module balance around 50%
        var darkCount = 0
        for m in modules where m {
            darkCount += 1
        }
        let total = size * size
        let percentDeviation = abs((darkCount * 100) / total - 50)
        penalty += (percentDeviation / 5) * 10

        return penalty
    }
}
