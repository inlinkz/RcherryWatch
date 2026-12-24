import { common } from '@kit.AbilityKit';
import {
  AppSettings,
  ArrowRecord,
  computeSessionStats,
  createDefaultSettings,
  createEmptySession,
  DetectorState,
  formatDrawTime,
  formatDrawTimeShort,
  getScoreOption,
  HandCalibration,
  HeartRateSample,
  HeartRateStatus,
  PendingShot,
  ScoreOption,
  SensorTelemetry,
  SessionRecord
} from '../model/ArcheryModels';
import { ShotDetectorService } from '../services/ShotDetectorService';
import { HeartRateService } from '../services/HeartRateService';
import { StorageService } from '../services/StorageService';
import { HapticService } from '../services/HapticService';
import { TargetScorePicker } from '../components/TargetScorePicker';
import { HistoryView } from '../components/HistoryView';
import { SettingsView } from '../components/SettingsView';
import { ExportView } from '../components/ExportView';

const MAX_HR_SAMPLES_PER_SESSION = 7200;

@Entry
@Component
struct Index {
  @State settings: AppSettings = createDefaultSettings();
  @State currentSession: SessionRecord = createEmptySession(3, 18);
  @State pastSessions: SessionRecord[] = [];
  @State detectorState: DetectorState = DetectorState.IDLE;
  @State liveDrawMs: number = 0;
  @State lastShotMs: number = 0;
  @State trackingActive: boolean = true;
  @State pendingQueue: PendingShot[] = [];
  @State showScorePicker: boolean = false;
  @State exportTargetSession: SessionRecord | null = null;
  @State activePage: number = 0;
  @State telemetry: SensorTelemetry = {
    linearAccel: 0,
    gyroMag: 0,
    pitchDeg: 0,
    peakAccel: 0,
    peakGyro: 0,
    isRaised: false,
    sensorAvailable: false
  };
  @State hrStatus: HeartRateStatus = {
    currentBpm: 0,
    permissionGranted: false,
    sensorActive: false,
    sampleCount: 0
  };
  @State calibrationStatus: string = '';

  private detector: ShotDetectorService = new ShotDetectorService();
  private heartRate: HeartRateService = new HeartRateService();
  private storage: StorageService = StorageService.getInstance();
  private swiperController: SwiperController = new SwiperController();
  private hrAtCurrentDraw: number = 0;
  private abilityContext: common.UIAbilityContext | undefined = undefined;
  private calibrationTimerId: number = -1;

  async aboutToAppear(): Promise<void> {
    const hostContext = this.getUIContext().getHostContext();
    if (hostContext !== undefined) {
      this.abilityContext = hostContext as common.UIAbilityContext;
      await this.storage.init(this.abilityContext);
    }

    this.settings = await this.storage.loadSettings();
    this.currentSession = await this.storage.loadCurrentSession(
      this.settings.arrowsPerEnd,
      this.settings.distanceMeters
    );
    this.pastSessions = await this.storage.loadPastSessions();

    this.heartRate.setCallbacks({
      onStatusChange: (status: HeartRateStatus) => {
        this.hrStatus = status;
      },
      onSampleRecorded: (sample: HeartRateSample) => {
        this.appendHeartRateSample(sample);
      }
    });

    this.detector.configure(
      this.settings.sensitivity,
      this.settings.watchHand,
      this.settings.watchHand === 'BOW_HAND' ? this.settings.bowCalibration : this.settings.stringCalibration
    );
    this.detector.setCallbacks({
      onStateChange: (state: DetectorState, elapsedMs: number) => {
        const previous = this.detectorState;
        this.detectorState = state;
        this.liveDrawMs = elapsedMs;
        if (state === DetectorState.HOLDING && previous !== DetectorState.HOLDING) {
          this.hrAtCurrentDraw = this.heartRate.getCurrentBpm();
          HapticService.onDrawLocked(this.settings.hapticsEnabled);
        }
      },
      onShotDetected: (shot: PendingShot) => {
        this.handleShotCaptured(shot);
      },
      onTelemetry: (t: SensorTelemetry) => {
        this.telemetry = t;
      }
    });

    if (this.trackingActive) {
      this.detector.start();
      if (this.settings.trackHeartRate && this.abilityContext !== undefined) {
        await this.heartRate.requestPermissionAndStart(this.abilityContext);
      }
    }
  }

