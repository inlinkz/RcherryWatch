import {
  ArrowRecord,
  computeSessionStats,
  EndSummary,
  formatDrawTime,
  formatDrawTimeShort,
  getScoreOption,
  groupArrowsByEnd,
  SessionRecord
} from '../model/ArcheryModels';

@Component
export struct HistoryView {
  @Prop currentSession: SessionRecord;
  @Prop pastSessions: SessionRecord[];
  onUndoLastArrow: () => void = () => {};
  onStartNewSession: () => void = () => {};
  onExportSession: (session: SessionRecord) => void = () => {};

  private formatDate(ts: number): string {
    const d = new Date(ts);
    const month = d.getMonth() + 1;
    const day = d.getDate();
    const hours = d.getHours().toString().padStart(2, '0');
    const mins = d.getMinutes().toString().padStart(2, '0');
    return `${month}/${day} ${hours}:${mins}`;
  }

  @Builder
  ArrowBadge(arrow: ArrowRecord) {
    Column({ space: 1 }) {
      Text(arrow.scoreLabel)
        .fontSize(12)
        .fontWeight(FontWeight.Bold)
        .fontColor(getScoreOption(arrow.scoreLabel).textColor)
        .width(26)
        .height(26)
        .textAlign(TextAlign.Center)
        .borderRadius(13)
        .backgroundColor(getScoreOption(arrow.scoreLabel).bgColor)
      Text(formatDrawTimeShort(arrow.drawTimeMs))
        .fontSize(9)
        .fontColor('#9CA3AF')
      if (arrow.hrAtReleaseBpm > 0 || arrow.hrAtDrawBpm > 0) {
        Text(`♥${arrow.hrAtReleaseBpm > 0 ? arrow.hrAtReleaseBpm : arrow.hrAtDrawBpm}`)
          .fontSize(8)
          .fontColor('#FB7185')
      }
    }
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  EndCard(summary: EndSummary) {
    Column({ space: 6 }) {
      Row() {
        Text(`End ${summary.endNumber}`)
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor('#E5E7EB')
        Blank()
        Text(
          summary.avgHrBpm > 0
            ? `${summary.totalScore}p · ${formatDrawTimeShort(summary.avgDrawTimeMs)} · ♥${summary.avgHrBpm}`
            : `${summary.totalScore} pts · ${formatDrawTimeShort(summary.avgDrawTimeMs)}`
        )
          .fontSize(10)
          .fontColor('#FACC15')
      }
      .width('100%')

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
        ForEach(summary.arrows, (arrow: ArrowRecord) => {
          Row() {
            this.ArrowBadge(arrow)
          }
          .margin({ right: 6, bottom: 4 })
        }, (arrow: ArrowRecord) => arrow.id)
      }
      .width('100%')
    }
    .width('100%')
    .padding(10)
    .borderRadius(14)
    .backgroundColor('#18181B')
  }

