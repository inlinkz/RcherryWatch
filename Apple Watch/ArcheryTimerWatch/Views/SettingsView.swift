import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var appState: ArcheryAppState

    private func nextSensitivity(_ current: SensitivityLevel) -> SensitivityLevel {
        switch current {
        case .LOW:    return .MEDIUM
        case .MEDIUM: return .HIGH
        case .HIGH:   return .LOW
        }
    }

    private func nextDistance(_ current: Int) -> Int {
        switch current {
        case 18: return 30
        case 30: return 50
        case 50: return 70
        default: return 18
        }
    }

    private func pillRow(
        title: String,
        value: String,
        pillColor: String,
        textColor: String = "#FFFFFF",
        action: @escaping () -> Void
    ) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 12))
                .foregroundColor(Color(hex: "#E5E7EB"))
                .lineLimit(1)
            Spacer()
            Button(action: action) {
                Text(value)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Color(hex: textColor))
                    .padding(.horizontal, 10)
                    .frame(height: 26)
                    .background(Capsule().fill(Color(hex: pillColor)))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(hex: "#18181B"))
        )
    }

    private func toggleRow(
        title: String,
        tintHex: String,
        isOn: Binding<Bool>
    ) -> some View {
        Toggle(isOn: isOn) {
            Text(title)
                .font(.system(size: 12))
                .foregroundColor(Color(hex: "#E5E7EB"))
                .lineLimit(1)
        }
        .tint(Color(hex: tintHex))
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(hex: "#18181B"))
        )
    }

    var body: some View {
        let s = appState.settings
        let t = appState.telemetry
        let hr = appState.hrStatus

        ScrollView {
            VStack(spacing: 7) {
                Text("SETUP & SENSORS")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Color(hex: "#9CA3AF"))
                    .tracking(1.0)
                    .padding(.top, 2)

                pillRow(
                    title: "Arrows / End",
                    value: "\(s.arrowsPerEnd)",
                    pillColor: "#FACC15",
                    textColor: "#000000"
                ) {
                    var next = s
                    next.arrowsPerEnd = s.arrowsPerEnd == 3 ? 6 : 3
                    appState.updateSettings(next)
                }

                pillRow(
                    title: "Distance",
                    value: "\(s.distanceMeters)m",
                    pillColor: "#7C3AED"
                ) {
                    var next = s
                    next.distanceMeters = nextDistance(s.distanceMeters)
                    appState.updateSettings(next)
                }

                pillRow(
                    title: "Watch Wrist",
                    value: s.watchHand == .BOW_HAND ? "Bow" : "String",
                    pillColor: "#2563EB"
                ) {
                    var next = s
                    next.watchHand = s.watchHand == .BOW_HAND ? .STRING_HAND : .BOW_HAND
                    appState.updateSettings(next)
                }

                pillRow(
                    title: "Release Sens.",
                    value: s.sensitivity.rawValue,
                    pillColor: "#16A34A"
                ) {
                    var next = s
                    next.sensitivity = nextSensitivity(s.sensitivity)
                    appState.updateSettings(next)
                }

                toggleRow(
                    title: "Heart Rate ♥",
                    tintHex: "#FB7185",
                    isOn: Binding(
                        get: { appState.settings.trackHeartRate },
                        set: { newVal in
                            var next = appState.settings
                            next.trackHeartRate = newVal
                            appState.updateSettings(next)
                        }
                    )
                )

                toggleRow(
                    title: "Auto Score Pad",
                    tintHex: "#FACC15",
                    isOn: Binding(
                        get: { appState.settings.autoPromptScore },
                        set: { newVal in
                            var next = appState.settings
                            next.autoPromptScore = newVal
                            appState.updateSettings(next)
                        }
                    )
                )

                toggleRow(
                    title: "Haptic Cues",
                    tintHex: "#22C55E",
                    isOn: Binding(
                        get: { appState.settings.hapticsEnabled },
                        set: { newVal in
                            var next = appState.settings
                            next.hapticsEnabled = newVal
                            appState.updateSettings(next)
                        }
                    )
                )

                // Calibration card (per active Watch Wrist)
                let activeCal = s.calibration(for: s.watchHand)
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text("CALIBRATION (\(s.watchHand == .BOW_HAND ? "BOW" : "STRING"))")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(Color(hex: "#FACC15"))
                        Spacer()
                        Text(activeCal?.anchor != nil ? "CUSTOM" : "DEFAULT")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(Color(hex: activeCal?.anchor != nil ? "#22C55E" : "#9CA3AF"))
                    }

                    if let status = appState.calibrationStatus {
                        Text(status)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(Color(hex: "#38BDF8"))
                    } else {
                        Text("Rest: \(activeCal?.rest != nil ? "OK" : "--") · Anchor: \(activeCal?.anchor != nil ? "OK" : "--")")
                            .font(.system(size: 10))
                            .foregroundColor(Color(hex: "#D1D5DB"))
                    }

                    HStack(spacing: 5) {
                        Button {
                            appState.calibrateRest()
                        } label: {
                            Text("Set Rest")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 24)
                                .background(Capsule().fill(Color(hex: "#2563EB")))
                        }
                        .buttonStyle(.plain)

                        Button {
                            appState.calibrateAnchorWithCountdown()
                        } label: {
                            Text("Anchor (3s)")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.black)
                                .frame(maxWidth: .infinity)
                                .frame(height: 24)
                                .background(Capsule().fill(Color(hex: "#FACC15")))
                        }
                        .buttonStyle(.plain)
                    }

                    if activeCal != nil {
                        Button {
                            appState.clearCalibration()
                        } label: {
                            Text("Reset Calibration")
                                .font(.system(size: 9, weight: .medium))
                                .foregroundColor(Color(hex: "#FCA5A5"))
                                .frame(maxWidth: .infinity)
                                .frame(height: 20)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(hex: "#18181B"))
                )

                // Live IMU & HR telemetry card
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("LIVE IMU & HR")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(Color(hex: "#38BDF8"))
                        Spacer()
                        Text(t.isRaised ? "ARM UP" : "REST")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(Color(hex: t.isRaised ? "#22C55E" : "#9CA3AF"))
                    }

                    Text(String(format: "LinAccel: %.2f m/s² (Pk %.1f)", t.linearAccel, t.peakAccel))
                        .font(.system(size: 10))
                        .foregroundColor(Color(hex: "#D1D5DB"))

                    Text(String(format: "Gyro: %.2f rad/s (Pk %.1f)", t.gyroMag, t.peakGyro))
                        .font(.system(size: 10))
                        .foregroundColor(Color(hex: "#D1D5DB"))

                    Text(
                        "♥ HR: \(hr.currentBpm > 0 ? "\(hr.currentBpm) bpm" : "--") · " +
                        "\(hr.sampleCount) pts (\(hr.sensorActive ? "PPG" : "SIM"))"
                    )
                    .font(.system(size: 10))
                    .foregroundColor(Color(hex: "#FB7185"))

                    HStack(spacing: 6) {
                        Button {
                            appState.resetPeaks()
                        } label: {
                            Text("Reset Pk")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(Color(hex: "#E5E7EB"))
                                .frame(maxWidth: .infinity)
                                .frame(height: 24)
                                .background(Capsule().fill(Color(hex: "#27272A")))
                        }
                        .buttonStyle(.plain)

                        Button {
                            appState.simulateShot()
                        } label: {
                            Text("Test Shot")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.black)
                                .frame(maxWidth: .infinity)
                                .frame(height: 24)
                                .background(Capsule().fill(Color(hex: "#38BDF8")))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 3)

                    Button {
                        appState.openExport(for: appState.currentSession)
                    } label: {
                        Text("Export OADF Now")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 26)
                            .background(Capsule().fill(Color(hex: "#FACC15")))
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 2)
                }
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(hex: "#0F172A"))
                )
            }
            .padding(.horizontal, 6)
            .padding(.bottom, 24)
        }
        .background(Color.black)
    }
}
