import { BusinessError, zlib } from '@kit.BasicServicesKit';
import { util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { OadfExportBundle } from '../model/ArcheryModels';

const DOMAIN = 0x0001;
const TAG = 'OadfQrEncoder';

// RFC 9285 Base45 alphabet — every character is inside ISO/IEC 18004 QR Alphanumeric mode
const BASE45_CHARSET = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%*+-./:';

export enum QrExportMode {
  COMPRESSED_BUNDLE = 'COMPRESSED_BUNDLE',
  SCORECARD_YAML = 'SCORECARD_YAML',
  SHOTS_CSV = 'SHOTS_CSV',
  HEART_CSV = 'HEART_CSV'
}

export interface QrChunkFrame {
  index: number;
  total: number;
  fileName: string;
  payload: string;
  compressed: boolean;
  rawBytes: number;
  encodedBytes: number;
}

interface TransportFileEntry {
  p: string;
  c: string;
}

interface TransportEnvelope {
  v: number;
  stamp: string;
  archer: string;
  files: TransportFileEntry[];
}

/**
 * Multi-part OADF v1 QR encoder optimized for Huawei Watch 5 circular AMOLED scanning.
 *
 * Supports two transport formats (both keep the underlying OADF v1 YAML/CSV files 100% pure):
 * 1. Compressed All-in-One Bundle (`OADF1Z:<part>/<total>:<crc32>:<base45>`):
 *    - Packs all 5 OADF v1 files (oadf.yaml, session.yaml, scorecard.yaml, heart.csv, shots.csv)
 *    - Compresses with RFC 1950 zlib deflate (`@kit.BasicServicesKit`)
 *    - Encodes with RFC 9285 Base45 so the entire QR stays in high-density QR Alphanumeric mode
 *    - Falls back to `OADF1R:...` (raw Base45) if native zlib is unavailable in Previewer
 * 2. Plain Text Modes (`# OADF:<part>/<total>|id:<stamp>|file:<name>\n<lines>`):
 *    - Human-readable line-aligned chunks for manual scan/paste or receiver auto-assembly
 */
export class OadfQrEncoder {
  // Plain UTF-8 mode (QR Byte mode): ~290 chars/QR
  static readonly MAX_PLAIN_CHARS = 290;
  // Base45 mode (QR Alphanumeric mode — ~18% denser than Byte/Base64): 380 chars/QR
  static readonly MAX_BASE45_CHARS = 380;

  static getModeLabel(mode: QrExportMode): string {
    if (mode === QrExportMode.COMPRESSED_BUNDLE) {
      return 'ZLIB Pack';
    }
    if (mode === QrExportMode.HEART_CSV) {
      return 'Heart CSV';
    }
    if (mode === QrExportMode.SHOTS_CSV) {
      return 'Shots CSV';
    }
    return 'OADF YAML';
  }

  static nextMode(mode: QrExportMode): QrExportMode {
    if (mode === QrExportMode.COMPRESSED_BUNDLE) {
      return QrExportMode.SCORECARD_YAML;
    }
    if (mode === QrExportMode.SCORECARD_YAML) {
      return QrExportMode.SHOTS_CSV;
    }
    if (mode === QrExportMode.SHOTS_CSV) {
      return QrExportMode.HEART_CSV;
    }
    return QrExportMode.COMPRESSED_BUNDLE;
  }

  /**
   * Standard IEEE 802.3 CRC-32 returned as 8-character uppercase hex.
   */
  static crc32Hex(bytes: Uint8Array): string {
    let crc = 0xFFFFFFFF;
    for (let i = 0; i < bytes.length; i++) {
      crc = (crc ^ bytes[i]) >>> 0;
      for (let b = 0; b < 8; b++) {
        if ((crc & 1) !== 0) {
          crc = ((crc >>> 1) ^ 0xEDB88320) >>> 0;
        } else {
          crc = (crc >>> 1) >>> 0;
        }
      }
    }
    const finalCrc = (crc ^ 0xFFFFFFFF) >>> 0;
    return finalCrc.toString(16).toUpperCase().padStart(8, '0');
  }

  /**
   * RFC 9285 Base45 encoder — maps 2 bytes -> 3 Alphanumeric chars, trailing 1 byte -> 2 chars.
   */
  static encodeBase45(bytes: Uint8Array): string {
    const out: string[] = [];
    let i = 0;
    while (i < bytes.length) {
      if (i + 1 < bytes.length) {
        const val = (bytes[i] << 8) + bytes[i + 1];
        const e = Math.floor(val / 2025);
        const rem = val % 2025;
        const d = Math.floor(rem / 45);
        const c = rem % 45;
        out.push(BASE45_CHARSET.charAt(c));
        out.push(BASE45_CHARSET.charAt(d));
        out.push(BASE45_CHARSET.charAt(e));
        i += 2;
      } else {
        const val = bytes[i];
        const d = Math.floor(val / 45);
        const c = val % 45;
        out.push(BASE45_CHARSET.charAt(c));
        out.push(BASE45_CHARSET.charAt(d));
        i += 1;
      }
    }
    return out.join('');
  }

  static async encodeBundle(bundle: OadfExportBundle, mode: QrExportMode): Promise<QrChunkFrame[]> {
    if (mode === QrExportMode.COMPRESSED_BUNDLE) {
      return await OadfQrEncoder.encodeCompressedBundle(bundle);
    }

    let rawText = bundle.scorecardYaml;
    let fileName = `${bundle.stamp}.scorecard.yaml`;

    if (mode === QrExportMode.HEART_CSV) {
      rawText = bundle.heartCsv;
      fileName = `heart-${bundle.stamp}.csv`;
    } else if (mode === QrExportMode.SHOTS_CSV) {
      rawText = bundle.shotsCsv;
      fileName = `shots-${bundle.stamp}.csv`;
    }

    return OadfQrEncoder.chunkPlainText(rawText, bundle.stamp, fileName);
  }

  private static async encodeCompressedBundle(bundle: OadfExportBundle): Promise<QrChunkFrame[]> {
    const files: TransportFileEntry[] = [
      { p: 'oadf.yaml', c: bundle.oadfYaml },
      { p: `archers/${bundle.archerSlug}/${bundle.dateStr}.session.yaml`, c: bundle.sessionYaml },
      { p: `archers/${bundle.archerSlug}/scorecards/${bundle.stamp}.scorecard.yaml`, c: bundle.scorecardYaml },
      { p: `archers/${bundle.archerSlug}/series/heart-${bundle.stamp}.csv`, c: bundle.heartCsv },
      { p: `archers/${bundle.archerSlug}/series/shots-${bundle.stamp}.csv`, c: bundle.shotsCsv }
    ];

    const envelope: TransportEnvelope = {
      v: 1,
      stamp: bundle.stamp,
      archer: bundle.archerSlug,
      files: files
    };

    const jsonStr = JSON.stringify(envelope);
    const encoder = new util.TextEncoder();
    const rawBytes = encoder.encodeInto(jsonStr);

    let payloadBytes: Uint8Array = rawBytes;
    let isCompressed = false;

    try {
      const zipObj = zlib.createZipSync();
      const srcBuf = new ArrayBuffer(rawBytes.byteLength);
      new Uint8Array(srcBuf).set(rawBytes);

      const bound = await zipObj.compressBound(rawBytes.byteLength);
      const destBuf = new ArrayBuffer(bound + 64);
      const info = await zipObj.compress2(
        destBuf,
        srcBuf,
        zlib.CompressLevel.COMPRESS_LEVEL_BEST_COMPRESSION,
        rawBytes.byteLength
      );

      if (info.status === zlib.ReturnStatus.OK && info.destLen > 0) {
        payloadBytes = new Uint8Array(destBuf, 0, info.destLen);
        isCompressed = true;
        hilog.info(
          DOMAIN,
          TAG,
          'ZLIB compressed OADF bundle: %{public}d -> %{public}d bytes',
          rawBytes.byteLength,
          payloadBytes.byteLength
        );
      }
    } catch (error) {
      const err = error as BusinessError;
      hilog.warn(DOMAIN, TAG, 'Native zlib unavailable (fallback to raw Base45): %{public}s', err.message);
      payloadBytes = rawBytes;
      isCompressed = false;
    }

    const crcHex = OadfQrEncoder.crc32Hex(payloadBytes);
    const b45 = OadfQrEncoder.encodeBase45(payloadBytes);
    const prefix = isCompressed ? 'OADF1Z' : 'OADF1R';
    const chunkSize = OadfQrEncoder.MAX_BASE45_CHARS;
    const total = Math.max(1, Math.ceil(b45.length / chunkSize));

    const frames: QrChunkFrame[] = [];
    for (let i = 0; i < total; i++) {
      const partNum = i + 1;
      const slice = b45.substring(i * chunkSize, (i + 1) * chunkSize);
      const frame: QrChunkFrame = {
        index: partNum,
        total: total,
        fileName: `archery-${bundle.stamp}.oadf.zip`,
        payload: `${prefix}:${partNum}/${total}:${crcHex}:${slice}`,
        compressed: isCompressed,
        rawBytes: rawBytes.byteLength,
        encodedBytes: payloadBytes.byteLength
      };
      frames.push(frame);
    }
    return frames;
  }

  static chunkPlainText(text: string, stamp: string, fileName: string): QrChunkFrame[] {
    const normalized = text.replace(/\r\n/g, '\n').trim();
    const lines = normalized.length > 0 ? normalized.split('\n') : [''];

    const bodyChunks: string[] = [];
    let current = '';

    for (let i = 0; i < lines.length; i++) {
      let line = lines[i];

      while (line.length > OadfQrEncoder.MAX_PLAIN_CHARS) {
        if (current.length > 0) {
          bodyChunks.push(current);
          current = '';
        }
        bodyChunks.push(line.substring(0, OadfQrEncoder.MAX_PLAIN_CHARS));
        line = line.substring(OadfQrEncoder.MAX_PLAIN_CHARS);
      }

      const candidate = current.length === 0 ? line : `${current}\n${line}`;
      if (candidate.length > OadfQrEncoder.MAX_PLAIN_CHARS && current.length > 0) {
        bodyChunks.push(current);
        current = line;
      } else {
        current = candidate;
      }
    }

    if (current.length > 0 || bodyChunks.length === 0) {
      bodyChunks.push(current);
    }

    const total = bodyChunks.length;
    const frames: QrChunkFrame[] = [];
    for (let idx = 0; idx < total; idx++) {
      const partNum = idx + 1;
      const header = `# OADF:${partNum}/${total}|id:${stamp}|file:${fileName}`;
      const frame: QrChunkFrame = {
        index: partNum,
        total: total,
        fileName: fileName,
        payload: `${header}\n${bodyChunks[idx]}`,
        compressed: false,
        rawBytes: normalized.length,
        encodedBytes: normalized.length
      };
      frames.push(frame);
    }
    return frames;
  }
}
