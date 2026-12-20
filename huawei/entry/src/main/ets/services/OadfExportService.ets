import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { BusinessError, zlib } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import {
  ArrowRecord,
  computeSessionStats,
  EndSummary,
  groupArrowsByEnd,
  HeartRateSample,
  OadfExportBundle,
  SessionRecord
} from '../model/ArcheryModels';

const DOMAIN = 0x0001;
const TAG = 'OadfExport';

interface OadfJsonEnd {
  end: number;
  arrows: Array<number | string>;
  draw_times_ms: number[];
  heart_rates_bpm: number[];
  end_total: number;
}

interface OadfJsonHeartSample {
  time: string;
  bpm: number;
}

interface OadfJsonShotDetail {
  time: string;
  end: number;
  arrow: number;
  score: string;
  score_value: number;
  is_x: boolean;
  draw_time_ms: number;
  hr_draw_bpm: number;
  hr_release_bpm: number;
  peak_accel_ms2: number;
  peak_gyro_rads: number;
  auto_detected: boolean;
}

interface OadfCombinedJson {
  oadf: number;
  type: string;
  generator: string;
  date: string;
  started_at: string;
  ended_at: string;
  distance: number;
  target_face: string;
  arrows_per_end: number;
  total_score: number;
  x_count: number;
  avg_draw_time_ms: number;
  avg_hr_bpm: number;
  min_hr_bpm: number;
  max_hr_bpm: number;
  ends: OadfJsonEnd[];
  shots: OadfJsonShotDetail[];
  heart_rate_series: OadfJsonHeartSample[];
}

/**
 * Generates an Open Archery Data Format v1 (https://oadf.dev/) package:
 *   oadf.yaml
 *   archers/<archer>/<YYYY-MM-DD>.session.yaml
 *   archers/<archer>/scorecards/<YYYY-MM-DD-HHMM>.scorecard.yaml
 *   archers/<archer>/series/heart-<YYYY-MM-DD-HHMM>.csv
 *   archers/<archer>/series/shots-<YYYY-MM-DD-HHMM>.csv
 * plus a compressed .oadf.zip archive and single-file .oadf.json representation.
 */
export class OadfExportService {
  static pad2(n: number): string {
    return n < 10 ? `0${n}` : `${n}`;
  }

  static toUtcIso(ts: number): string {
    return new Date(ts).toISOString();
  }

  static toUtcDateStr(ts: number): string {
    const d = new Date(ts);
    return `${d.getUTCFullYear()}-${OadfExportService.pad2(d.getUTCMonth() + 1)}-${OadfExportService.pad2(d.getUTCDate())}`;
  }

  static toUtcStamp(ts: number): string {
    const d = new Date(ts);
    const datePart = OadfExportService.toUtcDateStr(ts);
    const timePart = `${OadfExportService.pad2(d.getUTCHours())}${OadfExportService.pad2(d.getUTCMinutes())}`;
    return `${datePart}-${timePart}`;
  }

  static sanitizeSlug(name: string): string {
    const lower = name.trim().toLowerCase();
    let out = '';
    for (let i = 0; i < lower.length; i++) {
      const ch = lower.charAt(i);
      const isAlphaNum = (ch >= 'a' && ch <= 'z') || (ch >= '0' && ch <= '9') || ch === '-' || ch === '_';
      if (isAlphaNum) {
        out += ch;
      } else if (ch === ' ') {
        out += '-';
      }
    }
    return out.length > 0 ? out : 'archer';
  }

  static formatOadfArrowToken(arrow: ArrowRecord): string {
    if (arrow.isX || arrow.scoreLabel === 'X') {
      return 'X';
    }
    if (arrow.scoreValue <= 0 || arrow.scoreLabel === 'M') {
      return 'M';
    }
    return `${arrow.scoreValue}`;
  }

