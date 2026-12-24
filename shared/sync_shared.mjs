#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const rootDir = path.resolve(__dirname, '..');
const specPath = path.join(__dirname, 'shot_detector_spec.json');
const vectorsPath = path.join(__dirname, 'test_vectors', 'shot_detector_vectors.json');

const swiftOutPath = path.join(rootDir, 'Apple Watch', 'ArcheryTimerWatch', 'Core', 'ShotDetectorConfig.generated.swift');
const etsOutPath = path.join(rootDir, 'huawei', 'entry', 'src', 'main', 'ets', 'services', 'ShotDetectorConfig.generated.ets');

const spec = JSON.parse(fs.readFileSync(specPath, 'utf8'));
const vectors = JSON.parse(fs.readFileSync(vectorsPath, 'utf8'));

function generateSwift(s) {
  return `// AUTO-GENERATED FROM RcherryWatch/shared/shot_detector_spec.json — DO NOT EDIT MANUALLY.
// Run: node RcherryWatch/shared/sync_shared.mjs

import Foundation

public struct DetectorThresholds: Sendable {
    public let holdAccelMax: Double
    public let holdGyroMax: Double
    public let releaseAccelMin: Double
    public let releaseGyroMin: Double
    public let releaseCombinedAccel: Double
    public let releaseCombinedGyro: Double
}

public enum ShotDetectorConfig {
    public static let specVersion: Int = ${s.version}
    public static let sampleIntervalMs: Int64 = ${s.sampleIntervalMs}
    public static let gravityAlpha: Double = ${s.gravityAlpha}
    public static let minHoldToLockMs: Int64 = ${s.minHoldToLockMs}
    public static let minValidShotMs: Int64 = ${s.minValidShotMs}
    public static let maxHoldTimeoutMs: Int64 = ${s.maxHoldTimeoutMs}
    public static let cooldownMs: Int64 = ${s.cooldownMs}
    public static let abortLowerDurationMs: Int64 = ${s.abortLowerDurationMs}
    public static let uiEmitIntervalMs: Int64 = ${s.uiEmitIntervalMs}

    public static let drawMotionWindowMs: Int64 = ${s.drawMotionWindowMs}
    public static let minDrawMotionAngleDeg: Double = ${s.minDrawMotionAngleDeg}
    public static let minDrawMotionAccel: Double = ${s.minDrawMotionAccel}
    public static let minDrawMotionGyro: Double = ${s.minDrawMotionGyro}

    public static let calibratedAnchorMaxAngleDeg: Double = ${s.calibratedAnchorMaxAngleDeg}
    public static let calibratedAnchorExitAngleDeg: Double = ${s.calibratedAnchorExitAngleDeg}

    public static let uncalibratedMaxFlatGzRatio: Double = ${s.uncalibrated.maxFlatGzRatio}
    public static let uncalibratedMaxHangingGxRatio: Double = ${s.uncalibrated.maxHangingGxRatio}

    public static let stringHandBoost: Double = ${s.stringHandBoost}

    public static func thresholds(sensitivity: SensitivityLevel, watchHand: WatchHand) -> DetectorThresholds {
        let handBoost: Double = watchHand == .STRING_HAND ? stringHandBoost : 1.0
        switch sensitivity {
        case .LOW:
            return DetectorThresholds(
                holdAccelMax: ${s.thresholds.LOW.holdAccelMax},
                holdGyroMax: ${s.thresholds.LOW.holdGyroMax},
                releaseAccelMin: ${s.thresholds.LOW.releaseAccelMin} * handBoost,
                releaseGyroMin: ${s.thresholds.LOW.releaseGyroMin} * handBoost,
                releaseCombinedAccel: ${s.thresholds.LOW.releaseCombinedAccel} * handBoost,
                releaseCombinedGyro: ${s.thresholds.LOW.releaseCombinedGyro} * handBoost
            )
        case .HIGH:
            return DetectorThresholds(
                holdAccelMax: ${s.thresholds.HIGH.holdAccelMax},
                holdGyroMax: ${s.thresholds.HIGH.holdGyroMax},
                releaseAccelMin: ${s.thresholds.HIGH.releaseAccelMin} * handBoost,
                releaseGyroMin: ${s.thresholds.HIGH.releaseGyroMin} * handBoost,
                releaseCombinedAccel: ${s.thresholds.HIGH.releaseCombinedAccel} * handBoost,
                releaseCombinedGyro: ${s.thresholds.HIGH.releaseCombinedGyro} * handBoost
            )
        case .MEDIUM:
            return DetectorThresholds(
                holdAccelMax: ${s.thresholds.MEDIUM.holdAccelMax},
                holdGyroMax: ${s.thresholds.MEDIUM.holdGyroMax},
                releaseAccelMin: ${s.thresholds.MEDIUM.releaseAccelMin} * handBoost,
                releaseGyroMin: ${s.thresholds.MEDIUM.releaseGyroMin} * handBoost,
                releaseCombinedAccel: ${s.thresholds.MEDIUM.releaseCombinedAccel} * handBoost,
                releaseCombinedGyro: ${s.thresholds.MEDIUM.releaseCombinedGyro} * handBoost
            )
        }
    }
}
`;
}

