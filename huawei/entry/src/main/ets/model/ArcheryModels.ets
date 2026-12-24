export enum DetectorState {
  IDLE = 'IDLE',
  DRAWING = 'DRAWING',
  HOLDING = 'HOLDING',
  RELEASED = 'RELEASED',
  COOLDOWN = 'COOLDOWN'
}

export interface GravityVector {
  x: number;
  y: number;
  z: number;
}

export interface HandCalibration {
  rest?: GravityVector;
  anchor?: GravityVector;
}

export enum SensitivityLevel {
  LOW = 'LOW',
  MEDIUM = 'MEDIUM',
  HIGH = 'HIGH'
}

export enum WatchHand {
  BOW_HAND = 'BOW_HAND',
  STRING_HAND = 'STRING_HAND'
}

export interface ScoreOption {
  label: string;
  value: number;
  isX: boolean;
  bgColor: string;
  textColor: string;
  borderColor: string;
}

export interface HeartRateSample {
  timestamp: number;
  bpm: number;
}

export interface ArrowRecord {
  id: string;
  endNumber: number;
  arrowInEnd: number;
  drawTimeMs: number;
  scoreLabel: string;
  scoreValue: number;
  isX: boolean;
  timestamp: number;
  peakAccel: number;
  peakGyro: number;
  hrAtDrawBpm: number;
  hrAtReleaseBpm: number;
  autoDetected: boolean;
}

export interface EndSummary {
  endNumber: number;
  arrows: ArrowRecord[];
  totalScore: number;
  xCount: number;
  avgDrawTimeMs: number;
  avgHrBpm: number;
}

export interface SessionRecord {
  id: string;
  startedAt: number;
  arrowsPerEnd: number;
  distanceMeters: number;
  arrows: ArrowRecord[];
  heartRateSeries: HeartRateSample[];
}

export interface AppSettings {
  arrowsPerEnd: number;
  distanceMeters: number;
  archerName: string;
  watchHand: WatchHand;
  sensitivity: SensitivityLevel;
  autoPromptScore: boolean;
  hapticsEnabled: boolean;
  trackHeartRate: boolean;
  keepScreenOn: boolean;
  bowCalibration?: HandCalibration;
  stringCalibration?: HandCalibration;
}

export interface SessionStats {
  totalScore: number;
  maxPossibleScore: number;
  arrowCount: number;
  xCount: number;
  tenCount: number;
  avgDrawTimeMs: number;
  minDrawTimeMs: number;
  maxDrawTimeMs: number;
  avgHrBpm: number;
  minHrBpm: number;
  maxHrBpm: number;
}

export interface SensorTelemetry {
  linearAccel: number;
  gyroMag: number;
  pitchDeg: number;
  peakAccel: number;
  peakGyro: number;
  isRaised: boolean;
  sensorAvailable: boolean;
}

export interface HeartRateStatus {
  currentBpm: number;
  permissionGranted: boolean;
  sensorActive: boolean;
  sampleCount: number;
}

export interface PendingShot {
  drawTimeMs: number;
  peakAccel: number;
  peakGyro: number;
  hrAtDrawBpm: number;
  hrAtReleaseBpm: number;
  autoDetected: boolean;
  timestamp: number;
}

export interface OadfExportBundle {
  stamp: string;
  dateStr: string;
  archerSlug: string;
  oadfYaml: string;
  sessionYaml: string;
  scorecardYaml: string;
  heartCsv: string;
  shotsCsv: string;
  combinedJson: string;
  folderPath: string;
  zipPath: string;
  zipReady: boolean;
}

