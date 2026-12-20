import { common } from '@kit.AbilityKit';
import { OadfExportBundle, SessionRecord } from '../model/ArcheryModels';
import { OadfExportService } from '../services/OadfExportService';
import { OadfQrEncoder, QrChunkFrame, QrExportMode } from '../services/OadfQrEncoder';

const AUTO_CYCLE_INTERVAL_MS = 3500;

@Component
export struct ExportView {
  @Prop session: SessionRecord;
  @Prop archerName: string;
  onClose: () => void = () => {};

  @State exporting: boolean = true;
  @State bundle: OadfExportBundle | null = null;
  @State mode: QrExportMode = QrExportMode.COMPRESSED_BUNDLE;
  @State frames: QrChunkFrame[] = [];
  @State currentIndex: number = 0;
  @State autoCycle: boolean = false;
  @State ratioLabel: string = '';

  private cycleTimerId: number = -1;

  async aboutToAppear(): Promise<void> {
    const hostContext = this.getUIContext().getHostContext();
    const abilityContext = hostContext !== undefined ? (hostContext as common.UIAbilityContext) : undefined;
    const result = await OadfExportService.writeOadfToStorage(abilityContext, this.session, this.archerName);
    this.bundle = result;
    await this.rebuildFrames(QrExportMode.COMPRESSED_BUNDLE);
    this.exporting = false;
  }

  aboutToDisappear(): void {
    this.stopAutoCycle();
  }

  private async rebuildFrames(nextMode: QrExportMode): Promise<void> {
    this.mode = nextMode;
    this.currentIndex = 0;
    if (this.bundle === null) {
      this.frames = [];
      this.ratioLabel = '';
      return;
    }
    const built = await OadfQrEncoder.encodeBundle(this.bundle, nextMode);
    this.frames = built;
    if (built.length > 0 && built[0].compressed && built[0].rawBytes > 0) {
      const pct = Math.max(1, Math.round((1.0 - built[0].encodedBytes / built[0].rawBytes) * 100));
      this.ratioLabel = `-${pct}%`;
    } else {
      this.ratioLabel = '';
    }
  }

  private nextFrame(): void {
    if (this.frames.length <= 1) {
      return;
    }
    this.currentIndex = (this.currentIndex + 1) % this.frames.length;
  }

  private prevFrame(): void {
    if (this.frames.length <= 1) {
      return;
    }
    this.currentIndex = (this.currentIndex - 1 + this.frames.length) % this.frames.length;
  }

  private toggleAutoCycle(): void {
    if (this.autoCycle) {
      this.stopAutoCycle();
    } else {
      this.autoCycle = true;
      this.cycleTimerId = setInterval(() => {
        this.nextFrame();
      }, AUTO_CYCLE_INTERVAL_MS);
    }
  }

  private stopAutoCycle(): void {
    if (this.cycleTimerId !== -1) {
      clearInterval(this.cycleTimerId);
      this.cycleTimerId = -1;
    }
    this.autoCycle = false;
  }

  private getActivePayload(): string {
    if (this.frames.length === 0) {
      return 'OADF1Z:1/1:00000000:00';
    }
    const safeIdx = this.currentIndex < this.frames.length ? this.currentIndex : 0;
    return this.frames[safeIdx].payload;
  }

  build() {
    Column({ space: 3 }) {
      // Header: format switcher + compression badge + frame counter
      Row({ space: 4 }) {
        Button(OadfQrEncoder.getModeLabel(this.mode))
          .height(20)
          .fontSize(9)
          .fontWeight(FontWeight.Bold)
          .fontColor('#000000')
          .backgroundColor(this.mode === QrExportMode.COMPRESSED_BUNDLE ? '#22C55E' : '#38BDF8')
          .borderRadius(10)
          .padding({ left: 7, right: 7, top: 0, bottom: 0 })
          .onClick(() => {
            this.stopAutoCycle();
            this.rebuildFrames(OadfQrEncoder.nextMode(this.mode));
          })

        Text(`${this.frames.length > 0 ? this.currentIndex + 1 : 0}/${this.frames.length}`)
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FACC15')

        if (this.ratioLabel.length > 0) {
          Text(this.ratioLabel)
            .fontSize(9)
            .fontWeight(FontWeight.Bold)
            .fontColor('#4ADE80')
        }
      }
      .alignItems(VerticalAlign.Center)

      if (this.exporting) {
        Text('Compressing OADF...')
          .fontSize(11)
          .fontColor('#9CA3AF')
          .margin({ top: 20, bottom: 20 })
      } else {
        // Prev / QR / Next centered horizontally along the widest watch diameter
        Row({ space: 4 }) {
          Button('‹')
            .width(24)
            .height(28)
            .padding(0)
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor('#27272A')
            .borderRadius(12)
            .enabled(this.frames.length > 1)
            .onClick(() => {
              this.stopAutoCycle();
              this.prevFrame();
            })

          // High-contrast Alphanumeric QR block (tap QR itself to advance)
          Column() {
            QRCode(this.getActivePayload())
              .width(108)
              .height(108)
              .color('#000000')
              .backgroundColor('#FFFFFF')
          }
          .padding(4)
          .borderRadius(6)
          .backgroundColor('#FFFFFF')
          .onClick(() => {
            this.nextFrame();
          })

          Button('›')
            .width(24)
            .height(28)
            .padding(0)
            .fontSize(14)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor('#27272A')
            .borderRadius(12)
            .enabled(this.frames.length > 1)
            .onClick(() => {
              this.stopAutoCycle();
              this.nextFrame();
            })
        }
        .alignItems(VerticalAlign.Center)
        .justifyContent(FlexAlign.Center)
      }

      Row({ space: 6 }) {
        if (!this.exporting) {
          Button(this.autoCycle ? 'Stop' : 'Auto')
            .height(22)
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.autoCycle ? '#000000' : '#E5E7EB')
            .backgroundColor(this.autoCycle ? '#22C55E' : '#27272A')
            .borderRadius(11)
            .padding({ left: 10, right: 10, top: 0, bottom: 0 })
            .enabled(this.frames.length > 1)
            .onClick(() => {
              this.toggleAutoCycle();
            })
        }

        Button('Done')
          .height(22)
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor('#000000')
          .backgroundColor('#FACC15')
          .borderRadius(11)
          .padding({ left: 12, right: 12, top: 0, bottom: 0 })
          .onClick(() => {
            this.stopAutoCycle();
            this.onClose();
          })
      }
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .height('100%')
    .padding({ top: 8, bottom: 8, left: 8, right: 8 })
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor('#000000')
  }
}