function generateEts(s) {
  return `// AUTO-GENERATED FROM RcherryWatch/shared/shot_detector_spec.json — DO NOT EDIT MANUALLY.
// Run: node RcherryWatch/shared/sync_shared.mjs

import { SensitivityLevel, WatchHand } from '../model/ArcheryModels';

export interface DetectorThresholds {
  holdAccelMax: number;
  holdGyroMax: number;
  releaseAccelMin: number;
  releaseGyroMin: number;
  releaseCombinedAccel: number;
  releaseCombinedGyro: number;
}

export const SPEC_VERSION = ${s.version};
export const SAMPLE_INTERVAL_MS = ${s.sampleIntervalMs};
export const GRAVITY_ALPHA = ${s.gravityAlpha};
export const MIN_HOLD_TO_LOCK_MS = ${s.minHoldToLockMs};
export const MIN_VALID_SHOT_MS = ${s.minValidShotMs};
export const MAX_HOLD_TIMEOUT_MS = ${s.maxHoldTimeoutMs};
export const COOLDOWN_MS = ${s.cooldownMs};
export const ABORT_LOWER_DURATION_MS = ${s.abortLowerDurationMs};
export const UI_EMIT_INTERVAL_MS = ${s.uiEmitIntervalMs};

export const DRAW_MOTION_WINDOW_MS = ${s.drawMotionWindowMs};
export const MIN_DRAW_MOTION_ANGLE_DEG = ${s.minDrawMotionAngleDeg};
export const MIN_DRAW_MOTION_ACCEL = ${s.minDrawMotionAccel};
export const MIN_DRAW_MOTION_GYRO = ${s.minDrawMotionGyro};

export const CALIBRATED_ANCHOR_MAX_ANGLE_DEG = ${s.calibratedAnchorMaxAngleDeg};
export const CALIBRATED_ANCHOR_EXIT_ANGLE_DEG = ${s.calibratedAnchorExitAngleDeg};

export const UNCALIBRATED_MAX_FLAT_GZ_RATIO = ${s.uncalibrated.maxFlatGzRatio};
export const UNCALIBRATED_MAX_HANGING_GX_RATIO = ${s.uncalibrated.maxHangingGxRatio};

export const STRING_HAND_BOOST = ${s.stringHandBoost};

export function getDetectorThresholds(
  sensitivity: SensitivityLevel,
  watchHand: WatchHand
): DetectorThresholds {
  const handBoost = watchHand === WatchHand.STRING_HAND ? STRING_HAND_BOOST : 1.0;

  if (sensitivity === SensitivityLevel.HIGH) {
    return {
      holdAccelMax: ${s.thresholds.HIGH.holdAccelMax},
      holdGyroMax: ${s.thresholds.HIGH.holdGyroMax},
      releaseAccelMin: ${s.thresholds.HIGH.releaseAccelMin} * handBoost,
      releaseGyroMin: ${s.thresholds.HIGH.releaseGyroMin} * handBoost,
      releaseCombinedAccel: ${s.thresholds.HIGH.releaseCombinedAccel} * handBoost,
      releaseCombinedGyro: ${s.thresholds.HIGH.releaseCombinedGyro} * handBoost
    };
  }
  if (sensitivity === SensitivityLevel.LOW) {
    return {
      holdAccelMax: ${s.thresholds.LOW.holdAccelMax},
      holdGyroMax: ${s.thresholds.LOW.holdGyroMax},
      releaseAccelMin: ${s.thresholds.LOW.releaseAccelMin} * handBoost,
      releaseGyroMin: ${s.thresholds.LOW.releaseGyroMin} * handBoost,
      releaseCombinedAccel: ${s.thresholds.LOW.releaseCombinedAccel} * handBoost,
      releaseCombinedGyro: ${s.thresholds.LOW.releaseCombinedGyro} * handBoost
    };
  }
  return {
    holdAccelMax: ${s.thresholds.MEDIUM.holdAccelMax},
    holdGyroMax: ${s.thresholds.MEDIUM.holdGyroMax},
    releaseAccelMin: ${s.thresholds.MEDIUM.releaseAccelMin} * handBoost,
    releaseGyroMin: ${s.thresholds.MEDIUM.releaseGyroMin} * handBoost,
    releaseCombinedAccel: ${s.thresholds.MEDIUM.releaseCombinedAccel} * handBoost,
    releaseCombinedGyro: ${s.thresholds.MEDIUM.releaseCombinedGyro} * handBoost
  };
}
`;
}

