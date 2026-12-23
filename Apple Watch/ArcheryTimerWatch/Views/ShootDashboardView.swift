import SwiftUI

struct ShootDashboardView: View {
    @EnvironmentObject private var appState: ArcheryAppState

    var body: some View {
        let stats = appState.currentStats
        let ringColor = Color(hex: appState.ringColorHex)
        let isHolding = appState.detectorState == .HOLDING
        let displayMs = isHolding ? appState.liveDrawMs : appState.lastShotMs

        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 3) {
                // Status + live heart rate
                HStack(spacing: 6) {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(ringColor)
                            .frame(width: 6, height: 6)
                        Text(appState.statusLabel)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(ringColor)
                            .tracking(0.5)
                    }

                    if appState.settings.trackHeartRate {
                        Text(appState.hrStatus.currentBpm > 0 ? "♥ \(appState.hrStatus.currentBpm)" : "♥ --")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(Color(hex: "#FB7185"))
                    }
                }

                // Primary Draw -> Release Stopwatch
                Text(formatDrawTime(displayMs))
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(isHolding ? Color(hex: "#FACC15") : .white)
                    .minimumScaleFactor(0.75)
                    .lineLimit(1)

                Text(
                    isHolding
                        ? "Holding at anchor..."
                        : (appState.lastShotMs > 0 ? "Last draw → release" : "Raise bow & draw")
                )
                .font(.system(size: 10))
                .foregroundColor(Color(hex: "#9CA3AF"))
                .lineLimit(1)

                // Current end arrow badges
                HStack(spacing: 4) {
                    let endArrows = appState.currentEndArrows
                    if endArrows.isEmpty {
                        Text("End \(appState.currentEndNumber) · 0/\(appState.currentSession.arrowsPerEnd)")
                            .font(.system(size: 10))
                            .foregroundColor(Color(hex: "#6B7280"))
                    } else {
                        ForEach(endArrows) { arr in
                            let opt = getScoreOption(label: arr.scoreLabel)
                            Text(arr.scoreLabel)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(Color(hex: opt.textColor))
                                .frame(width: 20, height: 20)
                                .background(Circle().fill(Color(hex: opt.bgColor)))
                        }
                    }
                }
                .frame(height: 22)

                // Running round score + average draw time
                HStack(spacing: 8) {
                    Text("Score \(stats.totalScore)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Color(hex: "#E5E7EB"))

                    Text("Avg \(formatDrawTimeShort(stats.avgDrawTimeMs))")
                        .font(.system(size: 11))
                        .foregroundColor(Color(hex: "#38BDF8"))
                }

                // Bottom controls
                HStack(spacing: 6) {
                    Button {
                        appState.toggleTracking()
                    } label: {
                        Text(appState.trackingActive ? "Pause" : "Arm")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .frame(height: 26)
                            .background(
                                Capsule().fill(Color(hex: appState.trackingActive ? "#27272A" : "#16A34A"))
                            )
                    }
                    .buttonStyle(.plain)

                    Button {
                        appState.showScorePicker = true
                    } label: {
                        Text(appState.pendingQueue.isEmpty ? "+ Score" : "Score (\(appState.pendingQueue.count))")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.black)
                            .padding(.horizontal, 12)
                            .frame(height: 26)
                            .background(Capsule().fill(Color(hex: "#FACC15")))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 3)
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 10)
        }
    }
}