  static buildBundleContents(session: SessionRecord, archerName: string): OadfExportBundle {
    const startTs = session.startedAt > 0 ? session.startedAt : Date.now();
    let endTs = startTs;
    for (let i = 0; i < session.arrows.length; i++) {
      if (session.arrows[i].timestamp > endTs) {
        endTs = session.arrows[i].timestamp;
      }
    }
    const hrSeries: HeartRateSample[] = session.heartRateSeries ? session.heartRateSeries : [];
    for (let i = 0; i < hrSeries.length; i++) {
      if (hrSeries[i].timestamp > endTs) {
        endTs = hrSeries[i].timestamp;
      }
    }

    const dateStr = OadfExportService.toUtcDateStr(startTs);
    const stamp = OadfExportService.toUtcStamp(startTs);
    const archerSlug = OadfExportService.sanitizeSlug(archerName);
    const stats = computeSessionStats(session);
    const ends: EndSummary[] = groupArrowsByEnd(session.arrows, session.arrowsPerEnd);
    const distance = session.distanceMeters > 0 ? session.distanceMeters : 18;
    const targetFace = distance <= 25 ? '40cm' : '122cm';

    const scorecardRel = `scorecards/${stamp}.scorecard.yaml`;
    const heartRel = `series/heart-${stamp}.csv`;
    const shotsRel = `series/shots-${stamp}.csv`;

    // 1. Package root manifest: oadf.yaml
    const oadfYaml = [
      'oadf: 1',
      'type: package',
      `created: "${OadfExportService.toUtcIso(Date.now())}"`,
      'generator: "Archery Timer (Huawei Watch 5)"',
      `archers:`,
      `  - "${archerSlug}"`,
      ''
    ].join('\n');

    // 2. Session document: archers/<archer>/<YYYY-MM-DD>.session.yaml
    const sessionLines: string[] = [
      'oadf: 1',
      'type: session',
      `date: "${dateStr}"`,
      `started_at: "${OadfExportService.toUtcIso(startTs)}"`,
      `ended_at: "${OadfExportService.toUtcIso(endTs)}"`,
      `distance: ${distance}`,
      `target_face: "${targetFace}"`,
      `device: "HUAWEI WATCH 5"`,
      `arrows_count: ${stats.arrowCount}`,
      `total_score: ${stats.totalScore}`,
      `x_count: ${stats.xCount}`,
      `avg_draw_time_ms: ${stats.avgDrawTimeMs}`,
      `avg_hr_bpm: ${stats.avgHrBpm}`,
      `min_hr_bpm: ${stats.minHrBpm}`,
      `max_hr_bpm: ${stats.maxHrBpm}`,
      'scorecards:',
      `  - "${scorecardRel}"`,
      'series:',
      `  - type: heart_rate`,
      `    file: "${heartRel}"`,
      `  - type: shot_timing`,
      `    file: "${shotsRel}"`,
      ''
    ];
    const sessionYaml = sessionLines.join('\n');

    // 3. Scorecard document: archers/<archer>/scorecards/<stamp>.scorecard.yaml
    const scorecardLines: string[] = [
      'oadf: 1',
      'type: scorecard',
      `session: "${dateStr}"`,
      `date: "${dateStr}"`,
      `started_at: "${OadfExportService.toUtcIso(startTs)}"`,
      `distance: ${distance}`,
      `target_face: "${targetFace}"`,
      `arrows_per_end: ${session.arrowsPerEnd}`,
      `total_score: ${stats.totalScore}`,
      `x_count: ${stats.xCount}`,
      'ends:'
    ];

    const jsonEnds: OadfJsonEnd[] = [];
    for (let i = 0; i < ends.length; i++) {
      const endSummary = ends[i];
      const arrowTokens: string[] = [];
      const arrowJsonValues: Array<number | string> = [];
      const drawTimes: number[] = [];
      const hrValues: number[] = [];

      for (let j = 0; j < endSummary.arrows.length; j++) {
        const arr = endSummary.arrows[j];
        const tok = OadfExportService.formatOadfArrowToken(arr);
        arrowTokens.push(tok);
        if (tok === 'X' || tok === 'M') {
          arrowJsonValues.push(tok);
        } else {
          arrowJsonValues.push(arr.scoreValue);
        }
        drawTimes.push(arr.drawTimeMs);
        hrValues.push(arr.hrAtReleaseBpm > 0 ? arr.hrAtReleaseBpm : arr.hrAtDrawBpm);
      }

      scorecardLines.push(`  - end: ${endSummary.endNumber}`);
      scorecardLines.push(`    arrows: [${arrowTokens.join(', ')}]`);
      scorecardLines.push(`    draw_times_ms: [${drawTimes.join(', ')}]`);
      scorecardLines.push(`    heart_rates_bpm: [${hrValues.join(', ')}]`);

      const jsonEnd: OadfJsonEnd = {
        end: endSummary.endNumber,
        arrows: arrowJsonValues,
        draw_times_ms: drawTimes,
        heart_rates_bpm: hrValues,
        end_total: endSummary.totalScore
      };
      jsonEnds.push(jsonEnd);
    }
    if (ends.length === 0) {
      scorecardLines.push('  []');
    }
    scorecardLines.push('');
    const scorecardYaml = scorecardLines.join('\n');

    // 4. Sidecar Heart Rate CSV: archers/<archer>/series/heart-<stamp>.csv (OADF time,bpm)
    const heartLines: string[] = ['time,bpm'];
    const jsonHrSeries: OadfJsonHeartSample[] = [];
    for (let i = 0; i < hrSeries.length; i++) {
      const iso = OadfExportService.toUtcIso(hrSeries[i].timestamp);
      heartLines.push(`${iso},${hrSeries[i].bpm}`);
      jsonHrSeries.push({ time: iso, bpm: hrSeries[i].bpm });
    }
    // If no continuous samples exist yet, emit per-arrow HR points so file isn't empty
    if (hrSeries.length === 0) {
      for (let i = 0; i < session.arrows.length; i++) {
        const arr = session.arrows[i];
        const bpm = arr.hrAtReleaseBpm > 0 ? arr.hrAtReleaseBpm : arr.hrAtDrawBpm;
        if (bpm > 0) {
          const iso = OadfExportService.toUtcIso(arr.timestamp);
          heartLines.push(`${iso},${bpm}`);
          jsonHrSeries.push({ time: iso, bpm: bpm });
        }
      }
    }
    heartLines.push('');
    const heartCsv = heartLines.join('\n');

    // 5. Sidecar Shot Timing & Telemetry CSV: archers/<archer>/series/shots-<stamp>.csv
    const shotLines: string[] = [
      'time,end,arrow,score,score_value,is_x,draw_time_ms,hr_draw_bpm,hr_release_bpm,peak_accel_ms2,peak_gyro_rads,auto_detected'
    ];
    const jsonShots: OadfJsonShotDetail[] = [];
    for (let i = 0; i < session.arrows.length; i++) {
      const a = session.arrows[i];
      const iso = OadfExportService.toUtcIso(a.timestamp);
      const tok = OadfExportService.formatOadfArrowToken(a);
      shotLines.push(
        `${iso},${a.endNumber},${a.arrowInEnd},${tok},${a.scoreValue},${a.isX ? 'true' : 'false'},` +
        `${a.drawTimeMs},${a.hrAtDrawBpm},${a.hrAtReleaseBpm},${a.peakAccel},${a.peakGyro},${a.autoDetected ? 'true' : 'false'}`
      );
      jsonShots.push({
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
      });
    }
    shotLines.push('');
    const shotsCsv = shotLines.join('\n');

    // 6. Combined single-file OADF JSON (equivalent schema for apps preferring single JSON import)
    const combinedObj: OadfCombinedJson = {
      oadf: 1,
      type: 'scorecard',
      generator: 'Archery Timer (Huawei Watch 5)',
      date: dateStr,
      started_at: OadfExportService.toUtcIso(startTs),
      ended_at: OadfExportService.toUtcIso(endTs),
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
    };
    const combinedJson = JSON.stringify(combinedObj, null, 2);

    return {
      stamp: stamp,
      dateStr: dateStr,
      archerSlug: archerSlug,
      oadfYaml: oadfYaml,
      sessionYaml: sessionYaml,
      scorecardYaml: scorecardYaml,
      heartCsv: heartCsv,
      shotsCsv: shotsCsv,
      combinedJson: combinedJson,
      folderPath: '',
      zipPath: '',
      zipReady: false
    };
  }