// Reference state machine matching both Swift and ArkTS implementations
function normalizeVec(x, y, z) {
  const n = Math.sqrt(x * x + y * y + z * z);
  if (n < 1e-6) return { x: 0, y: 0, z: 1 };
  return { x: x / n, y: y / n, z: z / n };
}

function angleDegBetween(a, b) {
  const dot = Math.max(-1, Math.min(1, a.x * b.x + a.y * b.y + a.z * b.z));
  return Math.acos(dot) * (180 / Math.PI);
}

class ReferenceDetector {
  constructor(specObj) {
    this.s = specObj;
    this.state = 'IDLE';
    this.sensitivity = 'MEDIUM';
    this.watchHand = 'BOW_HAND';
    this.calibration = null;
    this.gx = 0; this.gy = 0; this.gz = 9.81;
    this.gravityInitialized = false;
    this.latestGyroMag = 0;
    this.steadyStartMs = 0;
    this.drawStartMs = 0;
    this.loweredStartMs = 0;
    this.cooldownEndMs = 0;
    this.lastDrawMotionMs = 0;
    this.baselineUnitG = null;
    this.statesSeen = new Set(['IDLE']);
    this.shots = [];
  }

  thresholds() {
    const handBoost = this.watchHand === 'STRING_HAND' ? this.s.stringHandBoost : 1.0;
    const base = this.s.thresholds[this.sensitivity];
    return {
      holdAccelMax: base.holdAccelMax,
      holdGyroMax: base.holdGyroMax,
      releaseAccelMin: base.releaseAccelMin * handBoost,
      releaseGyroMin: base.releaseGyroMin * handBoost,
      releaseCombinedAccel: base.releaseCombinedAccel * handBoost,
      releaseCombinedGyro: base.releaseCombinedGyro * handBoost
    };
  }

  isInAnchorZone(unitG, currentlyHolding) {
    if (this.calibration && this.calibration.anchor) {
      const anchor = normalizeVec(this.calibration.anchor.x, this.calibration.anchor.y, this.calibration.anchor.z);
      const angleToAnchor = angleDegBetween(unitG, anchor);
      const maxDeg = currentlyHolding ? this.s.calibratedAnchorExitAngleDeg : this.s.calibratedAnchorMaxAngleDeg;
      if (angleToAnchor > maxDeg) return false;
      if (this.calibration.rest) {
        const rest = normalizeVec(this.calibration.rest.x, this.calibration.rest.y, this.calibration.rest.z);
        const angleToRest = angleDegBetween(unitG, rest);
        if (angleToAnchor >= angleToRest) return false;
      }
      return true;
    }

    const absGx = Math.abs(unitG.x);
    const absGz = Math.abs(unitG.z);
    if (absGx > this.s.uncalibrated.maxHangingGxRatio) return false;
    if (absGz > this.s.uncalibrated.maxFlatGzRatio) return false;
    return true;
  }

