import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var appState: ArcheryAppState

    private func formatDate(_ tsMs: Int64) -> String {
        let date = Date(timeIntervalSince1970: Double(tsMs) / 1000.0)
        let comps = Calendar.current.dateComponents([.month, .day, .hour, .minute], from: date)
        let mo = comps.month ?? 1
        let d = comps.day ?? 1
        let h = String(format: "%02d", comps.hour ?? 0)
        let mi = String(format: "%02d", comps.minute ?? 0)
        return "\(mo)/\(d) \(h):\(mi)"
    }

    @ViewBuilder
    private func arrowBadge(_ arrow: ArrowRecord) -> some View {
        let opt = getScoreOption(label: arrow.scoreLabel)
        let hrBpm = arrow.hrAtReleaseBpm > 0 ? arrow.hrAtReleaseBpm : arrow.hrAtDrawBpm
        VStack(spacing: 1) {
            Text(arrow.scoreLabel)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(Color(hex: opt.textColor))
                .frame(width: 24, height: 24)
                .background(Circle().fill(Color(hex: opt.bgColor)))
            Text(formatDrawTimeShort(arrow.drawTimeMs))
                .font(.system(size: 8))
                .foregroundColor(Color(hex: "#9CA3AF"))
            if hrBpm > 0 {
                Text("♥\(hrBpm)")
                    .font(.system(size: 8))
                    .foregroundColor(Color(hex: "#FB7185"))
            }
        }
    }

    @ViewBuilder
    private func endCard(_ summary: EndSummary) -> some View {
        let columns = [GridItem(.adaptive(minimum: 32), spacing: 4, alignment: .leading)]
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("End \(summary.endNumber)")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(Color(hex: "#E5E7EB"))
                Spacer()
                Text(
                    summary.avgHrBpm > 0
                        ? "\(summary.totalScore)p · \(formatDrawTimeShort(summary.avgDrawTimeMs)) · ♥\(summary.avgHrBpm)"
                        : "\(summary.totalScore) pts · \(formatDrawTimeShort(summary.avgDrawTimeMs))"
                )
                .font(.system(size: 10))
                .foregroundColor(Color(hex: "#FACC15"))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            }

            LazyVGrid(columns: columns, alignment: .leading, spacing: 6) {
                ForEach(summary.arrows) { arrow in
                    arrowBadge(arrow)
                }
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(hex: "#18181B"))
        )
    }

    var body: some View {
        let stats = appState.currentStats
        let ends = groupArrowsByEnd(
            arrows: appState.currentSession.arrows,
            arrowsPerEnd: appState.currentSession.arrowsPerEnd
        ).reversed()

        ScrollView {
            VStack(spacing: 8) {
                Text("SESSION LOG")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Color(hex: "#9CA3AF"))
                    .tracking(1.0)
                    .padding(.top, 2)

                // Current session summary card
                VStack(spacing: 3) {
                    HStack(alignment: .lastTextBaseline, spacing: 3) {
                        Text("\(stats.totalScore)")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("/ \(stats.maxPossibleScore)")
                            .font(.system(size: 13))
                            .foregroundColor(Color(hex: "#9CA3AF"))
                    }

                    Text("Avg \(formatDrawTime(stats.avgDrawTimeMs)) · \(stats.xCount)X · \(stats.arrowCount) arr")
                        .font(.system(size: 10))
                        .foregroundColor(Color(hex: "#38BDF8"))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    if stats.avgHrBpm > 0 {
                        Text("♥ Avg \(stats.avgHrBpm) bpm (\(stats.minHrBpm)–\(stats.maxHrBpm))")
                            .font(.system(size: 10))
                            .foregroundColor(Color(hex: "#FB7185"))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }

                    if stats.arrowCount > 0 {
                        Text("Draw \(formatDrawTimeShort(stats.minDrawTimeMs)) – \(formatDrawTimeShort(stats.maxDrawTimeMs))")
                            .font(.system(size: 10))
                            .foregroundColor(Color(hex: "#9CA3AF"))
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(10)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color(hex: "#111827"))
                )

                // Primary OADF QR Export button
                Button {
                    appState.openExport(for: appState.currentSession)
                } label: {
                    Text("Export OADF (QR Codes)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 30)
                        .background(Capsule().fill(Color(hex: "#38BDF8")))
                }
                .buttonStyle(.plain)

                // Secondary actions
                HStack(spacing: 6) {
                    Button {
                        appState.undoLastArrow()
                    } label: {
                        Text("Undo Last")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(Color(hex: "#FCA5A5"))
                            .frame(maxWidth: .infinity)
                            .frame(height: 26)
                            .background(Capsule().fill(Color(hex: "#27272A")))
                    }
                    .buttonStyle(.plain)
                    .disabled(appState.currentSession.arrows.isEmpty)
                    .opacity(appState.currentSession.arrows.isEmpty ? 0.45 : 1.0)

                    Button {
                        appState.startNewSession()
                    } label: {
                        Text("New Round")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 26)
                            .background(Capsule().fill(Color(hex: "#FACC15")))
                    }
                    .buttonStyle(.plain)
                }

                // Ends breakdown (newest first)
                if appState.currentSession.arrows.isEmpty {
                    Text("No arrows logged yet.\nRaise bow & draw to auto-track!")
                        .font(.system(size: 11))
                        .foregroundColor(Color(hex: "#6B7280"))
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 10)
                } else {
                    ForEach(Array(ends)) { summary in
                        endCard(summary)
                    }
                }

                // Archived sessions
                if !appState.pastSessions.isEmpty {
                    Text("PAST ROUNDS (TAP TO EXPORT)")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(Color(hex: "#9CA3AF"))
                        .padding(.top, 6)

                    ForEach(appState.pastSessions) { sess in
                        let sessStats = computeSessionStats(sess)
                        Button {
                            appState.openExport(for: sess)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(formatDate(sess.startedAt))
                                        .font(.system(size: 11))
                                        .foregroundColor(Color(hex: "#D1D5DB"))
                                    Text(
                                        "\(sess.arrows.count) arr · \(formatDrawTimeShort(sessStats.avgDrawTimeMs))" +
                                        (sessStats.avgHrBpm > 0 ? " · ♥\(sessStats.avgHrBpm)" : "")
                                    )
                                    .font(.system(size: 9))
                                    .foregroundColor(Color(hex: "#9CA3AF"))
                                }
                                Spacer()
                                Text("\(sessStats.totalScore)")
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundColor(Color(hex: "#FACC15"))
                            }
                            .padding(10)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Color(hex: "#18181B"))
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 6)
            .padding(.bottom, 24)
        }
        .background(Color.black)
    }
}
