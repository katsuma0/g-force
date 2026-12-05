import Foundation
import Observation

struct ScoreEntry: Codable, Identifiable, Equatable {
    var id = UUID()
    var g: Double
    var date: Date
}

@Observable
final class ScoreStore {
    private static let boardKey = "leaderboard"
    private static let recordKey = "allTimeRecord"

    private let defaults: UserDefaults
    let maxEntries: Int

    private(set) var entries: [ScoreEntry]
    private(set) var record: Double

    init(defaults: UserDefaults = .standard, maxEntries: Int = 10) {
        self.defaults = defaults
        self.maxEntries = maxEntries
        if let data = defaults.data(forKey: Self.boardKey),
           let saved = try? JSONDecoder().decode([ScoreEntry].self, from: data) {
            entries = saved.sorted { $0.g > $1.g }
        } else {
            entries = []
        }
        record = defaults.double(forKey: Self.recordKey)
    }

    /// Adds a challenge result. Returns its 1-based rank, or nil if it didn't make the board.
    @discardableResult
    func submit(_ g: Double, date: Date = Date()) -> Int? {
        let entry = ScoreEntry(g: g, date: date)
        var board = entries
        board.append(entry)
        board.sort { $0.g > $1.g }
        board = Array(board.prefix(maxEntries))
        entries = board
        save()
        updateRecord(g)
        return board.firstIndex(where: { $0.id == entry.id }).map { $0 + 1 }
    }

    /// Any reading, challenge or not, can set the all-time record. Returns true on a new record.
    @discardableResult
    func updateRecord(_ g: Double) -> Bool {
        guard g > record else { return false }
        record = g
        defaults.set(g, forKey: Self.recordKey)
        return true
    }

    func clear() {
        entries = []
        record = 0
        defaults.removeObject(forKey: Self.boardKey)
        defaults.removeObject(forKey: Self.recordKey)
    }

    private func save() {
        if let data = try? JSONEncoder().encode(entries) {
            defaults.set(data, forKey: Self.boardKey)
        }
    }
}
