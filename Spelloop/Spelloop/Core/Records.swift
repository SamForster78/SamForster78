import Foundation

struct WordResult: Codable, Equatable, Sendable {
    var word: String
    var found: Bool
    /// Time since the previous find (or the start), so slow words show up.
    var seconds: Double
    var hints: Int
    var direction: Direction
}

struct SpellResult: Codable, Equatable, Sendable {
    var word: String
    var given: String
    var correct: Bool { WordText.sameSpelling(given, word) }
}

struct GameRecord: Codable, Identifiable, Equatable, Sendable {
    var id = UUID()
    var date: Date
    var year: Int
    /// Nil for a practice round.
    var level: Int?
    var mode: PlayMode
    var elapsed: Double
    /// Nil when the timer was switched off.
    var limit: Double?
    var words: [WordResult]
    var spelling: [SpellResult] = []
    var stars: Int

    var found: Int { words.filter(\.found).count }
    var hints: Int { words.map(\.hints).reduce(0, +) }
    var foundAlone: Int { words.filter { $0.found && $0.hints == 0 }.count }
    var completed: Bool { !words.isEmpty && found == words.count }
}

/// What is known about one word, from every round it has been in.
struct WordStat: Identifiable, Equatable, Sendable {
    enum Mastery: String, CaseIterable, Sendable {
        case mastered = "Mastered", nearly = "Nearly there", learning = "Learning", struggling = "Struggling"
    }

    var word: String
    var found = 0
    var missed = 0
    var hinted = 0
    var spelledRight = 0
    var spelledWrong = 0
    /// Newest last. Only the most recent few are kept.
    var recentSlips: [String] = []
    /// Newest last: true for a clean find or a right spelling, false for a slip.
    var recent: [Bool] = []
    var lastSeen: Date = .distantPast

    var id: String { WordText.key(word) }
    var seen: Int { found + missed }

    /// 0 is secure. Spelling it wrong from memory counts most, because finding a word
    /// that is printed on the list does not prove a child can spell it.
    var struggle: Double {
        let raw = Double(spelledWrong) * 3 + Double(missed) * 2 + Double(hinted)
        guard raw > 0 else { return 0 }
        let cleanRun = recent.reversed().prefix { $0 }.count
        return raw * pow(0.6, Double(cleanRun))
    }

    var mastery: Mastery {
        if struggle >= 2 { return .struggling }
        let cleanRun = recent.reversed().prefix { $0 }.count
        if spelledRight >= 1 && cleanRun >= 3 { return .mastered }
        if cleanRun >= 2 { return .nearly }
        return .learning
    }

    var pickWeight: Double {
        switch mastery {
        case .struggling: 4 + min(struggle, 8)
        case .learning: 3
        case .nearly: 1.5
        case .mastered: 0.6
        }
    }

    var reason: String {
        var parts: [String] = []
        if spelledWrong > 0 { parts.append("spelt wrong \(Self.times(spelledWrong))") }
        if missed > 0 { parts.append("not found \(Self.times(missed))") }
        if hinted > 0 { parts.append("needed a hint \(Self.times(hinted))") }
        let text = parts.joined(separator: ", ")
        return text.prefix(1).uppercased() + text.dropFirst()
    }

    static func times(_ n: Int) -> String { n == 1 ? "once" : (n == 2 ? "twice" : "\(n) times") }
}
