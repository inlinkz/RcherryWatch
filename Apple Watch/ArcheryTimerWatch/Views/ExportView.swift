import SwiftUI

struct ExportView: View {
    private static let autoCycleSeconds: TimeInterval = 3.5

    let session: SessionRecord
    let archerName: String
    let baseDirectory: URL?
    let onClose: () -> Void

    @State private var exporting = true
    @State private var bundle: OadfExportBundle?
    @State private var mode: QrExportMode = .compressedBundle
    @State private var frames: [QrChunkFrame] = []
    @State private var currentIndex: Int = 0
    @State private var autoCycle: Bool = false
    @State private var ratioLabel: String = ""
    @State private var activeMatrix: QrCodeMatrix?
    @State private var cycleTimer: Timer?

    private var activePayload: String {
        guard !frames.isEmpty else { return "OADF1Z:1/1:00000000:00" }
        let safeIdx = min(currentIndex, frames.count - 1)
        return frames[safeIdx].payload
    }

    var body: some View {
        GeometryReader { geo in
            let qrSide = max(92, min(132, min(geo.size.width - 56, geo.size.height - 62)))

            VStack(spacing: 4) {
                // Header: format switcher + frame counter + compression ratio
                HStack(spacing: 5) {
                    Button {
                        stopAutoCycle()
                        rebuildFrames(nextMode: mode.nextMode)
                    } label: {
                        Text(mode.modeLabel)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.black)
                            .padding(.horizontal, 8)
                            .frame(height: 21)
                            .background(
                                Capsule().fill(Color(hex: mode == .compressedBundle ? "#22C55E" : "#38BDF8"))
                            )
                    }
                    .buttonStyle(.plain)

                    Text("\(frames.isEmpty ? 0 : currentIndex + 1)/\(frames.count)")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundColor(Color(hex: "#FACC15"))

                    if !ratioLabel.isEmpty {
                        Text(ratioLabel)
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(Color(hex: "#4ADE80"))
                    }
                }

                if exporting {
                    Text("Compressing OADF...")
                        .font(.system(size: 11))
                        .foregroundColor(Color(hex: "#9CA3AF"))
                        .frame(height: qrSide)
                } else {
                    HStack(spacing: 4) {
                        Button {
                            stopAutoCycle()
                            prevFrame()
                        } label: {
                            Text("‹")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 22, height: 32)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(Color(hex: "#27272A"))
                                )
                        }
                        .buttonStyle(.plain)
                        .disabled(frames.count <= 1)
                        .opacity(frames.count <= 1 ? 0.35 : 1.0)

                        Group {
                            if let matrix = activeMatrix {
                                QrCodeView(matrix: matrix)
                            } else {
                                Color.white
                                    .overlay(
                                        Text("QR ERR")
                                            .font(.system(size: 9, weight: .bold))
                                            .foregroundColor(.black)
                                    )
                            }
                        }
                        .frame(width: qrSide, height: qrSide)
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .onTapGesture {
                            nextFrame()
                        }

                        Button {
                            stopAutoCycle()
                            nextFrame()
                        } label: {
                            Text("›")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 22, height: 32)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(Color(hex: "#27272A"))
                                )
                        }
                        .buttonStyle(.plain)
                        .disabled(frames.count <= 1)
                        .opacity(frames.count <= 1 ? 0.35 : 1.0)
                    }
                }

                // Bottom controls: Auto + Done
                HStack(spacing: 8) {
                    if !exporting {
                        Button {
                            toggleAutoCycle()
                        } label: {
                            Text(autoCycle ? "Stop" : "Auto")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(autoCycle ? .black : Color(hex: "#E5E7EB"))
                                .padding(.horizontal, 12)
                                .frame(height: 23)
                                .background(
                                    Capsule().fill(Color(hex: autoCycle ? "#22C55E" : "#27272A"))
                                )
                        }
                        .buttonStyle(.plain)
                        .disabled(frames.count <= 1)
                        .opacity(frames.count <= 1 ? 0.45 : 1.0)
                    }

                    Button {
                        stopAutoCycle()
                        onClose()
                    } label: {
                        Text("Done")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.black)
                            .padding(.horizontal, 14)
                            .frame(height: 23)
                            .background(Capsule().fill(Color(hex: "#FACC15")))
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 4)
            .padding(.vertical, 6)
            .background(Color.black)
        }
        .ignoresSafeArea()
        .onAppear {
            prepareExport()
        }
        .onDisappear {
            stopAutoCycle()
        }
    }

    private func prepareExport() {
        let targetSession = session
        let name = archerName
        let baseDir = baseDirectory

        Task.detached(priority: .userInitiated) {
            let result = OadfExportService.writeOadfToStorage(
                baseDirectory: baseDir,
                session: targetSession,
                archerName: name
            )
            let builtFrames = OadfQrEncoder.encodeBundle(result, mode: .compressedBundle)
            let firstMatrix = builtFrames.first.flatMap { try? QrCodeGenerator.encode($0.payload, ecc: .low) }

            await MainActor.run {
                bundle = result
                mode = .compressedBundle
                frames = builtFrames
                currentIndex = 0
                activeMatrix = firstMatrix
                ratioLabel = computeRatioLabel(for: builtFrames)
                exporting = false
            }
        }
    }

    private func rebuildFrames(nextMode: QrExportMode) {
        mode = nextMode
        currentIndex = 0
        guard let bundle else {
            frames = []
            ratioLabel = ""
            activeMatrix = nil
            return
        }
        let built = OadfQrEncoder.encodeBundle(bundle, mode: nextMode)
        frames = built
        ratioLabel = computeRatioLabel(for: built)
        refreshMatrix()
    }

    private func computeRatioLabel(for built: [QrChunkFrame]) -> String {
        guard let first = built.first, first.compressed, first.rawBytes > 0 else {
            return ""
        }
        let pct = max(1, Int(((1.0 - Double(first.encodedBytes) / Double(first.rawBytes)) * 100.0).rounded()))
        return "-\(pct)%"
    }

    private func refreshMatrix() {
        guard !frames.isEmpty else {
            activeMatrix = nil
            return
        }
        let payload = activePayload
        activeMatrix = try? QrCodeGenerator.encode(payload, ecc: .low)
    }

    private func nextFrame() {
        guard frames.count > 1 else { return }
        currentIndex = (currentIndex + 1) % frames.count
        refreshMatrix()
    }

    private func prevFrame() {
        guard frames.count > 1 else { return }
        currentIndex = (currentIndex - 1 + frames.count) % frames.count
        refreshMatrix()
    }

    private func toggleAutoCycle() {
        if autoCycle {
            stopAutoCycle()
        } else {
            autoCycle = true
            cycleTimer = Timer.scheduledTimer(withTimeInterval: Self.autoCycleSeconds, repeats: true) { _ in
                Task { @MainActor in
                    nextFrame()
                }
            }
        }
    }

    private func stopAutoCycle() {
        cycleTimer?.invalidate()
        cycleTimer = nil
        autoCycle = false
    }
}
