import WatchKit

/**
 * Tactile feedback cues matching Huawei Watch 5 `HapticService.ets`:
 *   - Draw locked -> subtle rising cue
 *   - Shot released -> crisp confirmation cue
 *   - Score logged -> light click
 */
enum HapticService {
    @MainActor
    static func onDrawLocked(enabled: Bool) {
        guard enabled else { return }
        WKInterfaceDevice.current().play(.directionUp)
    }

    @MainActor
    static func onShotReleased(enabled: Bool) {
        guard enabled else { return }
        WKInterfaceDevice.current().play(.success)
    }

    @MainActor
    static func onScoreLogged(enabled: Bool) {
        guard enabled else { return }
        WKInterfaceDevice.current().play(.click)
    }
}
