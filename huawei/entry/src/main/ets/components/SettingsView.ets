import {
  AppSettings,
  HeartRateStatus,
  SensitivityLevel,
  SensorTelemetry,
  WatchHand
} from '../model/ArcheryModels';

@Component
export struct SettingsView {
  @Prop settings: AppSettings;
  @Prop telemetry: SensorTelemetry;
  @Prop hrStatus: HeartRateStatus;
  @Prop calibrationStatus: string = '';
  onUpdateSettings: (next: AppSettings) => void = () => {};
  onSimulateShot: () => void = () => {};
  onResetPeaks: () => void = () => {};
  onExportNow: () => void = () => {};
  onCalibrateRest: () => void = () => {};
  onCalibrateAnchor: () => void = () => {};
  onClearCalibration: () => void = () => {};

  private cloneWith(
    arrowsPerEnd: number,
    distanceMeters: number,
    watchHand: WatchHand,
    sensitivity: SensitivityLevel,
    autoPromptScore: boolean,
    hapticsEnabled: boolean,
    trackHeartRate: boolean,
    keepScreenOn: boolean
  ): AppSettings {
    const updated: AppSettings = {
      arrowsPerEnd: arrowsPerEnd,
      distanceMeters: distanceMeters,
      archerName: this.settings.archerName,
      watchHand: watchHand,
      sensitivity: sensitivity,
      autoPromptScore: autoPromptScore,
      hapticsEnabled: hapticsEnabled,
      trackHeartRate: trackHeartRate,
      keepScreenOn: keepScreenOn,
      bowCalibration: this.settings.bowCalibration,
      stringCalibration: this.settings.stringCalibration
    };
    return updated;
  }

  private cycleSensitivity(): SensitivityLevel {
    if (this.settings.sensitivity === SensitivityLevel.LOW) {
      return SensitivityLevel.MEDIUM;
    }
    if (this.settings.sensitivity === SensitivityLevel.MEDIUM) {
      return SensitivityLevel.HIGH;
    }
    return SensitivityLevel.LOW;
  }

  private cycleDistance(): number {
    if (this.settings.distanceMeters === 18) {
      return 30;
    }
    if (this.settings.distanceMeters === 30) {
      return 50;
    }
    if (this.settings.distanceMeters === 50) {
      return 70;
    }
    return 18;
  }

  build() {
    Scroll() {
      Column({ space: 8 }) {
        Text('SETUP & SENSORS')
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor('#9CA3AF')
          .letterSpacing(1.0)
          .margin({ top: 14 })

        // Arrows per end (3 indoor / 6 outdoor)
        Row() {
          Text('Arrows / End')
            .fontSize(12)
            .fontColor('#E5E7EB')
          Blank()
          Button(`${this.settings.arrowsPerEnd}`)
            .height(28)
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor('#000000')
            .backgroundColor('#FACC15')
            .borderRadius(14)
            .padding({ left: 14, right: 14 })
            .onClick(() => {
              const nextArrows = this.settings.arrowsPerEnd === 3 ? 6 : 3;
              this.onUpdateSettings(this.cloneWith(
                nextArrows,
                this.settings.distanceMeters,
                this.settings.watchHand,
                this.settings.sensitivity,
                this.settings.autoPromptScore,
                this.settings.hapticsEnabled,
                this.settings.trackHeartRate,
                this.settings.keepScreenOn
              ));
            })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 8, bottom: 8 })
        .borderRadius(12)
        .backgroundColor('#18181B')

        // Target distance (saved in OADF scorecard metadata)
        Row() {
          Text('Distance')
            .fontSize(12)
            .fontColor('#E5E7EB')
          Blank()
          Button(`${this.settings.distanceMeters}m`)
            .height(28)
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor('#7C3AED')
            .borderRadius(14)
            .padding({ left: 12, right: 12 })
            .onClick(() => {
              this.onUpdateSettings(this.cloneWith(
                this.settings.arrowsPerEnd,
                this.cycleDistance(),
                this.settings.watchHand,
                this.settings.sensitivity,
                this.settings.autoPromptScore,
                this.settings.hapticsEnabled,
                this.settings.trackHeartRate,
                this.settings.keepScreenOn
              ));
            })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 8, bottom: 8 })
        .borderRadius(12)
        .backgroundColor('#18181B')

        // Watch Hand
        Row() {
          Text('Watch Wrist')
            .fontSize(12)
            .fontColor('#E5E7EB')
          Blank()
          Button(this.settings.watchHand === WatchHand.BOW_HAND ? 'Bow' : 'String')
            .height(28)
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor('#2563EB')
            .borderRadius(14)
            .padding({ left: 12, right: 12 })
            .onClick(() => {
              const nextHand = this.settings.watchHand === WatchHand.BOW_HAND
                ? WatchHand.STRING_HAND
                : WatchHand.BOW_HAND;
              this.onUpdateSettings(this.cloneWith(
                this.settings.arrowsPerEnd,
                this.settings.distanceMeters,
                nextHand,
                this.settings.sensitivity,
                this.settings.autoPromptScore,
                this.settings.hapticsEnabled,
                this.settings.trackHeartRate,
                this.settings.keepScreenOn
              ));
            })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 8, bottom: 8 })
        .borderRadius(12)
        .backgroundColor('#18181B')