  aboutToDisappear(): void {
    this.detector.stop();
    this.heartRate.stop();
  }

  private appendHeartRateSample(sample: HeartRateSample): void {
    const existing = this.currentSession.heartRateSeries ? this.currentSession.heartRateSeries : [];
    const nextSeries: HeartRateSample[] = [];
    const startIdx = existing.length >= MAX_HR_SAMPLES_PER_SESSION
      ? existing.length - MAX_HR_SAMPLES_PER_SESSION + 1
      : 0;
    for (let i = startIdx; i < existing.length; i++) {
      nextSeries.push(existing[i]);
    }
    nextSeries.push(sample);

    this.currentSession = {
      id: this.currentSession.id,
      startedAt: this.currentSession.startedAt,
      arrowsPerEnd: this.currentSession.arrowsPerEnd,
      distanceMeters: this.currentSession.distanceMeters,
      arrows: this.currentSession.arrows,
      heartRateSeries: nextSeries
    };
  }

  private handleShotCaptured(shot: PendingShot): void {
    const releaseBpm = shot.hrAtReleaseBpm > 0 ? shot.hrAtReleaseBpm : this.heartRate.getCurrentBpm();
    const drawBpm = shot.hrAtDrawBpm > 0
      ? shot.hrAtDrawBpm
      : (this.hrAtCurrentDraw > 0 ? this.hrAtCurrentDraw : releaseBpm);

    const enriched: PendingShot = {
      drawTimeMs: shot.drawTimeMs,
      peakAccel: shot.peakAccel,
      peakGyro: shot.peakGyro,
      hrAtDrawBpm: drawBpm,
      hrAtReleaseBpm: releaseBpm,
      autoDetected: shot.autoDetected,
      timestamp: shot.timestamp
    };

    this.lastShotMs = enriched.drawTimeMs;
    this.hrAtCurrentDraw = 0;
    HapticService.onShotReleased(this.settings.hapticsEnabled);

    const nextQueue: PendingShot[] = [];
    for (let i = 0; i < this.pendingQueue.length; i++) {
      nextQueue.push(this.pendingQueue[i]);
    }
    nextQueue.push(enriched);
    this.pendingQueue = nextQueue;

    if (this.settings.autoPromptScore) {
      this.showScorePicker = true;
    }
  }

  private getCurrentEndNumber(): number {
    const perEnd = this.currentSession.arrowsPerEnd > 0 ? this.currentSession.arrowsPerEnd : 3;
    return Math.floor(this.currentSession.arrows.length / perEnd) + 1;
  }

  private getNextArrowInEnd(): number {
    const perEnd = this.currentSession.arrowsPerEnd > 0 ? this.currentSession.arrowsPerEnd : 3;
    return (this.currentSession.arrows.length % perEnd) + 1;
  }

  private getCurrentEndArrows(): ArrowRecord[] {
    const perEnd = this.currentSession.arrowsPerEnd > 0 ? this.currentSession.arrowsPerEnd : 3;
    const total = this.currentSession.arrows.length;
    if (total === 0) {
      return [];
    }
    const remainder = total % perEnd;
    const startIdx = remainder === 0 ? total - perEnd : total - remainder;
    const result: ArrowRecord[] = [];
    for (let i = startIdx; i < total; i++) {
      result.push(this.currentSession.arrows[i]);
    }
    return result;
  }

