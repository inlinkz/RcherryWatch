# RCherry & Archery Timer (Watch App) — The Complete Archer's Manual

> **Your scores, your timing, your pulse, and your gear — right where you train.**  
> From your very first 18-meter indoor end to multi-sensor biomechanics, rogue-arrow math, and 100% offline wrist-to-phone QR sync.

---

## Why Archers Switch to RCherry

Every archer knows the friction on the shooting line. Paper scorecards get soggy in the rain. Generic note apps cannot tell an `X` from an outer `10`. You suspect Arrow `#7` has been drifting high-left for three weeks, yet changing wind and sight clicks make it impossible to prove. And if you want to measure your draw-to-release hold rhythm or heart-rate spike under tournament pressure, most tools demand cloud accounts, subscriptions, or finicky Wi-Fi out in the middle of a field range.

**RCherry** (for Android, iOS, Windows, macOS, Linux, and Web) and **Archery Timer** (for **Huawei Watch 5** on HarmonyOS 5.1 / 6.x) were built together to solve all of that—without ever getting between you and the target:

- **Start in five seconds, go as deep as you want.** Tap a target face with a live magnifying loupe, punch ring buttons on a keypad, log arrow counts from your phone's home-screen widget, or score straight on your watch wrist.
- **Hands-free shot timing & heart rate on your wrist.** Raise your bow with the Huawei Watch 5: a `50 Hz` motion detector locks onto your anchor automatically, buzzes softly, times your exact hold to the hundredth of a second, captures your heart rate at draw and release, and ignores smooth let-downs.
- **Zero-internet optical sync.** Beam an entire watch round—scores, hold durations, recoil peaks, and 1 Hz heart-rate curves—straight into RCherry using compressed **multi-part OADF QR codes** right on the shooting line. No Wi-Fi, no server, no pairing headaches.
- **Catch bad gear with real math.** Version your bow setups (`v1`, `v2`, …) so tuning changes never rewrite past sessions, and run **Arrow Flyer Detection** to isolate bent shafts or mis-indexed nocks in real millimeters—independent of sight shifts.
- **Grow into a full biomechanics lab.** Whenever you are ready, plug in a **TunA (XIAO)** or **Mantis X8** bow sensor, a **Bluetooth heart strap**, a **Nintendo Wii Balance Board**, or a second phone acting as a **downrange wireless spotting scope**, and scrub every shot around the exact `t = 0` release break.

---

## Table of Contents

