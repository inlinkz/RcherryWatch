import SwiftUI

@main
struct ArcheryTimerApp: App {
    @StateObject private var appState = ArcheryAppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .preferredColorScheme(.dark)
        }
    }
}
