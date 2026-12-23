import Foundation

/**
 * Zero-dependency pure-Swift PKZIP archive writer (STORE method 0, UTF-8 filenames).
 * Matches `tools/oadf_qr_receiver.html`'s `buildZipBlob` and creates standard `.oadf.zip`
 * packages readable by macOS Archive Utility, `unzip`, Python `zipfile`, and RCherry.
 */
public enum ZipArchiveWriter {
    public static func buildArchive(entries: [(path: String, data: Data)]) -> Data {
        var archive = Data()
        var centralDirectory = Data()

        for entry in entries {
            let nameBytes = Data(entry.path.utf8)
            let fileData = entry.data
            let crc = OadfQrEncoder.crc32(fileData)
            let size = UInt32(fileData.count)
            let nameLen = UInt16(nameBytes.count)
            let localOffset = UInt32(archive.count)

            // Local file header (30 bytes + filename)
            archive.appendLE32(0x0403_4b50) // signature
            archive.appendLE16(20)          // version needed to extract
            archive.appendLE16(0x0800)      // UTF-8 filename flag
            archive.appendLE16(0)           // compression method: STORE
            archive.appendLE16(0)           // last mod file time
            archive.appendLE16(0x5421)      // last mod file date
            archive.appendLE32(crc)         // CRC-32
            archive.appendLE32(size)        // compressed size
            archive.appendLE32(size)        // uncompressed size
            archive.appendLE16(nameLen)     // file name length
            archive.appendLE16(0)           // extra field length
            archive.append(nameBytes)
            archive.append(fileData)

            // Central directory header (46 bytes + filename)
            centralDirectory.appendLE32(0x0201_4b50) // signature
            centralDirectory.appendLE16(20)          // version made by
            centralDirectory.appendLE16(20)          // version needed to extract
            centralDirectory.appendLE16(0x0800)      // UTF-8 flag
            centralDirectory.appendLE16(0)           // method: STORE
            centralDirectory.appendLE16(0)           // mod time
            centralDirectory.appendLE16(0x5421)      // mod date
            centralDirectory.appendLE32(crc)         // CRC-32
            centralDirectory.appendLE32(size)        // compressed size
            centralDirectory.appendLE32(size)        // uncompressed size
            centralDirectory.appendLE16(nameLen)     // file name length
            centralDirectory.appendLE16(0)           // extra length
            centralDirectory.appendLE16(0)           // comment length
            centralDirectory.appendLE16(0)           // disk number start
            centralDirectory.appendLE16(0)           // internal file attrs
            centralDirectory.appendLE32(0)           // external file attrs
            centralDirectory.appendLE32(localOffset) // relative offset of local header
            centralDirectory.append(nameBytes)
        }

        let centralOffset = UInt32(archive.count)
        let centralSize = UInt32(centralDirectory.count)
        let entryCount = UInt16(entries.count)

        archive.append(centralDirectory)

        // End of central directory record (22 bytes)
        archive.appendLE32(0x0605_4b50)
        archive.appendLE16(0)
        archive.appendLE16(0)
        archive.appendLE16(entryCount)
        archive.appendLE16(entryCount)
        archive.appendLE32(centralSize)
        archive.appendLE32(centralOffset)
        archive.appendLE16(0)

        return archive
    }
}

private extension Data {
    mutating func appendLE16(_ value: UInt16) {
        var le = value.littleEndian
        Swift.withUnsafeBytes(of: &le) { append(contentsOf: $0) }
    }

    mutating func appendLE32(_ value: UInt32) {
        var le = value.littleEndian
        Swift.withUnsafeBytes(of: &le) { append(contentsOf: $0) }
    }
}
