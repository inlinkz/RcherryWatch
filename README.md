# Archery Timer — Huawei Watch 5 (HarmonyOS 5.1 / 6.x)

Native ArkTS wearable app for **Huawei Watch 5** that automatically tracks **draw → release hold time**, records **live heart rate (PPG)**, logs **World Archery Target scores**, and exports sessions completely offline in **Open Archery Data Format v1 (`https://oadf.dev/`)** via **multi-part QR codes** (plus local `.oadf.zip` backup).

---

## Features

1. **Automatic Draw → Release Timing (`ShotDetectorService.ets`)**
   - 50 Hz accelerometer + gyroscope (`@kit.SensorServiceKit`) with gravity filtering.
   - Detects arm raise + steady anchor hold (`>= 450 ms`) → live timer + soft haptic cue (`35 ms`).
   - Detects release recoil/snap → locks hold time (`0.00s`), triggers `95 ms` haptic confirmation, and enforces a `1.25 s` cooldown.

2. **Live & Per-Shot Heart Rate Tracking (`HeartRateService.ets`)**
   - Uses `@kit.SensorServiceKit` (`SensorId.HEART_RATE`) with runtime `ohos.permission.READ_HEALTH_DATA` consent.
   - Displays live BPM on the main watch face (`♥ 74`), captures **HR at Draw** and **HR at Release** on every arrow, and logs a continuous `heart-*.csv` time series.

3. **Target Archery Scoring (`TargetScorePicker.ets`)**
   - World Archery color-coded ring buttons (`X`, `10`–`1`, `M`), 3-arrow (Indoor) & 6-arrow (Outdoor) ends, configurable target distance (`18m / 30m / 50m / 70m`).

4. **100% Offline Multi-Part OADF QR Code Export (`OadfQrEncoder.ets` + `ExportView.ets` + `tools/oadf_qr_receiver.html`)**
   - **Zero Wi-Fi, zero server, zero internet permission required** — works anywhere on the range.
   - Swipe left to **SESSION LOG** → tap **`Export OADF (QR Codes)`** (or tap any past round, or **SETUP & SENSORS → `Export OADF Now`**).
   - Tap the top pill to switch between:
     - **`ZLIB Pack`** *(Default — Compressed All-in-One OADF v1 Bundle)*: packs all 5 OADF files (`oadf.yaml`, `session.yaml`, `scorecard.yaml`, `heart-*.csv`, `shots-*.csv`), compresses with RFC 1950 `zlib` (~88–90% smaller!), encodes in RFC 9285 **Base45** (100% QR Alphanumeric mode), and adds an 8-char CRC-32 checksum (`OADF1Z:<part>/<total>:<crc32>:<base45>`).
     - **`OADF YAML`** (`*.scorecard.yaml` — plain human-readable OADF v1 YAML)
     - **`Shots CSV`** (`shots-*.csv` — per-arrow UTC timestamps, score, draw time, HR at draw/release, peak IMU)
     - **`Heart CSV`** (`heart-*.csv` — continuous OADF `time,bpm` UTC heart-rate sidecar)
   - **Tap the QR code**, use **`‹` / `›`**, or tap **`Auto`** (cycles frames every 3.5s hands-free).
   - **Receiving on Phone or PC:** Open `tools/oadf_qr_receiver.html` in Chrome/Safari/Edge, tap **Start Camera Scan**, hold over your Watch 5 QR sequence (out-of-order safe), and tap **Download OADF Package (`.oadf.zip`)** or **Share to App…** to get 100% standard `oadf.dev` files.

---

## Command-Line Build

```powershell
cd D:\dev\WatchApp
hvigorw assembleHap --mode module -p product=default --no-daemon
```