  step(ax, ay, az, rx, ry, rz, nowMs) {
    this.latestGyroMag = Math.sqrt(rx * rx + ry * ry + rz * rz);
    if (!this.gravityInitialized) {
      this.gx = ax; this.gy = ay; this.gz = az;
      this.gravityInitialized = true;
      this.baselineUnitG = normalizeVec(ax, ay, az);
      return;
    }

    const a = this.s.gravityAlpha;
    this.gx = a * this.gx + (1 - a) * ax;
    this.gy = a * this.gy + (1 - a) * ay;
    this.gz = a * this.gz + (1 - a) * az;

    const lx = ax - this.gx;
    const ly = ay - this.gy;
    const lz = az - this.gz;
    const linAccel = Math.sqrt(lx * lx + ly * ly + lz * lz);
    const unitG = normalizeVec(this.gx, this.gy, this.gz);
    const t = this.thresholds();

    // Track recent draw/raise motion relative to resting baseline
    if (this.baselineUnitG === null) {
      this.baselineUnitG = unitG;
    }
    const angleFromBaseline = angleDegBetween(unitG, this.baselineUnitG);
    if (
      angleFromBaseline >= this.s.minDrawMotionAngleDeg ||
      linAccel >= this.s.minDrawMotionAccel ||
      this.latestGyroMag >= this.s.minDrawMotionGyro
    ) {
      this.lastDrawMotionMs = nowMs;
    }

    if (this.state === 'COOLDOWN' || this.state === 'RELEASED') {
      if (nowMs >= this.cooldownEndMs) {
        this.state = 'IDLE';
        this.steadyStartMs = 0;
        this.drawStartMs = 0;
        this.loweredStartMs = 0;
        this.baselineUnitG = unitG;
        this.lastDrawMotionMs = 0;
        this.statesSeen.add('IDLE');
      }
      return;
    }

    const inAnchor = this.isInAnchorZone(unitG, this.state === 'HOLDING');
    const hasRecentDrawMotion = this.lastDrawMotionMs > 0 && (nowMs - this.lastDrawMotionMs) <= this.s.drawMotionWindowMs;
    const isSteady = linAccel <= t.holdAccelMax && this.latestGyroMag <= t.holdGyroMax;

    if (this.state === 'IDLE') {
      if (hasRecentDrawMotion && inAnchor) {
        this.state = 'DRAWING';
        this.steadyStartMs = isSteady ? nowMs : 0;
        this.statesSeen.add('DRAWING');
      } else if (!inAnchor && isSteady) {
        // Slowly refresh resting baseline while stationary outside anchor
        this.baselineUnitG = unitG;
      }
      return;
    }

    if (this.state === 'DRAWING') {
      if (!inAnchor) {
        if (!hasRecentDrawMotion) {
          this.state = 'IDLE';
          this.steadyStartMs = 0;
        }
        return;
      }
      if (isSteady) {
        if (this.steadyStartMs === 0) {
          this.steadyStartMs = nowMs;
        } else if (nowMs - this.steadyStartMs >= this.s.minHoldToLockMs) {
          this.state = 'HOLDING';
          this.drawStartMs = this.steadyStartMs;
          this.loweredStartMs = 0;
          this.statesSeen.add('HOLDING');
        }
      } else {
        this.steadyStartMs = 0;
      }
      return;
    }

    if (this.state === 'HOLDING') {
      const elapsedMs = nowMs - this.drawStartMs;
      if (elapsedMs > this.s.maxHoldTimeoutMs) {
        this.state = 'IDLE';
        this.steadyStartMs = 0;
        this.drawStartMs = 0;
        this.loweredStartMs = 0;
        this.baselineUnitG = unitG;
        this.lastDrawMotionMs = 0;
        return;
      }

      const strongAccel = linAccel >= t.releaseAccelMin;
      const strongGyro = this.latestGyroMag >= t.releaseGyroMin;
      const combined = linAccel >= t.releaseCombinedAccel && this.latestGyroMag >= t.releaseCombinedGyro;

      if (elapsedMs >= this.s.minValidShotMs && (strongAccel || strongGyro || combined)) {
        this.shots.push({ drawTimeMs: elapsedMs });
        this.state = 'COOLDOWN';
        this.cooldownEndMs = nowMs + this.s.cooldownMs;
        this.steadyStartMs = 0;
        this.loweredStartMs = 0;
        this.statesSeen.add('RELEASED');
        this.statesSeen.add('COOLDOWN');
        return;
      }

      if (!inAnchor) {
        if (this.loweredStartMs === 0) {
          this.loweredStartMs = nowMs;
        } else if (nowMs - this.loweredStartMs >= this.s.abortLowerDurationMs) {
          this.state = 'IDLE';
          this.steadyStartMs = 0;
          this.drawStartMs = 0;
          this.loweredStartMs = 0;
          this.baselineUnitG = unitG;
          this.lastDrawMotionMs = 0;
        }
      } else {
        this.loweredStartMs = 0;
      }
    }
  }
}

