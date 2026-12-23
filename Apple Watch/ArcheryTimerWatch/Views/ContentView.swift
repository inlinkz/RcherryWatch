import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var appState: ArcheryAppState

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            TabView(selection: $appState.activePage) {
                ShootDashboardView()
                    .tag(0)

                HistoryView()
                    .tag(1)

                SettingsView()
                    .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .automatic))

            if appState.showScorePicker {
                TargetScorePickerView(
                    pendingShot: appState.activePendingShot,
                    endNumber: appState.currentEndNumber,
                    arrowInEnd: appState.nextArrowInEnd,
                    arrowsPerEnd: appState.currentSession.arrowsPerEnd,
                    onSelectScore: { option in
                        appState.logScoreForPending(option)
                    },
                    onDiscard: {
                        appState.discardPendingShot()
                    }
                )
                .transition(.opacity)
            }

            if let exportSession = appState.exportTargetSession {
                ExportView(
                    session: exportSession,
                    archerName: appState.settings.archerName,
                    baseDirectory: appState.documentsDirectory,
                    onClose: {
                        appState.closeExport()
                    }
                )
                .transition(.opacity)
            }
        }
        .background(Color.black)
        .onAppear {
            appState.onAppear()
        }
    }
}