  private async logScoreForPending(option: ScoreOption): Promise<void> {
    const liveBpm = this.heartRate.getCurrentBpm();
    const activeShot: PendingShot = this.pendingQueue.length > 0
      ? this.pendingQueue[0]
      : {
        drawTimeMs: this.lastShotMs,
        peakAccel: 0,
        peakGyro: 0,
        hrAtDrawBpm: liveBpm,
        hrAtReleaseBpm: liveBpm,
        autoDetected: false,
        timestamp: Date.now()
      };

    const nextArrows: ArrowRecord[] = [];
    for (let i = 0; i < this.currentSession.arrows.length; i++) {
      nextArrows.push(this.currentSession.arrows[i]);
    }

    const newArrow: ArrowRecord = {
      id: `arr_${Date.now()}_${nextArrows.length}`,
      endNumber: this.getCurrentEndNumber(),
      arrowInEnd: this.getNextArrowInEnd(),
      drawTimeMs: activeShot.drawTimeMs,
      scoreLabel: option.label,
      scoreValue: option.value,
      isX: option.isX,
      timestamp: activeShot.timestamp,
      peakAccel: activeShot.peakAccel,
      peakGyro: activeShot.peakGyro,
      hrAtDrawBpm: activeShot.hrAtDrawBpm,
      hrAtReleaseBpm: activeShot.hrAtReleaseBpm,
      autoDetected: activeShot.autoDetected
    };
    nextArrows.push(newArrow);

    const updatedSession: SessionRecord = {
      id: this.currentSession.id,
      startedAt: this.currentSession.startedAt,
      arrowsPerEnd: this.currentSession.arrowsPerEnd,
      distanceMeters: this.currentSession.distanceMeters,
      arrows: nextArrows,
      heartRateSeries: this.currentSession.heartRateSeries
    };
    this.currentSession = updatedSession;
    await this.storage.saveCurrentSession(updatedSession);
    HapticService.onScoreLogged(this.settings.hapticsEnabled);

    const remaining: PendingShot[] = [];
    for (let i = 1; i < this.pendingQueue.length; i++) {
      remaining.push(this.pendingQueue[i]);
    }
    this.pendingQueue = remaining;
    if (remaining.length === 0) {
      this.showScorePicker = false;
    }
  }

  private discardPendingShot(): void {
    const remaining: PendingShot[] = [];
    for (let i = 1; i < this.pendingQueue.length; i++) {
      remaining.push(this.pendingQueue[i]);
    }
    this.pendingQueue = remaining;
    if (remaining.length === 0) {
      this.showScorePicker = false;
    }
  }

  private async undoLastArrow(): Promise<void> {
    if (this.currentSession.arrows.length === 0) {
      return;
    }
    const nextArrows: ArrowRecord[] = [];
    for (let i = 0; i < this.currentSession.arrows.length - 1; i++) {
      nextArrows.push(this.currentSession.arrows[i]);
    }
    const updated: SessionRecord = {
      id: this.currentSession.id,
      startedAt: this.currentSession.startedAt,
      arrowsPerEnd: this.currentSession.arrowsPerEnd,
      distanceMeters: this.currentSession.distanceMeters,
      arrows: nextArrows,
      heartRateSeries: this.currentSession.heartRateSeries
    };
    this.currentSession = updated;
    await this.storage.saveCurrentSession(updated);
  }

  private async startNewSession(): Promise<void> {
    if (this.currentSession.arrows.length > 0) {
      this.pastSessions = await this.storage.archiveSession(this.currentSession);
    }
    const fresh = createEmptySession(this.settings.arrowsPerEnd, this.settings.distanceMeters);
    this.currentSession = fresh;
    this.pendingQueue = [];
    this.lastShotMs = 0;
    this.liveDrawMs = 0;
    this.heartRate.resetCounter();
    await this.storage.saveCurrentSession(fresh);
    this.swiperController.changeIndex(0);
  }

  private async updateSettings(next: AppSettings): Promise<void> {
    const hrChanged = next.trackHeartRate !== this.settings.trackHeartRate;
    this.settings = next;
    this.detector.configure(
      next.sensitivity,
      next.watchHand,
      next.watchHand === 'BOW_HAND' ? next.bowCalibration : next.stringCalibration
    );

    if (hrChanged) {
      if (next.trackHeartRate && this.trackingActive && this.abilityContext !== undefined) {
        await this.heartRate.requestPermissionAndStart(this.abilityContext);
      } else if (!next.trackHeartRate) {
        this.heartRate.stop();
      }
    }

    if (this.currentSession.arrows.length === 0) {
      const updatedSession: SessionRecord = {
        id: this.currentSession.id,
        startedAt: this.currentSession.startedAt,
        arrowsPerEnd: next.arrowsPerEnd,
        distanceMeters: next.distanceMeters,
        arrows: [],
        heartRateSeries: this.currentSession.heartRateSeries
      };
      this.currentSession = updatedSession;
      await this.storage.saveCurrentSession(updatedSession);
    }
    await this.storage.saveSettings(next);
  }