export const TARGET_SCORE_OPTIONS: ScoreOption[] = [
  { label: 'X', value: 10, isX: true, bgColor: '#FACC15', textColor: '#000000', borderColor: '#FEF08A' },
  { label: '10', value: 10, isX: false, bgColor: '#FACC15', textColor: '#000000', borderColor: '#EAB308' },
  { label: '9', value: 9, isX: false, bgColor: '#FDE047', textColor: '#000000', borderColor: '#CA8A04' },
  { label: '8', value: 8, isX: false, bgColor: '#EF4444', textColor: '#FFFFFF', borderColor: '#FCA5A5' },
  { label: '7', value: 7, isX: false, bgColor: '#DC2626', textColor: '#FFFFFF', borderColor: '#F87171' },
  { label: '6', value: 6, isX: false, bgColor: '#3B82F6', textColor: '#FFFFFF', borderColor: '#93C5FD' },
  { label: '5', value: 5, isX: false, bgColor: '#2563EB', textColor: '#FFFFFF', borderColor: '#60A5FA' },
  { label: '4', value: 4, isX: false, bgColor: '#1F2937', textColor: '#FFFFFF', borderColor: '#6B7280' },
  { label: '3', value: 3, isX: false, bgColor: '#111827', textColor: '#FFFFFF', borderColor: '#4B5563' },
  { label: '2', value: 2, isX: false, bgColor: '#F3F4F6', textColor: '#000000', borderColor: '#D1D5DB' },
  { label: '1', value: 1, isX: false, bgColor: '#E5E7EB', textColor: '#000000', borderColor: '#9CA3AF' },
  { label: 'M', value: 0, isX: false, bgColor: '#4B5563', textColor: '#FFFFFF', borderColor: '#9CA3AF' }
];

export function createDefaultSettings(): AppSettings {
  const settings: AppSettings = {
    arrowsPerEnd: 3,
    distanceMeters: 18,
    archerName: 'archer',
    watchHand: WatchHand.BOW_HAND,
    sensitivity: SensitivityLevel.MEDIUM,
    autoPromptScore: true,
    hapticsEnabled: true,
    trackHeartRate: true,
    keepScreenOn: true
  };
  return settings;
}

export function createEmptySession(arrowsPerEnd: number, distanceMeters: number = 18): SessionRecord {
  const now = Date.now();
  const session: SessionRecord = {
    id: `session_${now}`,
    startedAt: now,
    arrowsPerEnd: arrowsPerEnd,
    distanceMeters: distanceMeters,
    arrows: [],
    heartRateSeries: []
  };
  return session;
}

export function getScoreOption(label: string): ScoreOption {
  for (let i = 0; i < TARGET_SCORE_OPTIONS.length; i++) {
    if (TARGET_SCORE_OPTIONS[i].label === label) {
      return TARGET_SCORE_OPTIONS[i];
    }
  }
  return TARGET_SCORE_OPTIONS[TARGET_SCORE_OPTIONS.length - 1];
}

export function formatDrawTime(ms: number): string {
  if (ms <= 0) {
    return '0.00s';
  }
  const seconds = ms / 1000.0;
  return `${seconds.toFixed(2)}s`;
}

export function formatDrawTimeShort(ms: number): string {
  if (ms <= 0) {
    return '0.0s';
  }
  const seconds = ms / 1000.0;
  return `${seconds.toFixed(1)}s`;
}

