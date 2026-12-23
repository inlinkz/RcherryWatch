import Foundation

/**
 * Atomic JSON persistence inside the watch app's Documents directory.
 * Mirrors Huawei Watch 5 `StorageService.ets` (settings, current round, up to 25 past rounds).
 */
final class StorageService: Sendable {
    static let shared = StorageService()
    static let maxPastSessions = 25

    private let settingsFileName = "settings.json"
    private let currentSessionFileName = "current_session.json"
    private let pastSessionsFileName = "past_sessions.json"

    var documentsDirectory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
    }

    private func fileURL(_ name: String) -> URL {
        documentsDirectory.appendingPathComponent(name)
    }

    private func readJSON<T: Decodable>(_ type: T.Type, fileName: String) -> T? {
        let url = fileURL(fileName)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private func writeJSON<T: Encodable>(_ value: T, fileName: String) {
        let url = fileURL(fileName)
        do {
            try FileManager.default.createDirectory(at: documentsDirectory, withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(value)
            try data.write(to: url, options: .atomic)
        } catch {
            // Best-effort persistence on watchOS
        }
    }

    func loadSettings() -> AppSettings {
        guard var parsed = readJSON(AppSettings.self, fileName: settingsFileName) else {
            return createDefaultSettings()
        }
        parsed.arrowsPerEnd = parsed.arrowsPerEnd == 6 ? 6 : 3
        if parsed.distanceMeters <= 0 {
            parsed.distanceMeters = 18
        }
        if parsed.archerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            parsed.archerName = "archer"
        }
        return parsed
    }

    func saveSettings(_ settings: AppSettings) {
        writeJSON(settings, fileName: settingsFileName)
    }

    func loadCurrentSession(arrowsPerEnd: Int, distanceMeters: Int) -> SessionRecord {
        guard let parsed = readJSON(SessionRecord.self, fileName: currentSessionFileName) else {
            return createEmptySession(arrowsPerEnd: arrowsPerEnd, distanceMeters: distanceMeters)
        }
        return SessionRecord(
            id: parsed.id,
            startedAt: parsed.startedAt,
            arrowsPerEnd: parsed.arrowsPerEnd > 0 ? parsed.arrowsPerEnd : arrowsPerEnd,
            distanceMeters: parsed.distanceMeters > 0 ? parsed.distanceMeters : distanceMeters,
            arrows: parsed.arrows,
            heartRateSeries: parsed.heartRateSeries
        )
    }

    func saveCurrentSession(_ session: SessionRecord) {
        writeJSON(session, fileName: currentSessionFileName)
    }

    func loadPastSessions() -> [SessionRecord] {
        guard let parsed = readJSON([SessionRecord].self, fileName: pastSessionsFileName) else {
            return []
        }
        return parsed.map { sess in
            SessionRecord(
                id: sess.id,
                startedAt: sess.startedAt,
                arrowsPerEnd: sess.arrowsPerEnd > 0 ? sess.arrowsPerEnd : 3,
                distanceMeters: sess.distanceMeters > 0 ? sess.distanceMeters : 18,
                arrows: sess.arrows,
                heartRateSeries: sess.heartRateSeries
            )
        }
    }

    func archiveSession(_ session: SessionRecord) -> [SessionRecord] {
        var updated = [session]
        for existing in loadPastSessions() where updated.count < Self.maxPastSessions {
            updated.append(existing)
        }
        writeJSON(updated, fileName: pastSessionsFileName)
        return updated
    }
}
