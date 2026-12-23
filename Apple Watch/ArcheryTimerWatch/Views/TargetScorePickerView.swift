import SwiftUI

struct TargetScorePickerView: View {
    let pendingShot: PendingShot
    let endNumber: Int
    let arrowInEnd: Int
    let arrowsPerEnd: Int
    let onSelectScore: (ScoreOption) -> Void
    let onDiscard: () -> Void

    @ViewBuilder
    private func scoreChip(_ option: ScoreOption, diameter: CGFloat) -> some View {
        Button {
            onSelectScore(option)
        } label: {
            Text(option.label)
                .font(.system(size: option.label.count > 1 ? 12 : 14, weight: .bold))
                .foregroundColor(Color(hex: option.textColor))
                .frame(width: diameter, height: diameter)
                .background(
                    Circle().fill(Color(hex: option.bgColor))
                )
                .overlay(
                    Circle().stroke(Color(hex: option.borderColor), lineWidth: 1.5)
                )
        }
        .buttonStyle(.plain)
    }

    var body: some View {
        GeometryReader { geo in
            let chipSize = max(28, min(35, (geo.size.width - 34) / 4))
            let hrBpm = pendingShot.hrAtReleaseBpm > 0 ? pendingShot.hrAtReleaseBpm : pendingShot.hrAtDrawBpm

            VStack(spacing: 4) {
                Text("END \(endNumber) · ARROW \(arrowInEnd)/\(arrowsPerEnd)")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundColor(Color(hex: "#9CA3AF"))
                    .tracking(0.6)

                HStack(spacing: 5) {
                    Text(formatDrawTime(pendingShot.drawTimeMs))
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(Color(hex: "#FACC15"))

                    if hrBpm > 0 {
                        Text("♥ \(hrBpm)")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(Color(hex: "#FB7185"))
                    }

                    Text(pendingShot.autoDetected ? "AUTO" : "MANUAL")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(Color(hex: pendingShot.autoDetected ? "#22C55E" : "#38BDF8"))
                        )
                }

                // Row 1: Gold (X, 10, 9)
                HStack(spacing: 6) {
                    scoreChip(TARGET_SCORE_OPTIONS[0], diameter: chipSize)
                    scoreChip(TARGET_SCORE_OPTIONS[1], diameter: chipSize)
                    scoreChip(TARGET_SCORE_OPTIONS[2], diameter: chipSize)
                }

                // Row 2: Red (8, 7) + Blue (6, 5)
                HStack(spacing: 4) {
                    scoreChip(TARGET_SCORE_OPTIONS[3], diameter: chipSize)
                    scoreChip(TARGET_SCORE_OPTIONS[4], diameter: chipSize)
                    scoreChip(TARGET_SCORE_OPTIONS[5], diameter: chipSize)
                    scoreChip(TARGET_SCORE_OPTIONS[6], diameter: chipSize)
                }

                // Row 3: Black (4, 3) + White (2, 1)
                HStack(spacing: 4) {
                    scoreChip(TARGET_SCORE_OPTIONS[7], diameter: chipSize)
                    scoreChip(TARGET_SCORE_OPTIONS[8], diameter: chipSize)
                    scoreChip(TARGET_SCORE_OPTIONS[9], diameter: chipSize)
                    scoreChip(TARGET_SCORE_OPTIONS[10], diameter: chipSize)
                }

                // Row 4: Miss + Discard
                HStack(spacing: 8) {
                    Button {
                        onSelectScore(TARGET_SCORE_OPTIONS[11])
                    } label: {
                        Text("M (0)")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 12)
                            .frame(height: 25)
                            .background(Capsule().fill(Color(hex: "#4B5563")))
                    }
                    .buttonStyle(.plain)

                    Button {
                        onDiscard()
                    } label: {
                        Text("Discard")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(Color(hex: "#FCA5A5"))
                            .padding(.horizontal, 12)
                            .frame(height: 25)
                            .background(Capsule().fill(Color(hex: "#27272A")))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 2)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 6)
            .padding(.vertical, 8)
            .background(Color.black)
        }
        .ignoresSafeArea()
    }
}