export function computeSessionStats(session: SessionRecord): SessionStats {
  const arrows = session.arrows;
  let totalScore = 0;
  let xCount = 0;
  let tenCount = 0;
  let totalDrawMs = 0;
  let minDrawMs = Number.MAX_VALUE;
  let maxDrawMs = 0;
  let timedCount = 0;

  let hrSum = 0;
  let hrCount = 0;
  let minHr = Number.MAX_VALUE;
  let maxHr = 0;

  for (let i = 0; i < arrows.length; i++) {
    const a = arrows[i];
    totalScore += a.scoreValue;
    if (a.isX) {
      xCount += 1;
    }
    if (a.scoreValue === 10) {
      tenCount += 1;
    }
    if (a.drawTimeMs > 0) {
      totalDrawMs += a.drawTimeMs;
      timedCount += 1;
      if (a.drawTimeMs < minDrawMs) {
        minDrawMs = a.drawTimeMs;
      }
      if (a.drawTimeMs > maxDrawMs) {
        maxDrawMs = a.drawTimeMs;
      }
    }
  }

  const series = session.heartRateSeries ? session.heartRateSeries : [];
  for (let i = 0; i < series.length; i++) {
    const bpm = series[i].bpm;
    if (bpm > 0) {
      hrSum += bpm;
      hrCount += 1;
      if (bpm < minHr) {
        minHr = bpm;
      }
      if (bpm > maxHr) {
        maxHr = bpm;
      }
    }
  }

  // Fallback to per-arrow HR if continuous series is empty
  if (hrCount === 0) {
    for (let i = 0; i < arrows.length; i++) {
      const bpm = arrows[i].hrAtReleaseBpm > 0 ? arrows[i].hrAtReleaseBpm : arrows[i].hrAtDrawBpm;
      if (bpm > 0) {
        hrSum += bpm;
        hrCount += 1;
        if (bpm < minHr) {
          minHr = bpm;
        }
        if (bpm > maxHr) {
          maxHr = bpm;
        }
      }
    }
  }

  const stats: SessionStats = {
    totalScore: totalScore,
    maxPossibleScore: arrows.length * 10,
    arrowCount: arrows.length,
    xCount: xCount,
    tenCount: tenCount,
    avgDrawTimeMs: timedCount > 0 ? Math.round(totalDrawMs / timedCount) : 0,
    minDrawTimeMs: timedCount > 0 ? minDrawMs : 0,
    maxDrawTimeMs: timedCount > 0 ? maxDrawMs : 0,
    avgHrBpm: hrCount > 0 ? Math.round(hrSum / hrCount) : 0,
    minHrBpm: hrCount > 0 ? minHr : 0,
    maxHrBpm: hrCount > 0 ? maxHr : 0
  };
  return stats;
}

export function groupArrowsByEnd(arrows: ArrowRecord[], arrowsPerEnd: number): EndSummary[] {
  const safePerEnd = arrowsPerEnd > 0 ? arrowsPerEnd : 3;
  const ends: EndSummary[] = [];
  if (arrows.length === 0) {
    return ends;
  }

  let maxEnd = 1;
  for (let i = 0; i < arrows.length; i++) {
    const endNum = arrows[i].endNumber > 0
      ? arrows[i].endNumber
      : Math.floor(i / safePerEnd) + 1;
    if (endNum > maxEnd) {
      maxEnd = endNum;
    }
  }

  for (let e = 1; e <= maxEnd; e++) {
    const endArrows: ArrowRecord[] = [];
    let totalScore = 0;
    let xCount = 0;
    let totalDraw = 0;
    let timed = 0;
    let hrSum = 0;
    let hrCount = 0;

    for (let i = 0; i < arrows.length; i++) {
      const a = arrows[i];
      const endNum = a.endNumber > 0 ? a.endNumber : Math.floor(i / safePerEnd) + 1;
      if (endNum === e) {
        endArrows.push(a);
        totalScore += a.scoreValue;
        if (a.isX) {
          xCount += 1;
        }
        if (a.drawTimeMs > 0) {
          totalDraw += a.drawTimeMs;
          timed += 1;
        }
        const bpm = a.hrAtReleaseBpm > 0 ? a.hrAtReleaseBpm : a.hrAtDrawBpm;
        if (bpm > 0) {
          hrSum += bpm;
          hrCount += 1;
        }
      }
    }

    if (endArrows.length > 0) {
      const summary: EndSummary = {
        endNumber: e,
        arrows: endArrows,
        totalScore: totalScore,
        xCount: xCount,
        avgDrawTimeMs: timed > 0 ? Math.round(totalDraw / timed) : 0,
        avgHrBpm: hrCount > 0 ? Math.round(hrSum / hrCount) : 0
      };
      ends.push(summary);
    }
  }

  return ends;
}
