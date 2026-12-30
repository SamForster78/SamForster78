import Foundation

/// How the word list is shown. Each stage ends on the hardest one.
enum PlayMode: String, Codable, Sendable {
    case classic, missingLetters, listen

    var title: String {
        switch self {
        case .classic: "Find the words"
        case .missingLetters: "Missing vowels"
        case .listen: "Listen and find"
        }
    }

    var blurb: String {
        switch self {
        case .classic: "Loop every word on the list."
        case .missingLetters: "The vowels have gone. Work out the word, then loop it."
        case .listen: "Tap a speaker to hear a word, then loop it."
        }
    }

    var symbol: String {
        switch self {
        case .classic: "magnifyingglass"
        case .missingLetters: "character.cursor.ibeam"
        case .listen: "speaker.wave.2.fill"
        }
    }
}

struct Level: Equatable, Sendable {
    static let perStage = 5
    static let stageNames = ["Meadow", "Lagoon", "Sunset", "Jungle", "Volcano", "Galaxy"]
    static var count: Int { perStage * stageNames.count }

    var number: Int
    var mode: PlayMode
    var wordCount: Int
    var cols: Int
    var rows: Int
    var directions: [Direction]
    var seconds: Int

    var stage: Int { (number - 1) / Self.perStage }
    var stageName: String { Self.stageNames[min(stage, Self.stageNames.count - 1)] }
    var longestWord: Int { max(rows, cols) }

    static func make(_ number: Int, year: Int) -> Level {
        let number = min(max(number, 1), count)
        let stage = (number - 1) / perStage
        let step = (number - 1) % perStage
        let infant = year <= 2

        let mode: PlayMode = step == 4 ? .listen : (step == 2 ? .missingLetters : .classic)
        let cols = infant ? min(6 + (stage + 1) / 2, 8) : min((year <= 6 ? 8 : 9) + stage / 2, 11)
        // Taller than wide, so the year's longest words always fit going down.
        let rows = infant ? cols + 2 : (year <= 6 ? 13 : 14)
        let words = infant ? min(4 + stage / 2, 6) : min(5 + stage, 10)

        // Reversed words are left out for Years 1 and 2, who are still learning to read left to right.
        var directions: [Direction] = [.right, .down]
        if stage >= 1 { directions.append(.downRight) }
        if stage >= 2 && !infant { directions.append(.upRight) }
        if stage >= 3 && !infant { directions += [.left, .up] }
        if stage >= 4 && !infant { directions += [.upLeft, .downLeft] }

        var perWord = 14.0 + Double(rows * cols) / 12
        if infant { perWord *= 1.6 }
        switch mode {
        case .classic: break
        case .missingLetters: perWord *= 1.15
        case .listen: perWord *= 1.35
        }
        // Each step inside a stage is a little tighter than the one before.
        perWord *= 1.1 - 0.04 * Double(step)
        let seconds = Int((Double(words) * perWord / 5).rounded()) * 5

        return Level(number: number, mode: mode, wordCount: words, cols: cols, rows: rows, directions: directions, seconds: seconds)
    }

    /// Three stars: everything found, no hints, with a third of the time left.
    static func stars(found: Int, total: Int, hints: Int, elapsed: Double, limit: Double) -> Int {
        guard total > 0, found == total else { return 0 }
        if hints == 0 && elapsed <= limit * 2 / 3 { return 3 }
        if hints <= 1 { return 2 }
        return 1
    }
}

enum WordPicker {
    /// Picks words for a round. Struggling words come up more often, and up to a quarter
    /// of the round revises earlier years. No word may sit inside another
    /// ("though" in "although"), because then it would be in the grid twice.
    static func pick<R: RandomNumberGenerator>(
        count: Int, longest: Int, current: [String], earlier: [String] = [],
        stats: [String: WordStat], using random: inout R
    ) -> [String] {
        var chosen: [String] = []
        let revision = earlier.isEmpty ? 0 : count / 4
        take(count - revision, from: current, longest: longest, stats: stats, into: &chosen, using: &random)
        take(count - chosen.count, from: earlier, longest: longest, stats: stats, into: &chosen, using: &random)
        take(count - chosen.count, from: current, longest: longest, stats: stats, into: &chosen, using: &random)
        return chosen.shuffled(using: &random)
    }

    private static func take<R: RandomNumberGenerator>(
        _ count: Int, from pool: [String], longest: Int, stats: [String: WordStat],
        into chosen: inout [String], using random: inout R
    ) {
        var pool = pool.filter { WordText.isPlayable($0) && WordText.tiles($0).count <= longest }
        var left = count
        while left > 0 {
            pool.removeAll { word in chosen.contains { clashes(word, $0) } }
            guard !pool.isEmpty else { return }
            let weights = pool.map { stats[WordText.key($0)]?.pickWeight ?? 2 }
            var mark = Double.random(in: 0..<weights.reduce(0, +), using: &random)
            var index = pool.count - 1
            for (i, weight) in weights.enumerated() {
                mark -= weight
                if mark < 0 { index = i; break }
            }
            chosen.append(pool.remove(at: index))
            left -= 1
        }
    }

    static func clashes(_ a: String, _ b: String) -> Bool {
        let a = WordText.key(a), b = WordText.key(b)
        let (short, long) = a.count <= b.count ? (a, b) : (b, a)
        return long.contains(short) || long.contains(String(short.reversed()))
    }
}