- [Part I — Welcome to the Line (60-Second Quick Starts)](#part-i--welcome-to-the-line-60-second-quick-starts)
  - [1. Which App Do I Grab Today?](#1-which-app-do-i-grab-today)
  - [2. Your First 60 Seconds in RCherry (Phone / Tablet / Desktop)](#2-your-first-60-seconds-in-rcherry-phone--tablet--desktop)
  - [3. Your First 60 Seconds on Huawei Watch 5](#3-your-first-60-seconds-on-huawei-watch-5)
- [Part II — Everyday Shooting in RCherry (The Basics)](#part-ii--everyday-shooting-in-rcherry-the-basics)
  - [4. How RCherry Organizes Practice](#4-how-rcherry-organizes-practice)
  - [5. Picking the Right Training Mode](#5-picking-the-right-training-mode)
  - [6. Plotting Arrows, Keypads, Loupes & End Photos](#6-plotting-arrows-keypads-loupes--end-photos)
  - [7. The Home-Screen Bulk Widget & Built-In Line Timer](#7-the-home-screen-bulk-widget--built-in-line-timer)
  - [8. Weather, Wind & Profile Setup](#8-weather-wind--profile-setup)
- [Part III — Archery Timer on Your Wrist (Watch App Guide)](#part-iii--archery-timer-on-your-wrist-watch-app-guide)
  - [9. Watch Navigation & Always-On Bezel Ring](#9-watch-navigation--always-on-bezel-ring)
  - [10. How Automatic Draw → Release Timing Works](#10-how-automatic-draw--release-timing-works)
  - [11. Tuning Wrist Side, Sensitivity & Uninterrupted Queue Mode](#11-tuning-wrist-side-sensitivity--uninterrupted-queue-mode)
  - [12. Live & Per-Shot Heart Rate on the Watch](#12-live--per-shot-heart-rate-on-the-watch)
- [Part IV — Watch-to-Phone QR Sync & Paper Scorecards](#part-iv--watch-to-phone-qr-sync--paper-scorecards)
  - [13. Beaming Rounds Offline via Multi-Part OADF QR Codes](#13-beaming-rounds-offline-via-multi-part-oadf-qr-codes)
  - [14. Printing Paper Scorecards & AI Camera Scanning](#14-printing-paper-scorecards--ai-camera-scanning)
- [Part V — Equipment Locker, Versioning & Rogue Arrows](#part-v--equipment-locker-versioning--rogue-arrows)
  - [15. Bows, Arrows & Timestamped Sight Marks](#15-bows-arrows--timestamped-sight-marks)
  - [16. Smart Equipment Revisions (`v1`, `v2`)](#16-smart-equipment-revisions-v1-v2)
  - [17. Arrow Numbering & Mathematical Flyer Detection](#17-arrow-numbering--mathematical-flyer-detection)
- [Part VI — Statistics, Live Coach Board & Data Ownership](#part-vi--statistics-live-coach-board--data-ownership)
  - [18. Reading Your Stats: ASL, Dispersion & Grouping Ribbons](#18-reading-your-stats-asl-dispersion--grouping-ribbons)
  - [19. Streaming Live Scores to Your Coach](#19-streaming-live-scores-to-your-coach)
  - [20. Official Signed Scoreboards, OADF Exports & App Backups](#20-official-signed-scoreboards-oadf-exports--app-backups)
- [Part VII — The Biomechanics Lab (Advanced Mastery)](#part-vii--the-biomechanics-lab-advanced-mastery)
  - [21. TunA & Mantis X8 Bow Sensors + Aim Trace Overlays](#21-tuna--mantis-x8-bow-sensors--aim-trace-overlays)
  - [22. TunA Continuum: Pocket-Mode Hands-Free Recording](#22-tuna-continuum-pocket-mode-hands-free-recording)
  - [23. BLE Heart Straps, Wii Balance Board & Multi-Sensor Scrubber](#23-ble-heart-straps-wii-balance-board--multi-sensor-scrubber)
  - [24. Wireless Downrange Spotting Camera, FFT Vibration & Custom Targets](#24-wireless-downrange-spotting-camera-fft-vibration--custom-targets)
  - [25. Form, Importance & Shared Credit Analytics](#25-form-importance--shared-credit-analytics)
- [Part VIII — Troubleshooting & Quick Reference](#part-viii--troubleshooting--quick-reference)
- [Part IX — Social Media Spotlights (Ready to Share)](#part-ix--social-media-spotlights-ready-to-share)

---

## Part I — Welcome to the Line (60-Second Quick Starts)

### 1. Which App Do I Grab Today?

You can use **RCherry** on its own, **Archery Timer** on your Huawei Watch 5 on its own, or combine them into a single workflow:

| Scenario on the Range | Best Setup | Why It Shines |
|---|---|---|
| **Precision plotting & group analysis** | **RCherry** (Phone / Tablet) | Drag arrows onto the exact target ring to track group centers, sight drift, and faulty shafts. |
| **Light, phone-in-bag shooting** | **Archery Timer** (Huawei Watch 5) | Auto-times every hold, logs heart rate at draw & release, and scores rings right on your wrist. |
| **Watch on the line + full logbook at home** | **Watch App → RCherry QR Import** | Shoot distraction-free on your wrist, then scan the watch's QR loop into RCherry in 10 seconds—offline. |
| **High-volume blank-bale / form drills** | **RCherry Bulk Widget** or **TunA Continuum** | Count arrows in two taps from your lock/home screen, or let your bow sensor split ends in your pocket. |
| **Coach monitoring or tournament simulation** | **RCherry Live Share + Line Timer** | Stream live ends to your coach's browser via QR join code and run official whistle/traffic-light timings. |

---

### 2. Your First 60 Seconds in RCherry (Phone / Tablet / Desktop)

When you open RCherry for the first time, a quick 4-slide tour introduces the basics (you can replay it anytime under **Settings → About → `Show introduction`**). Here is all you need to score your very first end:

1. **Start a Session:** On the **`Sessions`** tab, tap the copper **`+`** button in the bottom-right corner. RCherry creates today's session immediately.
2. **Choose What to Shoot:**
   - Have you shot before? Tap any card under **`Repeat from last session`** to clone your favorite distance and target face in one tap.
   - Brand new? Tap **`+`** and choose **`Open training`** (shoot as many arrows per end as you feel like) or **`Training with standard round`** (pick a ready-made round like *WA 18m* or *WA 720*).
3. **Place Your Arrows:** Touch and drag anywhere on the target face. A **live magnifying loupe** pops up above your fingertip with precision crosshairs and the live ring score (`X`, `10`, `9`…) inside the dot. Lift your finger to drop the arrow—RCherry automatically compensates for finger-lift slip!
4. **Move to the Next End:** Tap **`NEXT`** at the bottom bar when your end is complete. Totals roll up automatically from **End → Round → Session**.

---

### 3. Your First 60 Seconds on Huawei Watch 5

**Archery Timer** runs natively on **Huawei Watch 5** (HarmonyOS 5.1 / 6.x) with an AMOLED-black, always-on range screen and zero internet or Bluetooth dependencies.

1. **Strap It On & Grant Pulse Access:** Wear the watch on your **bow wrist** (default) or **string wrist** (toggleable in settings). Accept the one-time health-data prompt if you want live heart-rate tracking (`♥ 74`); if you skip it, shot timing and scoring still work seamlessly.
2. **Check the Cyan Ring:** On the main **Shoot Dashboard**, the outer bezel ring glows cyan and reads **`AUTO READY`**.
3. **Raise, Anchor & Hold:** Raise your bow toward the target and settle into your anchor. After **`0.45s`** of steady hold, you feel a **soft `35 ms` haptic tap** and the bezel ring turns gold (**`AT DRAW`**), counting your hold duration live (`0.00s` → `3.42s`…) from the exact instant your anchor stabilized.
4. **Loose!** On release recoil, the watch delivers a **crisp `95 ms` confirmation pulse**, flashes green (**`RELEASED`**), locks your final hold time, and pops open the color-coded World Archery score pad (**`X`**, **`10`**–**`1`**, **`M (0)`**). Tap your score (or switch off **`Auto Score Pad`** in settings if you prefer scoring all 3 or 6 arrows together at the target!).

---

## Part II — Everyday Shooting in RCherry (The Basics)

### 4. How RCherry Organizes Practice

RCherry mirrors how a real day at the range works using four clean levels:

```
Session (Your outing today: date, bow, arrows, indoor/weather, notes)
 └── Training / Round (One distance & target face, e.g., "18 m · WA Full 40 cm")
      └── End (One walk to the target, e.g., End 1 of 10)
           └── Shot / Arrow (Exact X/Y placement, ring score, shaft #, timestamp, pulse & aim trace)
```

- **Why separate Sessions and Trainings?** If you warm up at `18 m` and then step back to `30 m`—or shoot a multi-distance standard round like a *1440 Round*—all distances live neatly inside **one Session** while keeping separate per-distance statistics and target faces.
- On the **`Sessions`** home tab, your **Activity** calendar at the top lights up like a daily contribution heatmap (`Less` to `More` arrows shot). Tap any colored square to inspect the exact arrow count, session count, and time-of-day window you trained.

![RCherry Home Screen — Activity heatmap calendar, session list with ASL scores, and quick QR / + actions](docs/screenshots/rcherry-home.png)
*RCherry Home Screen: top Device Status Bar, daily Activity contribution heatmap, collapsible monthly sessions with `ASL` skill ratings and training-mode badges, plus one-tap QR Import and `+` buttons.*

---

### 5. Picking the Right Training Mode

Inside any session, tapping the bottom-right **`+`** button reveals five specialized ways to log arrows:

1. **`Open training`** — *Zero rigid rules.* Jump straight into `End 1`, shoot 3 arrows in one end, 7 in the next, and 5 in the last. Ideal for tuning, coaching drills, or casual club nights.
2. **`Ends training`** — *Structured free practice.* Pick your distance, target face, **`Shots per end`** (`1–12`, default `6`), and **`Ends`** (`1–30`, default `10`).
3. **`Training with standard round`** — *Official rulebooks built in.* Choose from hundreds of pre-configured rounds across **World Archery (WA), Archery GB, IFAA, NFAA, NFAS, ASA, Australian, and NASP** formats. Multi-distance rounds automatically generate every pass in order, and your recently shot rounds stay pinned at the top of the list.
4. **`Bulk training`** — *High-volume arrow counting.* Perfect for blank-bale form work where scores do not matter—just arrow volume and cadence. Use the **`−` / `+`** counter and **`Save end`**, or connect a TunA/Mantis sensor so RCherry counts and groups your ends automatically whenever you pause longer than your **`Pause that starts a new end`** slider (`30s` to `10 min`).
5. **`TunA Continuum`** — *Hands-free pocket recording* with the TunA bow sensor (covered in detail in [Section 22](#22-tuna-continuum-pocket-mode-hands-free-recording)).

---

### 6. Plotting Arrows, Keypads, Loupes & End Photos

#### Target Face Plotting vs. Ring Keypad
- **Precision Target Loupe (Default):** Drag your finger on the target face. The magnified loupe sits `60 px` above your thumb so your hand never blocks the rings. You can customize **`Target zoom`** (`1.0×`–`4.0×`) and **`Arrow diameter`** (`0.5×`–`3.0×`) under **Settings → Input**.
- **Fast Ring Keypad:** Prefer tapping scores without plotting coordinates? Turn on **Settings → Input → `Keyboard`**. The target canvas switches to a clean vertical list of color-coded ring buttons (`X`, `10`, `9`, … `M`).
- **Fixing a Mistake:** Tap **`×`** (top-right of the shot bar) to remove the last arrow, or **tap / long-press any shot chip** and choose **`Edit`** to re-plot that single arrow without losing its recorded timestamp or sensor trace.
- **Adding Placements Later:** If you imported a score-only round (from a paper scorecard or Watch App QR), open any end and tap **`Add arrow placement`** to plot arrow holes onto the target retroactively.

#### Documenting Ends with Photos & Notes
- **End Photos:** Tap the **Camera** icon in the top bar while scoring an end to snap your group using the built-in target camera (**`Original`**, **`Square`**, or vertical **`Triplet (1:3)`** framing for 3-spot faces!). Once saved, tap the image icon anytime to pinch-zoom (`1×–4×`) or replace the photo.
- **Quick Comments:** Tap the **Speech Bubble** icon on an End, Round, or Session to jot down tuning observations (`"Clicked 2 turns left after end 4"`).

![RCherry End Scoring Screen — Plotted target face with grouping ellipse, numbered shot chips, and per-shot heart-rate badges](docs/screenshots/rcherry-scoring.png)
*Scoring an 18 m indoor end: live summary bar (`End 4/8`, `Round 1/1`, `Average 9.06`), color-coded shot chips with shaft-number superscripts (`7`–`12`), per-arrow release heart rate (`♥ 74`) and cadence (`+22s`), plus the live grouping ellipse and center crosshair on the target face.*

---

### 7. The Home-Screen Bulk Widget & Built-In Line Timer

#### Two-Tap Arrow Logging from Your Phone Home Screen
Doing 120 arrows of close-range blank bale and don't even want to unlock the full app?
1. Add the RCherry **`Bulk end`** widget to your Android or iOS home screen.
2. It displays today's bulk session title, total arrows shot, and your last end's count.
3. Tap the widget: a lightweight wheel picker (**`Arrows in this end`**, `1–99`, pre-set to your last end's arrow count) pops over your screen. Tap **`OK`**—RCherry logs the end (creating today's bulk session automatically if needed) and drops right back out of your way.

#### Tournament Traffic-Light Line Timer
Open **Drawer → `Timer`** (or tap the stopwatch icon while scoring an end) to turn your phone or tablet into an audible & visual shooting-line clock:
- **Red (`Get ready`):** **2 horn/beep blasts** — counts down **`Waiting time`** (e.g., `10s` walk-up).
- **Burgundy (`Shooting`):** **1 blast** — main shooting window (`120s` / `240s`).
- **Copper/Amber (`Shooting` warning):** Final warning countdown (e.g., last `30s`).
- **Red (`Stop`):** **3 blasts** — shooting finished.
- Tap the **Gear** icon in the bottom-right to customize durations, toggle **`Horn`** vs. **`Beep`** (with a **`Play sound`** preview), or enable **`Vibrate`**. Tap anywhere on a running clock to advance phases early when the line clears.

![RCherry Built-In Tournament Line Timer](docs/screenshots/rcherry-timer.png)
*Built-in Tournament Line Timer: full-screen traffic-light backgrounds and configurable horn/beep whistle blasts keep your whole line on pace.*

---

### 8. Weather, Wind & Profile Setup

- **Archer Profile:** Tap the burgundy header at the top of the side drawer (or open **Settings → Profile**) to enter your **`First name`**, **`Last name`**, **`Birthday`**, **`Club`**, and **`Licence number`**. These automatically populate official printable scoreboards, live coach boards, and OADF packages.
- **Outdoor Weather & Auto-GPS Fill:** When editing a session (`⋮ → Edit` or swiping left on a session tile → **`Edit`**), switch **`Indoor`** OFF to log **`Weather`** (`Sunny` to `Rain`), **`Wind speed`** (`0 Bft` to `9 Bft`), **`Wind direction`** (8-way relative to the target, e.g., `from front left`), and **`Location`**.
  - *Pro Tip:* Paste a free OpenWeatherMap key into **Settings → Weather → `OpenWeather key`**, then tap **`Use current weather`** inside any outdoor session to fill sky conditions, Beaufort wind speed, and range location via GPS in one tap.

---

## Part III — Archery Timer on Your Wrist (Watch App Guide)

### 9. Watch Navigation & Always-On Bezel Ring

**Archery Timer** keeps the Huawei Watch 5 screen awake while open and organizes everything across three horizontal swipe screens (marked by 3 gold/gray dots at the bottom):

```
[ Page 0: Shoot Dashboard ]  ◀── swipe ──▶  [ Page 1: SESSION LOG ]  ◀── swipe ──▶  [ Page 2: SETUP & SENSORS ]
```

#### Reading the Shoot Dashboard Bezel Ring at a Glance
The circular outer progress ring tells you what the detector is doing without reading tiny text:
- **Cyan Ring (`100%` · `AUTO READY`):** Armed and waiting for you to raise the bow.
- **Gold Ring (`0% → 100%` over `0–6s` · `AT DRAW`):** Anchor locked! Stopwatch counts up live (`0.00s`) in large gold digits (`Holding at anchor...`).
- **Green Ring (`100%` · `RELEASED`):** Release detected! Displays your locked `Last draw → release` time while enforcing a `1.25s` follow-through cooldown.
- **Dark Gray Ring (`0%` · `PAUSED`):** Motion detection paused while walking downrange to pull arrows.

![Archery Timer on Huawei Watch 5 — Auto Hold & Pulse, Wrist Ring Picker, Session Log, and Offline OADF QR Sync](docs/screenshots/watch-overview.png)
*Archery Timer on Huawei Watch 5: (1) Live `AT DRAW` hold stopwatch with gold bezel progress and optical heart rate (`♥ 74`), (2) World Archery color-coded ring picker, (3) `SESSION LOG` with score/hold/BPM stats, and (4) 100% offline compressed `ZLIB Pack` QR export.*

---

### 10. How Automatic Draw → Release Timing Works

Unlike simple manual stopwatches, the watch fuses its **`50 Hz` accelerometer and `50 Hz` gyroscope** with real-time gravity subtraction so your natural shooting motion controls the clock:

1. **Forearm Elevation Gate (`±48°`):** The watch checks that your forearm is raised within `48°` of horizontal (works identically for right-handed and left-handed archers).
2. **Retroactive Anchor Lock (`450 ms`):** Once your raised arm settles below the stillness threshold continuously for `0.45 seconds`, the watch locks onto your draw and buzzes softly (**`35 ms`**). Crucially, it back-dates the timer start to the **beginning** of that `450 ms` stillness window—so `0.45s` is never shaved off your true hold duration!
3. **Release Recoil Snap (`≥ 650 ms` hold):** After at least `0.65 seconds` at draw, a pure linear recoil spike, angular wrist snap, or combined impulse locks the stopwatch, fires a crisp **`95 ms` confirmation vibration**, and records peak linear acceleration (`m/s²`) and peak gyro recoil (`rad/s`) onto that arrow.
4. **Smart Let-Down / Abort (`700 ms`):** Need to let down because a gust of wind hit? Just lower your bow smoothly below `48°` for `0.7 seconds` without snapping the string. The timer resets cleanly to `0.00s` (`AUTO READY`) without logging a phantom arrow!
5. **Safety Timeout & Cooldown:** A `1.25s` post-shot cooldown blocks stabilizer/bow after-shock from double-counting, and a `20s` maximum hold timeout resets the clock safely if you rest your arm flat on a table.

---

### 11. Tuning Wrist Side, Sensitivity & Uninterrupted Queue Mode

Swipe left twice to **`SETUP & SENSORS`** to tailor the watch to your bow style and routine:

- **`Arrows / End` (`3` or `6`):** Tap the gold pill to toggle `3`-arrow indoor ends or `6`-arrow outdoor ends.
- **`Distance` (`18m` / `30m` / `50m` / `70m`):** Tap the purple pill to cycle target distance (`18m` automatically tags `40cm` faces in OADF exports; `30m–70m` tag `122cm` faces).
- **`Watch Wrist` (`Bow` vs. `String`):**
  - **`Bow`** *(Default)*: Worn on the bow-holding wrist (`1.0×` release threshold).
  - **`String`**: Worn on your drawing/release wrist. Automatically scales release thresholds up by **`1.25×`** to match the sharper snap-back of the release hand.
- **`Release Sens.` (`LOW` / `MEDIUM` / `HIGH`):**
  - **`MEDIUM`** *(Default)* fits most recurve, barebow, and compound target setups.
  - Switch to **`HIGH`** for ultra-light poundage bows or heavily damped compound releases; switch to **`LOW`** if a crisp bow jump triggers early.
  - Scroll down to the **`LIVE IMU & HR`** telemetry card to watch live **`LinAccel`**, **`Gyro`**, peak values (**`Reset Pk`**), and **`ARM UP` / `REST`** posture in real time, or tap **`Test Shot`** to simulate a `3.28s` shot and preview the flow.
- **`Auto Score Pad` (`ON` vs. `OFF` — Queue Mode):**
  - **When `ON` *(Default)*:** The World Archery color-coded ring picker pops up right after every shot (handy when shooting with a spotting scope).
  - **When `OFF` *(Uninterrupted Rhythm Mode)*:** Shoot your entire 3-arrow or 6-arrow end without looking at your watch once! Every detected shot queues silently in the background— preserving its exact timestamp, hold time, and draw/release heart rate—and updates the gold button on the Shoot Dashboard to **`Score (1)`**, **`Score (2)`**, **`Score (3)`**. Walk up to the target face, tap **`Pause`** (so pulling arrows doesn't trigger a shot), and tap **`Score (3)`** to punch in your three ring values back-to-back!
- **Fixing False Triggers or Typos on the Watch:**
  - If an accidental bump triggers the score pad, tap **`Discard`** at the bottom-right of the ring picker.
  - Made a scoring slip? Swipe left to **`SESSION LOG`** and tap **`Undo Last`** (tap repeatedly to step back multiple arrows). Tap **`New Round`** when finished to archive the round (up to **25 past rounds** stay saved right on the watch!).

![Huawei Watch 5 Setup & Live IMU Telemetry alongside Uninterrupted Queue Mode](docs/screenshots/watch-setup.png)
*Left: `SETUP & SENSORS` with wrist selection, release sensitivity, and live 50 Hz IMU + PPG heart telemetry (`ARM UP`). Right: Uninterrupted Queue Mode (`Auto Score Pad: OFF`) queuing 3 timed arrows (`Score (3)`) so you score once at the target face.*

---

### 12. Live & Per-Shot Heart Rate on the Watch

When **`Heart Rate ♥`** is enabled in **`SETUP & SENSORS`**, the Huawei Watch 5 optical PPG sensor samples at `1 Hz` and gives you three distinct layers of cardio insight:

1. **Live Pre-Shot Pacing (`♥ 74`):** Displayed top-right on the Shoot Dashboard so you can take an extra breath before raising if your pulse spiked walking back from the target.
2. **Dual Per-Arrow Snapshots (`HR at Draw` vs. `HR at Release`):** Every arrow logs your exact BPM when anchor locks *and* your BPM at the instant of release—revealing whether you calm down during full draw or spike under clicker pressure.
3. **Continuous Session Heart Curve (`heart-*.csv`):** Stores up to `7,200` timestamped samples (~4 hours per round) and summarizes **`♥ Avg <bpm> (<min>–<max>)`** directly at the top of **`SESSION LOG`**.

---

## Part IV — Watch-to-Phone QR Sync & Paper Scorecards

### 13. Beaming Rounds Offline via Multi-Part OADF QR Codes

Because **Archery Timer** requests zero internet or Bluetooth permissions, it transfers data optically using the open-standard **Open Archery Data Format v1 (`oadf.dev`)**. Every time you open export, the watch also writes a permanent local `.oadf.zip` backup to its internal storage.

#### Method A — Direct Camera Scan into RCherry (Fastest)
1. **On the Watch:** Swipe left to **`SESSION LOG`** and tap **`Export OADF (QR Codes)`** (or tap any archived round under **`PAST ROUNDS (TAP TO EXPORT)`**).
2. Leave the top-left format pill on **`ZLIB Pack`** (green). Notice the compression badge (typically **`-88%` to `-90%`**): all 5 OADF files—manifest, session, scorecard, per-shot biomechanics CSV, and continuous heart CSV—are packed with `zlib`, Base45-encoded, and protected by a 32-bit CRC checksum!
3. If the yellow counter shows more than one frame (e.g., `1/3`), tap **`Auto`** at the bottom. The watch cycles frames hands-free every **`3.5 seconds`**.
4. **In RCherry on Your Phone:** Tap the small burgundy **QR button** above `+` on the **`Sessions`** tab (or open **Drawer → `Import scorecard` → `Import via QR`**).
5. Hold your phone camera over your wrist. RCherry's collector captures frames **in any order** as the watch loops, vibrates lightly on each new chunk while lighting up numbered progress pills (`1`, `2`, `3`…), verifies the CRC-32 checksum, and opens your imported session—smart-merging into an active session if time windows match, and never duplicating data if scanned twice!

#### Method B — Any Phone or Laptop Browser (`oadf_qr_receiver.html`)
Don't have RCherry installed on the device in front of you?
1. Open `WatchApp/tools/oadf_qr_receiver.html` in Chrome, Edge, Safari, or Firefox (works **100% offline** in Chrome/Edge using built-in browser `BarcodeDetector` and `DecompressionStream`).
2. Click **`Start Camera Scan`** (or **`Scan QR Photo`** / manual text paste). You'll hear crisp audio confirmation beeps on each new frame and a high chime when assembly finishes.
3. Click **`Download OADF Package (.oadf.zip)`** or **`Share to App…`** on mobile, or inspect/save individual YAML and CSV files inline.

#### Choosing Between the 4 Watch QR Modes
Tap the top-left pill on the watch's export screen to switch formats when needed:
- **`ZLIB Pack` *(Default — Green)*:** Full compressed 5-file OADF bundle. **Always use this mode when scanning directly into RCherry's `Import via QR` or `oadf_qr_receiver.html`.**
- **`OADF YAML` *(Cyan)*:** Plain human-readable `*.scorecard.yaml` text chunks—handy with any generic QR reader app to copy/paste raw YAML notes.
- **`Shots CSV` *(Cyan)*:** Plain per-arrow spreadsheet rows (`time, end, arrow, score, draw_time_ms, hr_draw_bpm, hr_release_bpm, peak_accel_ms2, peak_gyro_rads`).
- **`Heart CSV` *(Cyan)*:** Plain `time,bpm` 1 Hz heart-rate time series for external cardio/HRV tools.

![Offline OADF QR Receiver Web Utility assembling a 3-frame Watch 5 ZLIB Pack](docs/screenshots/watch-qr-receiver.png)
*Standalone offline `oadf_qr_receiver.html` utility: verifies the 32-bit CRC checksum across scanned watch QR frames (`✓ 1`, `✓ 2`, `✓ 3`), displays round summary stats (`286`, `3.24s` Avg Draw, `75 bpm` Avg HR), and exports a standard `.oadf.zip` package.*

---

### 14. Printing Paper Scorecards & AI Camera Scanning

Some tournaments require physical paper—or disallow phones on the shooting line. RCherry bridges paper and digital effortlessly:

1. **Print Crisp Pocket Cards:** Open **Drawer → `Paper scorecards`**.
   - Pick **`3 × 10 (10 ends)`** (30-arrow indoor) or **`6 × 6 (6 ends)`** (36-arrow pass).
   - Choose **`Single A6`** or **`4 × A6 on A4`** (print four pocket scorecards on one standard sheet and cut!).
   - Toggle **`Include arrow numbers (shaft #)`** if you want a dedicated `#` sub-box inside every arrow cell, add an optional default distance, and tap **`Print`** or **`Share / Save PDF`**. Each card carries a corner QR code encoding its exact grid layout.
2. **Digitize Handwritten Cards with AI Vision:**
   - Configure any OpenAI-compatible vision model once under **Settings → `AI scorecard scanner`** (`Base URL`, `API key`, `Model`, plus a built-in connection test button).
   - Open **Drawer → `Import scorecard` → `Scan paper scorecard`** (or point **`Import via QR`** directly at the corner QR of a printed RCherry card—it jumps straight to the scanner with the format pre-loaded!).
   - Tap **`Take photo`**, align your A6 card inside the on-screen guide frame, and tap **`Analyze scorecard`** (or choose **`Or enter grid manually`** anytime offline).
   - **Automatic Math Check:** RCherry cross-checks every AI-read row against your written end totals and highlights any suspect end in amber (`Check highlighted ends`). Tap any cell to tweak a ring value or shaft number, pick a new or existing destination session, and tap **`Save to session`**.

![RCherry Printable A6 Paper Scorecards Generator](docs/screenshots/rcherry-paper-cards.png)
*Paper Scorecards generator: print single A6 cards or `4 × A6 on A4` cut sheets (`3 × 10` or `6 × 6`) with optional shaft-number `#` sub-boxes and embedded QR metadata for instant AI scanning.*

---

## Part V — Equipment Locker, Versioning & Rogue Arrows

### 15. Bows, Arrows & Timestamped Sight Marks

Switch to the **`Equipment`** tab on the RCherry home screen to manage your **`Bows`** and **`Arrows`**:

- **Tailored Bow Profiles:** Tap **`+`** under **`Bows`** and choose **`Recurve bow`**, **`Compound bow`**, **`Bare bow`**, or **`Long bow`**. RCherry shows only the fields that actually belong to your bow discipline—for example, **`Tiller`**, **`Brace height`**, **`Clicker`**, and **`Button`** for Recurve, versus **`Let-off weight`**, **`Cam setting`**, and **`Scope magnification`** for Compound. Add a photo of your setup at the top!
- **Sight Settings & Complete Sight History:** At the bottom of any bow editor, tap **`Add`** under **`Sight settings`** to store sight marks for `18m`, `30m`, `50m`, `70m`, or any custom distance. Every time you add, tweak, or delete a mark, RCherry records an immutable timestamped entry—tap **`Sight history`** anytime to trace how your marks shifted from indoor winter tune to summer outdoor season.
- **Detailed Arrow Sets:** Switch to **`Arrows`** and tap **`+`** to record brand (with built-in manufacturer logos), **`Maximum arrow number`** (e.g., `12`), length, spine, shaft diameter (`mm` or `inch`), total weight, point weight, vanes, and nocks.

![RCherry Bow Setup v2 & Sight Settings with Sight History](docs/screenshots/rcherry-bow-setup.png)
*Discipline-aware Recurve bow profile (`Border Tempest (v2)`) with brace height, limbs, sight, stabilizer, clicker, button, and per-distance `Sight settings` (`18m`–`70m`) backed by an append-only `Sight history` log.*

---

### 16. Smart Equipment Revisions (`v1`, `v2`)

In most archery apps, updating your bow's draw weight from `36 lb` to `40 lb` silently overwrites every session you shot last year. **RCherry versions your gear automatically:**

- Every new bow or arrow set starts at **`v1`**, and every session pins the exact revision you shot that day.
- When you edit a bow or arrow set that has already been used in at least one session, RCherry shows a clean diff of what changed (`Draw weight: 36 → 40`) and asks how to save:
  - **`Save as v2`** *(with an optional change note like `"New 40 lb limbs, brace height 22.1 cm"`)* — preserves `v1` untouched on all historical sessions and OADF exports while moving future sessions to `v2`!
  - **`Fix typo (update v1)`** — updates `v1` in place if you were just correcting a spelling mistake.
- Tap your bow or arrow name in any Session header (`ⓘ`) to open **`Setup used in this session`** and inspect the exact specs and tuning notes active on that date. Deleting retired gear safely marks it **`Archived`** rather than breaking your logbook.

---

### 17. Arrow Numbering & Mathematical Flyer Detection

Ever wonder whether a stray `7` was your release—or a cracked nock on Arrow `#4`? RCherry can prove it mathematically.

#### Step 1: Shoot with Plotted Positions & Arrow Numbers
1. Enable **`Number arrows`** when editing a session—or tap the square **`1`** toggle badge in the top bar while scoring.
2. Each time you plot an arrow on the target face, the **`Arrow number`** grid (`1..12`) pops up (greying out shafts already shot in the current end). Pick the shaft number written on that arrow.

#### Step 2: Run `Check for flyers`
Open **`Equipment` → `Arrows` → tap your arrow set → `Check for flyers`** (filterable by **`Last 30 days`**, **`Last 90 days`**, or **`All time`**).

- **Why wind and sight clicks don't fool it:** Before judging any shaft, RCherry re-centers every end on **that end's own group center** ( requiring `3+` plotted hits per end, measured in true millimeters on the target face) and waits until a shaft has at least **`10` plotted shots across `5+` ends** before issuing a verdict.
- **Polar Bias Map & Actionable Verdicts:** You get a visual polar scatter plot (**`Average departure by number`**) plus ranked shaft cards with plain-English tuning diagnostics:
  - **`Consistent bias`** *(mean offset `≥ 4 mm` and `≥ 2.5` standard errors in a specific direction like `6.8 mm high-left`)* → *"Check the nock, rest and vane orientation."* (Often solved simply by rotating the nock index!)
  - **`More flyers`** *(outliers `≥ 3×` group spread and `≥ 12 mm` out, happening at `≥ 15%` rate and `≥ 2×` your set's baseline)* → *"Check the shaft, tip and fletching."*
  - **`Bias and flyers`** → *"Check the nock, rest, shaft and fletching."* (Retire this shaft to blank-bale duty!)

![RCherry Arrow Flyer Detection — Polar departure map and per-shaft verdicts](docs/screenshots/rcherry-flyers.png)
*Mathematical Flyer Detection (`Check for flyers`): recenters every end on its own group in real millimeters, plotting each numbered shaft against the 4 mm copper threshold ring and flagging `Arrow 4` (`Consistent bias`) and `Arrow 7` (`More flyers`).*

---

## Part VI — Statistics, Live Coach Board & Data Ownership

### 18. Reading Your Stats: ASL, Dispersion & Grouping Ribbons

Tap the **`Statistics`** tab on the Home screen for lifetime trends across bows, arrows, and target faces, or tap the **Chart** icon inside any Session or Round for deep session diagnostics:

- **`ASL` (Archer Skill Level):** Shown on session tiles and statistics headers whenever exact arrow positions exist. Unlike raw points—which jump around when you switch target faces or distances—ASL measures your **distance-normalized angular grouping tightness**, independent of whether your sight was centered! Higher ASL always means tighter shooting.
- **Average Arrow Score & Trend Line:** Plots end-by-end averages against time with a copper linear-regression line showing whether you warmed up strong or fatigued late in the session.
- **Interactive Distribution Donut:** Displays total **Hits** and **Misses**; tap any colored ring slice to inspect exact counts and point share for that ring.
- **Dispersion Pattern & `Merge spots`:** Overlays every arrow hole onto one target board with your choice of **`Average`** grouping ellipse + crosshair or **`Cluster`** detection (**Settings → Statistics → `Grouping`**). Shooting indoor 3-spot or Vegas faces? Turn on **`Merge spots`** so RCherry folds all three spots onto a single center to reveal your true combined group!
- **`Grouping over time` Ribbon (`GroupingTubeChart`):** Two synchronized horizontal ribbons (**`High / 0 / Low`** on top, **`Right / 0 / Left`** below) trace how your group center drifted and how wide your spread (`±mm`) opened or tightened across the minutes of your session—complete with dashed copper seams where you changed distance.

![RCherry Session Statistics — ASL, Score Trend, Ring Distribution Donut, Dispersion Pattern, and Grouping Over Time Ribbon](docs/screenshots/rcherry-stats.png)
*Session Statistics screen: distance-normalized `ASL 74.2` skill score, end-by-end score trend line, interactive ring `Distribution` donut, `Dispersion pattern` board, and `Grouping over time` spread ribbons.*

---

### 19. Streaming Live Scores to Your Coach

Shooting on a crowded line while your coach stands behind the waiting line—or coaching remotely?
1. Your coach opens the RCherry Live Scoreboard web app (e.g., `https://live.rcherry.app`), creates a live board room, and displays its **Coach QR Code** (or shares the join link/code).
2. On your phone, open your active session and tap the **`Share with coach`** icon in the top bar.
3. Confirm your **`Name on the board`**, tap **`Scan coach code`** (or paste the token), and press **`Start`**.
4. The share icon glows copper. Every arrow and end you enter streams live over WebSockets to your coach's board in real time (with a 15-second heartbeat) until you tap **`Stop`**.

---

### 20. Official Signed Scoreboards, OADF Exports & App Backups

Your training history belongs to you—never locked inside a proprietary silo:

- **Official Printable & Signed Scoreboards:** Inside any session or round, tap the **Document (`Scoreboard`)** icon. Customize which blocks appear (**Title, Properties, Table, Plotted Targets, Statistics, Comments, Colored Points, End Photos, and Signatures**). When **`Signature`** is enabled, both the **Archer** and **Target captain** can sign right on the touchscreen with their finger before you tap **`Print`** (PDF) or **`Share`** (high-DPI PNG)!
- **Open Archery Data Format (`.oadf.zip`):** Tap **`Export OADF`** (share icon) on any session to package scores, exact coordinates, equipment revision histories, photos, aim traces, heart rate, and balance-board series into a single open `.oadf.zip` file compatible with `oadf.dev` tools and Obsidian workflows.
- **Spreadsheet CSV Exports:** Tap **`Export CSV`** on the global Statistics tab (`RCherry.csv`) or inside any Session/Round Statistics view (`RCherry_exported_data.csv`).
- **Full Database & Photo Backup:** Before switching phones, open **Settings → Your data → `Save database`**. RCherry snapshots your entire SQLite database plus all bow, arrow, and end photos into one timestamped `RCherry-<timestamp>.zip` that restores cleanly via **`Restore database`**.
- **Migrating from Other Apps:** Open **Drawer → `Import scorecard`** to bring over years of history from **MyTargets** (`.csv` or `MyTargets_backup_*.zip`), **Artemis** SQLite backups, or **Obsidian `.rchery`** markdown scorecards.

---

## Part VII — The Biomechanics Lab (Advanced Mastery)

Notice the slim burgundy **Device Status Bar** running across the very top of RCherry (`Mantis` · `TunA` · `Heart` · `Board` · `Camera`). Each chip lights up with a green dot when live hardware is streaming—and tapping any chip jumps straight to its control console.

### 21. TunA & Mantis X8 Bow Sensors + Aim Trace Overlays

RCherry natively supports both the open **TunA (Seeed XIAO nRF52840 Sense)** bow-mounted IMU and commercial **Mantis X8** sensors over Bluetooth Low Energy:

1. **Connect & Align:** Tap **`TunA`** or **`Mantis`** in the top status bar and hit **`SCAN`**. (Connecting one automatically releases the other.) For TunA, pick your physical **`Board facing`** mounting orientation (`USB to target, face right/left` or `USB away, face right/left`) and tap **`CALIBRATE`** while holding the bow steady.
2. **Dial In the Copper Trigger Line:** Watch the live jerk waveform while holding at full draw. Drag the copper threshold slider just high enough that steady aiming stays below the line while a real arrow loose spikes cleanly through it.
3. **Live Sight Trace While Scoring:** Back on the End Scoring screen (`InputScreen`), tap **`START`** on the sensor bar. A live sight-path monitor appears in the bottom-left corner, tracing your pre-shot hold and flashing copper as it buffers your post-shot follow-through (configurable from `1–15s` before and `1–15s` after break in **Settings → Aim trace**).
4. **Deep End Review (`VIEW` + `Overlay`):** Once an end is scored, tap **`VIEW`** on the bottom bar and toggle **`Overlay`** to compare every arrow's aim trace in that end simultaneously:
   - **`Lines`:** Classic color-coded motion paths (green approach → orange hold before break → red follow-through after break).
   - **`Dwell`:** Stroke thickness expands wherever your sight lingered longest, revealing stalls or flinches.
   - **`Together`:** Animated composite circles showing how tightly all 3 or 6 aim paths clustered at every moment leading into the clicker.
   - **`Centre All`:** Aligns every shot's exact release break onto the dead-center crosshair so you can compare pure hold stability and follow-through direction even when shooting a multi-spot face!

![RCherry End Review Mode — Overlaid multi-shot aim traces and t=0 synchronized timeline scrubber](docs/screenshots/rcherry-review-trace.png)
*End Review (`VIEW` + `Overlay`): overlays every arrow's pre-shot hold and post-shot follow-through trace on the target face above a pinch-zoomable multi-sensor timeline scrubber aligned to the `t = 0` (`break`) release instant.*

---

### 22. TunA Continuum: Pocket-Mode Hands-Free Recording

Want to capture every aim trace and shot cadence across a 90-arrow practice without touching your phone once?
1. Connect your **TunA** sensor, open a session, tap **`+`**, and pick **`TunA Continuum`**.
2. Tap **`START`** and slip your locked phone into your pocket or quiver. On Android, a persistent **`Continuum recording`** notification keeps the BLE stream alive in the background.
3. **Adaptive Automatic End Splitting:** Continuum watches the time gaps between your arrows. For your first two arrows, any pause over `3 minutes` starts a new end; once your shooting rhythm is established, any walk-to-the-target pause strictly longer than **`3×` your median shot-to-shot cadence** (plus your configurable **Settings → TunA Continuum** thresholds) automatically closes the end and opens the next one!
4. Review your centered bow traces end-by-end anytime, and tap any `#1`, `#2` shot chip to **`Place on board`** if you also want to plot target impacts afterward.

---

### 23. BLE Heart Straps, Wii Balance Board & Multi-Sensor Scrubber

- **Bluetooth Heart Rate Monitors (`/heart`):** Pair any standard BLE chest strap or optical armband (Heart Rate Service `0x180D`) via **Top Bar → `Heart`**. RCherry displays live BPM, pulse waveform, skin-contact status, and RR intervals (`ms`), stamps **`♥ bpm`** badges underneath every arrow you shoot, and plots your release-vs-baseline heart curve in Session Statistics.
- **Nintendo Wii Balance Board (`/test/wii` on Windows & macOS):** Tap **`Board`** in the top status bar (or **Drawer → `Test` → `Nintendo Wii Balance Board`**) to pair a classic Wii Balance Board via Bluetooth. Tare with **`Zero`**, optionally calibrate in `kg`, and stand on the board while shooting! RCherry records your 4-corner load-cell Center of Pressure (`Top left`, `Top right`, `Bottom left`, `Bottom right`) continuously.
- **The Synchronized Timeline Scrubber (`InputScreen` → `VIEW`):** When reviewing an end recorded with sensors, a pinch-zoomable multi-track **Timeline Scrubber** appears beneath the target face:
  - Drag your finger across time to watch your **aim trace cursor**, **heart rate (`bpm`)**, **Left/Right (`L/R`)** foot balance, **Heel/Toe (`F/B`)** weight distribution, and the live **2D Balance Mini-Board** replay in lockstep!
  - Tap **`Overlay`** to snap every arrow in the end onto **`t = 0` (`break`)** so you can verify whether shifting weight onto your heels `1.5 seconds` before clicker break caused that high-right miss.

---

### 24. Wireless Downrange Spotting Camera, FFT Vibration & Custom Targets

Under **Drawer → `Test`** (and debug tools), RCherry packs three powerhouse range utilities:

1. **Two-Device LAN Spotting Scope (`Share camera` + `View camera`):**
   - Set an old spare phone on a mini tripod safe beside the target face connected to the same Wi-Fi or mobile hotspot, open **Drawer → `Test` → `Share camera`**, and zoom onto the gold. It broadcasts a local UDP discovery beacon and serves 1 fps snapshots on port `8765`.
   - On your shooting-line phone or tablet, tap **`Camera`** in the top status bar and pick the discovered camera under **`Cameras on this network`**.
   - *Magic Integration:* When paired with TunA or Mantis while scoring an end, the moment your shot finishes buffering, RCherry **automatically grabs a fresh close-up snapshot from the downrange phone** and pops it onto the bottom-left of your scoring screen so you can see exactly where your arrow landed and plot it immediately!
2. **Bow Acoustic & Vibration FFT Analyzer (`Vibration analysis`):**
   - Uses the onboard microphone inside the **TunA (XIAO)** sensor to capture the acoustic/mechanical shockwave of your bow on release. Adjust the **`Lowpass (50–999 Hz)`** filter and inspect the **FFT Frequency Spectrum** and dominant **`Peaks (Hz)`** as you tune stabilizer weights, limb bolts, or brace height.
3. **Custom Vector Target Face Designer:**
   - Shooting a novelty club face, custom field animal zone, or proprietary training drill? The built-in vector designer lets you layer **`Circle`**, **`Polygon`**, and smooth cubic Bézier **`Curve`** zones, assign custom point values and colors, test hit-detection anywhere on the canvas with **`Select`**, and shoot on your custom face with full statistics support.

---

### 25. Form, Importance & Shared Credit Analytics

Once you build up a baseline of sensor-backed sessions, scroll to the bottom of **Session Statistics** to unlock RCherry's deepest coaching engine: **`Form`**, **`Importance`**, and **`Shared credit`**.

Instead of dumping raw sensor numbers on you, RCherry compares up to **10 biomechanical metrics** from today's session—**`Group`**, **`Points`**, **`Heart rate`**, **`Heart rise`**, **`Board path`**, **`Board sway`**, **`Board speed`**, **`Shot gap`**, **`Aim hold`**, and **`Aim speed`**—against your own rolling baseline across your last 12 sessions:
- **`Versus usual`:** Shows instantly whether your aim speed was calmer, your draw heart-rate rise was steeper, or your stance sway was tighter than your personal norm.
- **`Importance` & `Shared credit`:** Computes rank correlations (`Spearman rho`) and multi-sensor credit percentages so you know whether *stance stillness*, *consistent shot rhythm*, or *steady aim hold* actually drove your highest-scoring ends today.

---

## Part VIII — Troubleshooting & Quick Reference

| Question / Symptom | Instant Fix |
|---|---|
| **Watch App isn't triggering when I draw** | Check the top label on the Watch: if it says **`PAUSED`**, tap **`Arm`**. Wearing it on your release hand? Set **`Watch Wrist`** to **`String`** and try **`Release Sens.: HIGH`** while watching **`LIVE IMU & HR`**. |
| **Watch triggers while walking to pull arrows** | Tap **`Pause`** on the Shoot Dashboard before walking downrange (or tap **`Discard`** / **`Undo Last`** if an extra trigger slipped in). |
| **Watch shows `♥ --` instead of BPM** | Make sure the watch strap sits snugly one finger-width above your wrist bone, and toggle **`Heart Rate ♥`** OFF → ON in **`SETUP & SENSORS`** to re-prompt health permission. |
| **RCherry `Import via QR` doesn't recognize my watch QR** | Switch the top-left format pill on the watch's export screen to **`ZLIB Pack`** (green) and tap **`Auto`** (`3.5s` cycle). |
| **TunA or Mantis disconnects the other** | By design, only one primary bow IMU (**TunA** *or* **Mantis**) is active at a time so aim traces and shot triggers never collide. Heart monitors, Wii Balance Board, and LAN Camera run alongside either one! |
| **Arrow Flyers says `Not enough shots`** | Ensure **`Number arrows`** (`1` icon) is turned ON and arrows are plotted on the target face (not score-only keypad entries). Each shaft needs at least **`10` plotted hits across `5+` ends** (in ends with `3+` plotted hits) for a statistical verdict. |
| **Found a bug or UI glitch anywhere in RCherry?** | **Hold three fingers anywhere on the screen** (or press **`Ctrl+Shift+R`** on desktop, or open **Drawer → `Report a problem`**) to annotate a live screenshot in red ink and send or share a diagnostic report! |

---

## Part IX — Social Media Spotlights (Ready to Share)

Use or adapt these ready-made posts for Instagram, TikTok/Reels, Reddit (`r/Archery`), X/Threads, Facebook groups, or club WhatsApp/Discord channels to showcase what makes **RCherry + Archery Timer** different.

### 1. Short-Form Video / Reel Hook (Watch → Phone Offline QR Magic)
> **Visual:** Split-screen or POV on an outdoor range. Raise bow wearing Huawei Watch 5 → gold ring fills `0.00s → 3.18s` → release snap → green flash + tap `X`. Cut to tapping `Export OADF (QR Codes)` → `Auto`, holding phone over wrist, watching RCherry pills light up `1/3, 2/3, 3/3` in seconds—with Airplane Mode turned ON!  
> **Caption:**  
> No Wi-Fi on the field range? No cloud account? No problem. 🏹⌚  
> My watch automatically times every draw-to-release hold to `0.01s`, grabs my heart rate at anchor AND release, and beams the entire round straight into **RCherry** over animated compressed QR codes—100% offline.  
> Zero subscriptions. Open data (`oadf.dev`). Try it on your next session! #Archery #TargetArchery #Recurve #CompoundArchery #RCherry #ArcheryTech

### 2. The "Rogue Arrow" Carousel / Reddit Post (`r/Archery` / Club Groups)
> **Headline:** *Stop guessing which arrow in your quiver is costing you points—let math catch it.*  
> **Body:**  
> Every archer has *that* shaft you secretly distrust, but wind gusts and sight adjustments make it hard to tell whether a stray `7` was you or the arrow.  
>   
> In **RCherry**, turn on **Arrow Numbering** as you plot your ends. Behind the scenes, RCherry re-centers every end on its own group center (canceling out sight clicks and wind drift) and measures each shaft in real millimeters:  
> - **Consistent directional bias (`≥ 4 mm`)?** Usually nock indexing or vane contact—rotate the nock and re-test!  
> - **3× group-spread flyers?** Check for a bent shaft, loose point, or damaged fletching—and retire it to blank-bale duty.  
>   
> Plus, when you change limbs or brace height, RCherry versions your bow (`v1 → v2`) so past sessions keep the exact setup you shot that day. Come give it a shot at practice!

### 3. The "Grow From Beginner to Biomechanics Lab" X / Threads Post
> Most archery apps either stop at a basic calculator OR overwhelm you on day one.  
>   
> **RCherry** grows with you:  
> - **Day 1:** Drag-and-drop magnifying loupe, 100s of WA/IFAA/NFAA/AGB rounds, or 2-tap home-screen widget arrow counting.  
> - **Month 3:** Print pocket A6 paper scorecards & scan them back with AI vision + automatic row-sum verification, or stream live ends to your coach via QR code.  
> - **Year 1:** Pair a **Huawei Watch 5**, **TunA / Mantis X8** bow sensor, **BLE heart strap**, **Wii Balance Board**, and a spare downrange phone acting as an automatic **wireless spotting scope**—and scrub every shot synchronized to `t = 0` release break. 🎯  
>   
> Free, open format (`.oadf.zip`), built for archers who love the craft.

### 4. Quick Club WhatsApp / Discord Invite Blurb
> Hey team! 👋 If anyone wants a cleaner way to track indoor/outdoor rounds this season, check out **RCherry** (phone/tablet/desktop) + **Archery Timer** (Huawei Watch 5). It handles standard rounds, sight-mark history, printable A6 scorecards, live coach scoreboards, and even catches rogue flyer arrows automatically—plus your data exports cleanly in open `.oadf.zip` / CSV anytime. Ask me on the line if you want a 30-second demo!
