# Archery Timer — Apple Watch (watchOS 10+)

Native SwiftUI standalone watchOS app ported with full feature, physics, heart-rate, scoring, storage, and offline **Open Archery Data Format v1 (`https://oadf.dev/`)** QR sync parity from the **Huawei Watch 5** app in `../huawei/`.

---

## Feature Parity

1. **Automatic Draw → Release Timing (`Services/ShotDetectorService.swift` + `Core/ShotDetectorEngine.swift`)**
   - 50 Hz `CoreMotion` (`CMDeviceMotion`) with exponential low-pass gravity separation (`alpha = 0.85`).
   - Forearm elevation gate (`|pitch| < 48°`), retroactive anchor hold lock (`>= 450 ms`), release recoil/snap detection (`>= 650 ms`), smooth let-down abort (`>= 700 ms`), 20 s safety timeout, and 1.25 s cooldown.
   - `Watch Wrist` (`Bow` / `String`, `1.25×` boost) and `Release Sens.` (`LOW` / `MEDIUM` / `HIGH`).
   - Haptic cues via `WatchKit` (`WKInterfaceDevice.current().play(...)`).

2. **Live & Per-Shot Heart Rate (`Services/HeartRateService.swift`)**
   - Uses `HealthKit` (`HKWorkoutSession` with `.archery` activity type + `HKLiveWorkoutBuilder`) for continuous optical PPG sampling.
   - Displays live BPM (`♥ 74`), captures **HR at Draw** and **HR at Release** on every arrow, and logs `heart-*.csv` (discarding the workout on stop so practice doesn't clutter Apple Fitness).

3. **Target Archery Scoring (`Views/TargetScorePickerView.swift`)**
   - World Archery color-coded ring buttons (`X`, `10`–`1`, `M (0)`, `Discard`), `3`-arrow (Indoor) & `6`-arrow (Outdoor) ends, configurable distance (`18m / 30m / 50m / 70m`), and uninterrupted Queue Mode (`Auto Score Pad: OFF`).

4. **100% Offline Multi-Part OADF QR Code Export (`Core/OadfExportService.swift`, `Core/OadfQrEncoder.swift`, `Core/QrCodeGenerator.swift`, `Views/ExportView.swift`)**
   - Pure-Swift ISO/IEC 18004 QR generator (no `CoreImage` required on watchOS) supporting Alphanumeric mode (`0010`) for compact Base45 frames and Byte mode (`0100`) for UTF-8 plain YAML/CSV.
   - Modes: **`ZLIB Pack`** (`OADF1Z:<part>/<total>:<crc32>:<base45>` — compatible directly with RCherry and `../tools/oadf_qr_receiver.html`), **`OADF YAML`**, **`Shots CSV`**, and **`Heart CSV`**.
   - Auto-cycle frames every `3.5s`, plus local atomic `.oadf.zip` & `.oadf.json` export under the watch app's `Documents/oadf_exports/`.

5. **Session Persistence (`Services/StorageService.swift`)**
   - Stores settings, current round, and up to `25` past rounds as atomic JSON in `Documents/`.

---

## Project Layout

- `ArcheryTimer.xcodeproj` — Standalone watchOS app target (`ArcheryTimerWatch`)
- `ArcheryTimerWatch/Core/` — Cross-platform pure-Swift core (compiled by both Xcode and SwiftPM)
- `ArcheryTimerWatch/Services/` — watchOS `CoreMotion`, `HealthKit`, `WatchKit`, and file storage services
- `ArcheryTimerWatch/App/` — `@main` app entry and `@MainActor` `ArcheryAppState`
- `ArcheryTimerWatch/Views/` — SwiftUI views adapted for Apple Watch's OLED display
- `Package.swift` + `Tests/ArcheryCoreTests/` — macOS unit tests including `CoreImage` QR decode verification

---

## Opening & Running in Xcode

```bash
open "Apple Watch/ArcheryTimer.xcodeproj"
```

Select a watchOS Simulator or paired Apple Watch and run the **`ArcheryTimerWatch`** scheme. (For physical device signing, set your Development Team in Xcode → Signing & Capabilities.)

## Command-Line Build & Tests

```bash
cd "Apple Watch"
swift test

xcodebuild -project ArcheryTimer.xcodeproj \
  -scheme ArcheryTimerWatch \
  -sdk watchsimulator \
  -destination 'generic/platform=watchOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
```