  private async toggleTracking(): Promise<void> {
    this.trackingActive = !this.trackingActive;
    if (this.trackingActive) {
      this.detector.start();
      if (this.settings.trackHeartRate && this.abilityContext !== undefined) {
        await this.heartRate.requestPermissionAndStart(this.abilityContext);
      }
    } else {
      this.detector.stop();
      this.heartRate.stop();
      this.detectorState = DetectorState.IDLE;
      this.liveDrawMs = 0;
    }
  }

  private getRingColor(): string {
    if (!this.trackingActive) {
      return '#374151';
    }
    if (this.detectorState === DetectorState.HOLDING) {
      return '#FACC15';
    }
    if (this.detectorState === DetectorState.DRAWING) {
      return '#FB923C';
    }
    if (this.detectorState === DetectorState.RELEASED || this.detectorState === DetectorState.COOLDOWN) {
      return '#22C55E';
    }
    return '#38BDF8';
  }

  private getStatusLabel(): string {
    if (!this.trackingActive) {
      return 'PAUSED';
    }
    if (this.detectorState === DetectorState.HOLDING) {
      return 'AT DRAW';
    }
    if (this.detectorState === DetectorState.DRAWING) {
      return 'DRAWING';
    }
    if (this.detectorState === DetectorState.RELEASED || this.detectorState === DetectorState.COOLDOWN) {
      return 'RELEASED';
    }
    return 'AUTO READY';
  }

  private getRingProgress(): number {
    if (!this.trackingActive) {
      return 0;
    }
    if (this.detectorState === DetectorState.HOLDING) {
      return Math.min(100, Math.round((this.liveDrawMs / 6000.0) * 100));
    }
    if (this.detectorState === DetectorState.DRAWING) {
      return 50;
    }
    return 100;
  }

  private cancelCalibrationTimer(): void {
    if (this.calibrationTimerId !== -1) {
      clearTimeout(this.calibrationTimerId);
      this.calibrationTimerId = -1;
    }
  }

  private calibrateRest(): void {
    this.cancelCalibrationTimer();
    this.calibrationStatus = 'Hold rest...';
    this.calibrationTimerId = setTimeout(() => {
      const vec = this.detector.getCurrentGravityUnitVector();
      if (vec === null) {
        this.calibrationStatus = 'Sensor unavailable';
        return;
      }
      const isBow = this.settings.watchHand === 'BOW_HAND';
      const existing = isBow ? this.settings.bowCalibration : this.settings.stringCalibration;
      const updatedCal: HandCalibration = {
        rest: vec,
        anchor: existing?.anchor
      };
      const next: AppSettings = {
        arrowsPerEnd: this.settings.arrowsPerEnd,
        distanceMeters: this.settings.distanceMeters,
        archerName: this.settings.archerName,
        watchHand: this.settings.watchHand,
        sensitivity: this.settings.sensitivity,
        autoPromptScore: this.settings.autoPromptScore,
        hapticsEnabled: this.settings.hapticsEnabled,
        trackHeartRate: this.settings.trackHeartRate,
        keepScreenOn: this.settings.keepScreenOn,
        bowCalibration: isBow ? updatedCal : this.settings.bowCalibration,
        stringCalibration: isBow ? this.settings.stringCalibration : updatedCal
      };
      this.updateSettings(next);
      HapticService.onDrawLocked(this.settings.hapticsEnabled);
      this.calibrationStatus = 'Rest saved';
    }, 700);
  }

  private calibrateAnchorWithCountdown(): void {
    this.cancelCalibrationTimer();
    let remaining = 3;
    const tick = (): void => {
      if (remaining > 0) {
        this.calibrationStatus = `Raise bow... ${remaining}`;
        remaining -= 1;
        this.calibrationTimerId = setTimeout(tick, 1000);
        return;
      }
      this.calibrationStatus = 'Hold anchor...';
      HapticService.onDrawLocked(this.settings.hapticsEnabled);
      this.calibrationTimerId = setTimeout(() => {
        const vec = this.detector.getCurrentGravityUnitVector();
        if (vec === null) {
          this.calibrationStatus = 'Sensor unavailable';
          return;
        }
        const isBow = this.settings.watchHand === 'BOW_HAND';
        const existing = isBow ? this.settings.bowCalibration : this.settings.stringCalibration;
        const updatedCal: HandCalibration = {
          rest: existing?.rest,
          anchor: vec
        };
        const next: AppSettings = {
          arrowsPerEnd: this.settings.arrowsPerEnd,
          distanceMeters: this.settings.distanceMeters,
          archerName: this.settings.archerName,
          watchHand: this.settings.watchHand,
          sensitivity: this.settings.sensitivity,
          autoPromptScore: this.settings.autoPromptScore,
          hapticsEnabled: this.settings.hapticsEnabled,
          trackHeartRate: this.settings.trackHeartRate,
          keepScreenOn: this.settings.keepScreenOn,
          bowCalibration: isBow ? updatedCal : this.settings.bowCalibration,
          stringCalibration: isBow ? this.settings.stringCalibration : updatedCal
        };
        this.updateSettings(next);
        HapticService.onShotReleased(this.settings.hapticsEnabled);
        this.calibrationStatus = 'Anchor saved';
      }, 500);
    };
    tick();
  }