        // Release Sensitivity
        Row() {
          Text('Release Sens.')
            .fontSize(12)
            .fontColor('#E5E7EB')
          Blank()
          Button(this.settings.sensitivity)
            .height(28)
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor('#16A34A')
            .borderRadius(14)
            .padding({ left: 10, right: 10 })
            .onClick(() => {
              this.onUpdateSettings(this.cloneWith(
                this.settings.arrowsPerEnd,
                this.settings.distanceMeters,
                this.settings.watchHand,
                this.cycleSensitivity(),
                this.settings.autoPromptScore,
                this.settings.hapticsEnabled,
                this.settings.trackHeartRate,
                this.settings.keepScreenOn
              ));
            })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 8, bottom: 8 })
        .borderRadius(12)
        .backgroundColor('#18181B')

        // Heart Rate Tracking toggle
        Row() {
          Text('Heart Rate ♥')
            .fontSize(12)
            .fontColor('#E5E7EB')
          Blank()
          Toggle({ type: ToggleType.Switch, isOn: this.settings.trackHeartRate })
            .selectedColor('#FB7185')
            .onChange((isOn: boolean) => {
              this.onUpdateSettings(this.cloneWith(
                this.settings.arrowsPerEnd,
                this.settings.distanceMeters,
                this.settings.watchHand,
                this.settings.sensitivity,
                this.settings.autoPromptScore,
                this.settings.hapticsEnabled,
                isOn,
                this.settings.keepScreenOn
              ));
            })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .borderRadius(12)
        .backgroundColor('#18181B')

        // Auto score popup
        Row() {
          Text('Auto Score Pad')
            .fontSize(12)
            .fontColor('#E5E7EB')
          Blank()
          Toggle({ type: ToggleType.Switch, isOn: this.settings.autoPromptScore })
            .selectedColor('#FACC15')
            .onChange((isOn: boolean) => {
              this.onUpdateSettings(this.cloneWith(
                this.settings.arrowsPerEnd,
                this.settings.distanceMeters,
                this.settings.watchHand,
                this.settings.sensitivity,
                isOn,
                this.settings.hapticsEnabled,
                this.settings.trackHeartRate,
                this.settings.keepScreenOn
              ));
            })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .borderRadius(12)
        .backgroundColor('#18181B')

        // Haptics toggle
        Row() {
          Text('Haptic Cues')
            .fontSize(12)
            .fontColor('#E5E7EB')
          Blank()
          Toggle({ type: ToggleType.Switch, isOn: this.settings.hapticsEnabled })
            .selectedColor('#22C55E')
            .onChange((isOn: boolean) => {
              this.onUpdateSettings(this.cloneWith(
                this.settings.arrowsPerEnd,
                this.settings.distanceMeters,
                this.settings.watchHand,
                this.settings.sensitivity,
                this.settings.autoPromptScore,
                isOn,
                this.settings.trackHeartRate,
                this.settings.keepScreenOn
              ));
            })
        }
        .width('100%')
        .padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .borderRadius(12)
        .backgroundColor('#18181B')

        // Calibration Card (per active Watch Wrist)
        Column({ space: 5 }) {
          Row() {
            Text(`CALIBRATION (${this.settings.watchHand === WatchHand.BOW_HAND ? 'BOW' : 'STRING'})`)
              .fontSize(10)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FACC15')
            Blank()
            Text(
              (this.settings.watchHand === WatchHand.BOW_HAND
                ? this.settings.bowCalibration?.anchor
                : this.settings.stringCalibration?.anchor) !== undefined
                ? 'CUSTOM'
                : 'DEFAULT'
            )
              .fontSize(9)
              .fontWeight(FontWeight.Bold)
              .fontColor(
                (this.settings.watchHand === WatchHand.BOW_HAND
                  ? this.settings.bowCalibration?.anchor
                  : this.settings.stringCalibration?.anchor) !== undefined
                  ? '#22C55E'
                  : '#9CA3AF'
              )
          }
          .width('100%')

          if (this.calibrationStatus.length > 0) {
            Text(this.calibrationStatus)
              .fontSize(10)
              .fontWeight(FontWeight.Medium)
              .fontColor('#38BDF8')
          } else {
            Text(
              `Rest: ${(this.settings.watchHand === WatchHand.BOW_HAND
                ? this.settings.bowCalibration?.rest
                : this.settings.stringCalibration?.rest) !== undefined ? 'OK' : '--'} · ` +
              `Anchor: ${(this.settings.watchHand === WatchHand.BOW_HAND
                ? this.settings.bowCalibration?.anchor
                : this.settings.stringCalibration?.anchor) !== undefined ? 'OK' : '--'}`
            )
              .fontSize(10)
              .fontColor('#D1D5DB')
          }

          Row({ space: 6 }) {
            Button('Set Rest')
              .layoutWeight(1)
              .height(26)
              .fontSize(10)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
              .backgroundColor('#2563EB')
              .borderRadius(13)
              .onClick(() => {
                this.onCalibrateRest();
              })

            Button('Anchor (3s)')
              .layoutWeight(1)
              .height(26)
              .fontSize(10)
              .fontWeight(FontWeight.Bold)
              .fontColor('#000000')
              .backgroundColor('#FACC15')
              .borderRadius(13)
              .onClick(() => {
                this.onCalibrateAnchor();
              })
          }
          .width('100%')

          if ((this.settings.watchHand === WatchHand.BOW_HAND
            ? this.settings.bowCalibration
            : this.settings.stringCalibration) !== undefined) {
            Button('Reset Calibration')
              .width('100%')
              .height(22)
              .fontSize(9)
              .fontColor('#FCA5A5')
              .backgroundColor(Color.Transparent)
              .onClick(() => {
                this.onClearCalibration();
              })
          }
        }
        .width('100%')
        .padding(10)
        .borderRadius(12)
        .backgroundColor('#18181B')

        // Live Sensor & Heart Rate Telemetry Card
        Column({ space: 4 }) {
          Row() {
            Text('LIVE IMU & HR')
              .fontSize(10)
              .fontWeight(FontWeight.Bold)
              .fontColor('#38BDF8')
            Blank()
            Text(this.telemetry.isRaised ? 'ARM UP' : 'REST')
              .fontSize(9)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.telemetry.isRaised ? '#22C55E' : '#9CA3AF')
          }
          .width('100%')

          Text(`LinAccel: ${this.telemetry.linearAccel.toFixed(2)} m/s²  (Pk ${this.telemetry.peakAccel.toFixed(1)})`)
            .fontSize(10)
            .fontColor('#D1D5DB')
          Text(`Gyro: ${this.telemetry.gyroMag.toFixed(2)} rad/s  (Pk ${this.telemetry.peakGyro.toFixed(1)})`)
            .fontSize(10)
            .fontColor('#D1D5DB')
          Text(
            `♥ HR: ${this.hrStatus.currentBpm > 0 ? this.hrStatus.currentBpm + ' bpm' : '--'} · ` +
            `${this.hrStatus.sampleCount} pts (${this.hrStatus.sensorActive ? 'PPG' : 'SIM'})`
          )
            .fontSize(10)
            .fontColor('#FB7185')

          Row({ space: 6 }) {
            Button('Reset Pk')
              .height(24)
              .fontSize(10)
              .fontColor('#E5E7EB')
              .backgroundColor('#27272A')
              .borderRadius(12)
              .padding({ left: 10, right: 10, top: 0, bottom: 0 })
              .onClick(() => {
                this.onResetPeaks();
              })

            Button('Test Shot')
              .height(24)
              .fontSize(10)
              .fontColor('#000000')
              .backgroundColor('#38BDF8')
              .borderRadius(12)
              .padding({ left: 10, right: 10, top: 0, bottom: 0 })
              .onClick(() => {
                this.onSimulateShot();
              })
          }
          .margin({ top: 4 })
          .justifyContent(FlexAlign.Center)

          Button('Export OADF Now')
            .height(26)
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor('#000000')
            .backgroundColor('#FACC15')
            .borderRadius(13)
            .margin({ top: 4 })
            .padding({ left: 12, right: 12, top: 0, bottom: 0 })
            .onClick(() => {
              this.onExportNow();
            })
        }
        .width('100%')
        .padding(10)
        .borderRadius(12)
        .backgroundColor('#0F172A')
      }
      .width('100%')
      .padding({ left: 20, right: 20, bottom: 56 })
    }
    .scrollBar(BarState.Off)
    .width('100%')
    .height('100%')
    .backgroundColor('#000000')
  }
}