  private static ensureDir(dirPath: string): void {
    try {
      if (!fileIo.accessSync(dirPath)) {
        fileIo.mkdirSync(dirPath, true);
      }
    } catch (_err) {
      try {
        fileIo.mkdirSync(dirPath, true);
      } catch (mkdirErr) {
        const err = mkdirErr as BusinessError;
        hilog.warn(DOMAIN, TAG, 'mkdir warning for %{public}s: %{public}s', dirPath, err.message);
      }
    }
  }

  private static writeTextFile(filePath: string, content: string): void {
    try {
      const file = fileIo.openSync(
        filePath,
        fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC
      );
      try {
        fileIo.writeSync(file.fd, content);
      } finally {
        fileIo.closeSync(file);
      }
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, 'writeTextFile failed for %{public}s: %{public}s', filePath, err.message);
    }
  }

  static async writeOadfToStorage(
    context: common.UIAbilityContext | undefined,
    session: SessionRecord,
    archerName: string
  ): Promise<OadfExportBundle> {
    const bundle = OadfExportService.buildBundleContents(session, archerName);
    if (context === undefined) {
      return bundle;
    }

    const baseDir = `${context.filesDir}/oadf_exports`;
    const pkgDir = `${baseDir}/archery-${bundle.stamp}`;
    const archerDir = `${pkgDir}/archers/${bundle.archerSlug}`;
    const scorecardsDir = `${archerDir}/scorecards`;
    const seriesDir = `${archerDir}/series`;
    const zipPath = `${baseDir}/archery-${bundle.stamp}.oadf.zip`;

    try {
      OadfExportService.ensureDir(baseDir);
      OadfExportService.ensureDir(pkgDir);
      OadfExportService.ensureDir(archerDir);
      OadfExportService.ensureDir(scorecardsDir);
      OadfExportService.ensureDir(seriesDir);

      OadfExportService.writeTextFile(`${pkgDir}/oadf.yaml`, bundle.oadfYaml);
      OadfExportService.writeTextFile(`${archerDir}/${bundle.dateStr}.session.yaml`, bundle.sessionYaml);
      OadfExportService.writeTextFile(`${scorecardsDir}/${bundle.stamp}.scorecard.yaml`, bundle.scorecardYaml);
      OadfExportService.writeTextFile(`${seriesDir}/heart-${bundle.stamp}.csv`, bundle.heartCsv);
      OadfExportService.writeTextFile(`${seriesDir}/shots-${bundle.stamp}.csv`, bundle.shotsCsv);
      OadfExportService.writeTextFile(`${baseDir}/archery-${bundle.stamp}.oadf.json`, bundle.combinedJson);

      bundle.folderPath = pkgDir;
      bundle.zipPath = zipPath;

      // Remove stale zip if re-exporting same minute
      try {
        if (fileIo.accessSync(zipPath)) {
          fileIo.unlinkSync(zipPath);
        }
      } catch (_ignore) {
        // Ignore if zip did not exist
      }

      const zipOptions: zlib.Options = {
        level: zlib.CompressLevel.COMPRESS_LEVEL_DEFAULT_COMPRESSION,
        memLevel: zlib.MemLevel.MEM_LEVEL_DEFAULT,
        strategy: zlib.CompressStrategy.COMPRESS_STRATEGY_DEFAULT_STRATEGY
      };
      await zlib.compressFile(pkgDir, zipPath, zipOptions);
      bundle.zipReady = true;
      hilog.info(DOMAIN, TAG, 'OADF package written & zipped: %{public}s', zipPath);
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, 'OADF local write/zip error: %{public}d %{public}s', err.code, err.message);
    }

    return bundle;
  }
}
