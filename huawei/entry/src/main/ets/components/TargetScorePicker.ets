import {
  formatDrawTime,
  PendingShot,
  ScoreOption,
  TARGET_SCORE_OPTIONS
} from '../model/ArcheryModels';

@Component
export struct TargetScorePicker {
  @Prop pendingShot: PendingShot;
  @Prop endNumber: number;
  @Prop arrowInEnd: number;
  @Prop arrowsPerEnd: number;
  onSelectScore: (option: ScoreOption) => void = () => {};
  onDiscard: () => void = () => {};

  @Builder
  ScoreChip(option: ScoreOption) {
    Button(option.label)
      .type(ButtonType.Circle)
      .width(32)
      .height(32)
      .padding(0)
      .fontSize(option.label.length > 1 ? 11 : 13)
      .fontWeight(FontWeight.Bold)
      .fontColor(option.textColor)
      .backgroundColor(option.bgColor)
      .border({
        width: 1.5,
        color: option.borderColor
      })
      .onClick(() => {
        this.onSelectScore(option);
      })
  }

  build() {
    Column({ space: 3 }) {
      Text(`END ${this.endNumber} · ARROW ${this.arrowInEnd}/${this.arrowsPerEnd}`)
        .fontSize(9)
        .fontWeight(FontWeight.Medium)
        .fontColor('#9CA3AF')
        .letterSpacing(0.8)

      Row({ space: 5 }) {
        Text(formatDrawTime(this.pendingShot.drawTimeMs))
          .fontSize(13)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FACC15')

        if (this.pendingShot.hrAtReleaseBpm > 0 || this.pendingShot.hrAtDrawBpm > 0) {
          Text(
            `♥ ${this.pendingShot.hrAtReleaseBpm > 0 ? this.pendingShot.hrAtReleaseBpm : this.pendingShot.hrAtDrawBpm}`
          )
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FB7185')
        }

        Text(this.pendingShot.autoDetected ? 'AUTO' : 'MANUAL')
          .fontSize(8)
          .fontWeight(FontWeight.Bold)
          .fontColor('#000000')
          .backgroundColor(this.pendingShot.autoDetected ? '#22C55E' : '#38BDF8')
          .borderRadius(6)
          .padding({ left: 4, right: 4, top: 1, bottom: 1 })
      }
      .alignItems(VerticalAlign.Center)

      // Row 1: Gold (X, 10, 9)
      Row({ space: 5 }) {
        this.ScoreChip(TARGET_SCORE_OPTIONS[0])
        this.ScoreChip(TARGET_SCORE_OPTIONS[1])
        this.ScoreChip(TARGET_SCORE_OPTIONS[2])
      }
      .justifyContent(FlexAlign.Center)

      // Row 2: Red (8, 7) + Blue (6, 5)
      Row({ space: 4 }) {
        this.ScoreChip(TARGET_SCORE_OPTIONS[3])
        this.ScoreChip(TARGET_SCORE_OPTIONS[4])
        this.ScoreChip(TARGET_SCORE_OPTIONS[5])
        this.ScoreChip(TARGET_SCORE_OPTIONS[6])
      }
      .justifyContent(FlexAlign.Center)

      // Row 3: Black (4, 3) + White (2, 1)
      Row({ space: 4 }) {
        this.ScoreChip(TARGET_SCORE_OPTIONS[7])
        this.ScoreChip(TARGET_SCORE_OPTIONS[8])
        this.ScoreChip(TARGET_SCORE_OPTIONS[9])
        this.ScoreChip(TARGET_SCORE_OPTIONS[10])
      }
      .justifyContent(FlexAlign.Center)

      // Row 4: Miss + Discard false trigger
      Row({ space: 6 }) {
        Button('M (0)')
          .height(23)
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .backgroundColor('#4B5563')
          .borderRadius(12)
          .padding({ left: 10, right: 10, top: 0, bottom: 0 })
          .onClick(() => {
            this.onSelectScore(TARGET_SCORE_OPTIONS[11]);
          })

        Button('Discard')
          .height(23)
          .fontSize(10)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FCA5A5')
          .backgroundColor('#27272A')
          .borderRadius(12)
          .padding({ left: 10, right: 10, top: 0, bottom: 0 })
          .onClick(() => {
            this.onDiscard();
          })
      }
      .margin({ top: 1 })
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .height('100%')
    .padding({ top: 10, bottom: 10, left: 10, right: 10 })
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor('#000000')
  }
}