  build() {
    Scroll() {
      Column({ space: 8 }) {
        Text('SESSION LOG')
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor('#9CA3AF')
          .letterSpacing(1.0)
          .margin({ top: 14 })

        // Current session summary card
        Column({ space: 4 }) {
          Row() {
            Text(`${computeSessionStats(this.currentSession).totalScore}`)
              .fontSize(26)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
            Text(` / ${computeSessionStats(this.currentSession).maxPossibleScore}`)
              .fontSize(13)
              .fontColor('#9CA3AF')
              .margin({ left: 3, top: 8 })
          }
          .alignItems(VerticalAlign.Bottom)

          Text(
            `Avg ${formatDrawTime(computeSessionStats(this.currentSession).avgDrawTimeMs)} · ` +
            `${computeSessionStats(this.currentSession).xCount}X · ` +
            `${computeSessionStats(this.currentSession).arrowCount} arr`
          )
            .fontSize(11)
            .fontColor('#38BDF8')

          if (computeSessionStats(this.currentSession).avgHrBpm > 0) {
            Text(
              `♥ Avg ${computeSessionStats(this.currentSession).avgHrBpm} bpm` +
              ` (${computeSessionStats(this.currentSession).minHrBpm}–${computeSessionStats(this.currentSession).maxHrBpm})`
            )
              .fontSize(10)
              .fontColor('#FB7185')
          }

          if (computeSessionStats(this.currentSession).arrowCount > 0) {
            Text(
              `Draw ${formatDrawTimeShort(computeSessionStats(this.currentSession).minDrawTimeMs)}` +
              ` – ${formatDrawTimeShort(computeSessionStats(this.currentSession).maxDrawTimeMs)}`
            )
              .fontSize(10)
              .fontColor('#9CA3AF')
          }
        }
        .width('100%')
        .padding(10)
        .borderRadius(14)
        .backgroundColor('#111827')
        .alignItems(HorizontalAlign.Center)

        // Primary OADF QR Export button
        Button('Export OADF (QR Codes)')
          .width('100%')
          .height(28)
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor('#000000')
          .backgroundColor('#38BDF8')
          .borderRadius(14)
          .padding({ top: 0, bottom: 0 })
          .onClick(() => {
            this.onExportSession(this.currentSession);
          })

        // Secondary action row
        Row({ space: 6 }) {
          Button('Undo Last')
            .height(26)
            .fontSize(10)
            .fontColor('#FCA5A5')
            .backgroundColor('#27272A')
            .borderRadius(13)
            .padding({ left: 10, right: 10, top: 0, bottom: 0 })
            .enabled(this.currentSession.arrows.length > 0)
            .onClick(() => {
              this.onUndoLastArrow();
            })

          Button('New Round')
            .height(26)
            .fontSize(10)
            .fontColor('#000000')
            .backgroundColor('#FACC15')
            .borderRadius(13)
            .padding({ left: 10, right: 10, top: 0, bottom: 0 })
            .onClick(() => {
              this.onStartNewSession();
            })
        }
        .justifyContent(FlexAlign.Center)

        // Ends breakdown (newest first)
        if (this.currentSession.arrows.length === 0) {
          Text('No arrows logged yet.\nRaise bow & draw to auto-track!')
            .fontSize(12)
            .fontColor('#6B7280')
            .textAlign(TextAlign.Center)
            .margin({ top: 10, bottom: 10 })
        } else {
          ForEach(
            groupArrowsByEnd(this.currentSession.arrows, this.currentSession.arrowsPerEnd).reverse(),
            (summary: EndSummary) => {
              this.EndCard(summary)
            },
            (summary: EndSummary) => `end_${summary.endNumber}_${summary.arrows.length}`
          )
        }

        // Archived sessions (tap any past round to export it as OADF)
        if (this.pastSessions.length > 0) {
          Text('PAST ROUNDS (TAP TO EXPORT)')
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor('#9CA3AF')
            .margin({ top: 8 })

          ForEach(this.pastSessions, (sess: SessionRecord) => {
            Row() {
              Column({ space: 2 }) {
                Text(this.formatDate(sess.startedAt))
                  .fontSize(11)
                  .fontColor('#D1D5DB')
                Text(
                  `${sess.arrows.length} arr · ${formatDrawTimeShort(computeSessionStats(sess).avgDrawTimeMs)}` +
                  (computeSessionStats(sess).avgHrBpm > 0 ? ` · ♥${computeSessionStats(sess).avgHrBpm}` : '')
                )
                  .fontSize(10)
                  .fontColor('#9CA3AF')
              }
              .alignItems(HorizontalAlign.Start)

              Blank()

              Text(`${computeSessionStats(sess).totalScore}`)
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FACC15')
            }
            .width('100%')
            .padding(10)
            .borderRadius(12)
            .backgroundColor('#18181B')
            .onClick(() => {
              this.onExportSession(sess);
            })
          }, (sess: SessionRecord) => sess.id)
        }
      }
      .width('100%')
      .padding({ left: 20, right: 20, bottom: 54 })
    }
    .scrollBar(BarState.Off)
    .width('100%')
    .height('100%')
    .backgroundColor('#000000')
  }
}