function runVectors() {
  let failures = 0;
  for (const sc of vectors.scenarios) {
    const det = new ReferenceDetector(spec);
    det.sensitivity = sc.sensitivity;
    det.watchHand = sc.watchHand;
    det.calibration = sc.calibration;

    let t = 1000;
    for (const st of sc.steps) {
      for (let i = 0; i < st.repeat; i++) {
        t += st.dtMs;
        det.step(st.ax, st.ay, st.az, st.gx, st.gy, st.gz, t);
      }
    }

    const errs = [];
    if (sc.expect.finalState && det.state !== sc.expect.finalState) {
      errs.push(`finalState=${det.state}, expected=${sc.expect.finalState}`);
    }
    if (typeof sc.expect.shotCount === 'number' && det.shots.length !== sc.expect.shotCount) {
      errs.push(`shotCount=${det.shots.length}, expected=${sc.expect.shotCount}`);
    }
    for (const s of (sc.expect.mustReachStates || [])) {
      if (!det.statesSeen.has(s)) errs.push(`missing state ${s}`);
    }
    for (const s of (sc.expect.neverStates || [])) {
      if (det.statesSeen.has(s)) errs.push(`forbidden state ${s}`);
    }
    if (sc.expect.minDrawTimeMs && (det.shots[0]?.drawTimeMs ?? 0) < sc.expect.minDrawTimeMs) {
      errs.push(`drawTimeMs=${det.shots[0]?.drawTimeMs} < ${sc.expect.minDrawTimeMs}`);
    }

    if (errs.length > 0) {
      failures++;
      console.error(`FAIL [${sc.name}]: ${errs.join('; ')}`);
    } else {
      console.log(`PASS [${sc.name}]`);
    }
  }
  return failures;
}

const checkOnly = process.argv.includes('--check');
const swiftContent = generateSwift(spec);
const etsContent = generateEts(spec);

if (checkOnly) {
  const existingSwift = fs.existsSync(swiftOutPath) ? fs.readFileSync(swiftOutPath, 'utf8') : '';
  const existingEts = fs.existsSync(etsOutPath) ? fs.readFileSync(etsOutPath, 'utf8') : '';
  if (existingSwift !== swiftContent || existingEts !== etsContent) {
    console.error('Generated config files are out of sync with shared/shot_detector_spec.json!');
    process.exit(1);
  }
} else {
  fs.writeFileSync(swiftOutPath, swiftContent, 'utf8');
  fs.writeFileSync(etsOutPath, etsContent, 'utf8');
  console.log('Generated:', path.relative(rootDir, swiftOutPath));
  console.log('Generated:', path.relative(rootDir, etsOutPath));
}

const failures = runVectors();
if (failures > 0) {
  process.exit(1);
}