  private clearCalibration(): void {
    this.cancelCalibrationTimer();
    const isBow = this.settings.watchHand === 'BOW_HAND';
    const next: AppSettings = {
      arrowsPerEnd: this.settings.arrowsPerEnd,
      distanceMeters: this.settings.distanceMeters,
      archerName: this.settings.archerName,
      watchHand: this.settings.watchHand,
      sensitivity: this.settings.sensitivity,
      autoPromptScore: this.settings.autoPromptScore,
      hapticsEnabled: this.settings.hapticsEnabled,
      trackHeartRate: this.settings.trackHeartRate,
      keepScreenOn: this.settings.keepScreenOn,
      bowCalibration: isBow ? undefined : this.settings.bowCalibration,
      stringCalibration: isBow ? this.settings.stringCalibration : undefined
    };
    this.updateSettings(next);
    this.calibrationStatus = 'Reset to default';
  }

  @Builder
  ShootDashboard() {
    Stack({ alignContent: Alignment.Center }) {
      // Outer circular status ring tailored for Huawei Watch 5 circular display
      Progress({ value: this.getRingProgress(), total: 100, type: ProgressType.Ring })
        .width('96%')
        .height('96%')
        .color(this.getRingColor())
        .backgroundColor('#18181B')
        .style({ strokeWidth: 4 })

      Column({ space: 2 }) {
        // Status + Live Heart Rate pill
        Row({ space: 6 }) {
          Row({ space: 4 }) {
            Circle({ width: 5, height: 5 })
              .fill(this.getRingColor())
            Text(this.getStatusLabel())
              .fontSize(9)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.getRingColor())
              .letterSpacing(0.6)
          }

          if (this.settings.trackHeartRate) {
            Text(this.hrStatus.currentBpm > 0 ? `♥ ${this.hrStatus.currentBpm}` : '♥ --')
              .fontSize(10)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FB7185')
          }
        }
        .alignItems(VerticalAlign.Center)

        // Primary Draw -> Release Stopwatch
        Text(
          this.detectorState === DetectorState.HOLDING
            ? formatDrawTime(this.liveDrawMs)
            : formatDrawTime(this.lastShotMs)
        )
          .fontSize(30)
          .lineHeight(34)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.detectorState === DetectorState.HOLDING ? '#FACC15' : '#FFFFFF')

        Text(
          this.detectorState === DetectorState.HOLDING
            ? 'Holding at anchor...'
            : (this.lastShotMs > 0 ? 'Last draw → release' : 'Raise bow & draw')
        )
          .fontSize(9)
          .fontColor('#9CA3AF')

        // Current End arrow badges
        Row({ space: 4 }) {
          ForEach(this.getCurrentEndArrows(), (arr: ArrowRecord) => {
            Text(arr.scoreLabel)
              .fontSize(10)
              .fontWeight(FontWeight.Bold)
              .fontColor(getScoreOption(arr.scoreLabel).textColor)
              .width(20)
              .height(20)
              .textAlign(TextAlign.Center)
              .borderRadius(10)
              .backgroundColor(getScoreOption(arr.scoreLabel).bgColor)
          }, (arr: ArrowRecord) => arr.id)

          if (this.getCurrentEndArrows().length === 0) {
            Text(`End ${this.getCurrentEndNumber()} · 0/${this.currentSession.arrowsPerEnd}`)
              .fontSize(10)
              .fontColor('#6B7280')
          }
        }
        .height(21)
        .alignItems(VerticalAlign.Center)

        // Running round score + average draw time
        Row({ space: 8 }) {
          Text(`Score ${computeSessionStats(this.currentSession).totalScore}`)
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor('#E5E7EB')

          Text(`Avg ${formatDrawTimeShort(computeSessionStats(this.currentSession).avgDrawTimeMs)}`)
            .fontSize(11)
            .fontColor('#38BDF8')
        }

        // Bottom controls
        Row({ space: 6 }) {
          Button(this.trackingActive ? 'Pause' : 'Arm')
            .height(24)
            .fontSize(10)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
            .backgroundColor(this.trackingActive ? '#27272A' : '#16A34A')
            .borderRadius(12)
            .padding({ left: 9, right: 9, top: 0, bottom: 0 })
            .onClick(() => {
              this.toggleTracking();
            })

          Button(this.pendingQueue.length > 0 ? `Score (${this.pendingQueue.length})` : '+ Score')
            .height(24)
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor('#000000')
            .backgroundColor('#FACC15')
            .borderRadius(12)
            .padding({ left: 9, right: 9, top: 0, bottom: 0 })
            .onClick(() => {
              this.showScorePicker = true;
            })
        }
        .margin({ top: 2 })
        .justifyContent(FlexAlign.Center)
      }
      .width('84%')
      .padding({ bottom: 8 })
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#000000')
  }

  build() {
    Stack() {
      Swiper(this.swiperController) {
        this.ShootDashboard()

        HistoryView({
          currentSession: this.currentSession,
          pastSessions: this.pastSessions,
          onUndoLastArrow: () => {
            this.undoLastArrow();
          },
          onStartNewSession: () => {
            this.startNewSession();
          },
          onExportSession: (session: SessionRecord) => {
            this.exportTargetSession = session;
          }
        })

        SettingsView({
          settings: this.settings,
          telemetry: this.telemetry,
          hrStatus: this.hrStatus,
          calibrationStatus: this.calibrationStatus,
          onUpdateSettings: (next: AppSettings) => {
            this.updateSettings(next);
          },
          onSimulateShot: () => {
            const simDrawHr = 75;
            const simReleaseHr = 72;
            this.heartRate.injectSimulatedSample(simDrawHr);
            this.heartRate.injectSimulatedSample(simReleaseHr);
            this.detector.simulateShot(3280, simDrawHr, simReleaseHr);
          },
          onResetPeaks: () => {
            this.detector.resetPeaks();
          },
          onExportNow: () => {
            this.exportTargetSession = this.currentSession;
          },
          onCalibrateRest: () => {
            this.calibrateRest();
          },
          onCalibrateAnchor: () => {
            this.calibrateAnchorWithCountdown();
          },
          onClearCalibration: () => {
            this.clearCalibration();
          }
        })
      }
      .index(this.activePage)
      .loop(false)
      .indicator(
        Indicator.dot()
          .bottom(6)
          .selectedColor('#FACC15')
          .color('#4B5563')
          .itemWidth(4)
          .itemHeight(4)
          .selectedItemWidth(7)
          .selectedItemHeight(4)
      )
      .onChange((index: number) => {
        this.activePage = index;
      })
      .width('100%')
      .height('100%')

      if (this.showScorePicker) {
        TargetScorePicker({
          pendingShot: this.pendingQueue.length > 0
            ? this.pendingQueue[0]
            : {
              drawTimeMs: this.lastShotMs,
              peakAccel: 0,
              peakGyro: 0,
              hrAtDrawBpm: this.heartRate.getCurrentBpm(),
              hrAtReleaseBpm: this.heartRate.getCurrentBpm(),
              autoDetected: false,
              timestamp: Date.now()
            },
          endNumber: this.getCurrentEndNumber(),
          arrowInEnd: this.getNextArrowInEnd(),
          arrowsPerEnd: this.currentSession.arrowsPerEnd,
          onSelectScore: (option: ScoreOption) => {
            this.logScoreForPending(option);
          },
          onDiscard: () => {
            this.discardPendingShot();
          }
        })
      }

      if (this.exportTargetSession !== null) {
        ExportView({
          session: this.exportTargetSession,
          archerName: this.settings.archerName,
          onClose: () => {
            this.exportTargetSession = null;
          }
        })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#000000')
  }
}
