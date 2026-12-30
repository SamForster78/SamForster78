import Foundation

/// Spelling patterns children commonly trip over, so a parent can see that the trouble
/// is "double letters" and not just twelve unrelated words.
enum SpellingPattern: String, CaseIterable, Sendable {
    case doubles = "Double letters"
    case ieEi = "ie or ei"
    case ough = "ough and augh"
    case silent = "Silent letters"
    case tion = "Endings: tion, sion, cian"
    case able = "Endings: able, ible"
    case ance = "Endings: ance, ence, ant, ent"
    case ous = "Endings: ous"

    func matches(_ word: String) -> Bool {
        let w = WordText.key(word)
        func ends(_ list: [String]) -> Bool { list.contains { w.hasSuffix($0) } }
        switch self {
        case .doubles: return zip(w, w.dropFirst()).contains { $0 == $1 && !"aiu".contains($0) }
        case .ieEi: return w.contains("ie") || w.contains("ei")
        case .ough: return w.contains("ough") || w.contains("augh")
        case .silent: return ["kn", "gn", "wr", "mb", "rh", "isl", "sc"].contains { w.hasPrefix($0) }
            || ends(["mb", "gn", "lf"]) || ["answer", "muscle", "listening", "often", "february", "government", "yacht", "guard", "guide"].contains(w)
        case .tion: return ends(["tion", "sion", "cian", "tions", "sions"])
        case .able: return ends(["able", "ible", "ably", "ibly"])
        case .ance: return w.count > 5 && ends(["ance", "ence", "ant", "ent"])
        case .ous: return ends(["ous", "ously"])
        }
    }
}

struct PatternScore: Identifiable, Equatable, Sendable {
    var pattern: SpellingPattern
    var right: Int
    var total: Int
    var id: String { pattern.rawValue }
    var rate: Double { total == 0 ? 0 : Double(right) / Double(total) }
}

struct DirectionScore: Identifiable, Equatable, Sendable {
    var family: Direction.Family
    var seconds: Double
    var total: Int
    var id: String { family.rawValue }
}

struct WeekPoint: Identifiable, Equatable, Sendable {
    var start: Date
    var foundAlone: Double
    var spelling: Double?
    var rounds: Int
    var id: Date { start }
}

struct Insight: Identifiable, Equatable, Sendable {
    enum Tone: Sendable { case good, watch, info }
    var tone: Tone
    var symbol: String
    var text: String
    var id: String { text }
}

/// Everything on the Progress screen, worked out from the saved rounds.
struct Insights: Sendable {
    let rounds: [GameRecord]
    let stats: [String: WordStat]
    private let calendar: Calendar
    private let now: Date

    init(rounds: [GameRecord], now: Date = .now, calendar: Calendar = .current) {
        self.rounds = rounds.sorted { $0.date < $1.date }
        self.now = now
        self.calendar = calendar
        stats = Self.stats(self.rounds)
    }

    static func stats(_ rounds: [GameRecord]) -> [String: WordStat] {
        var map: [String: WordStat] = [:]
        for round in rounds {
            for result in round.words {
                let key = WordText.key(result.word)
                var stat = map[key] ?? WordStat(word: result.word)
                if result.found { stat.found += 1 } else { stat.missed += 1 }
                if result.hints > 0 { stat.hinted += 1 }
                stat.recent.append(result.found && result.hints == 0)
                stat.lastSeen = round.date
                map[key] = stat
            }
            for answer in round.spelling {
                let key = WordText.key(answer.word)
                var stat = map[key] ?? WordStat(word: answer.word)
                if answer.correct {
                    stat.spelledRight += 1
                } else {
                    stat.spelledWrong += 1
                    let slip = answer.given.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !slip.isEmpty { stat.recentSlips = Array((stat.recentSlips + [slip]).suffix(3)) }
                }
                stat.recent.append(answer.correct)
                map[key] = stat
            }
        }
        return map
    }

    // MARK: Words

    var struggling: [WordStat] {
        stats.values.filter { $0.mastery == .struggling }
            .sorted { ($0.struggle, $1.word) > ($1.struggle, $0.word) }
    }

    func count(_ mastery: WordStat.Mastery) -> Int { stats.values.filter { $0.mastery == mastery }.count }

    /// Words that used to be a struggle and are now secure or nearly there.
    var turnedAround: [WordStat] {
        stats.values
            .filter { $0.spelledWrong + $0.missed > 0 && ($0.mastery == .mastered || $0.mastery == .nearly) }
            .sorted { $0.lastSeen > $1.lastSeen }
    }

    // MARK: Totals

    var wordsFound: Int { rounds.map(\.found).reduce(0, +) }
    var secondsPlayed: Double { rounds.map(\.elapsed).reduce(0, +) }

    /// Days in a row with a round, ending today or yesterday.
    var streak: Int {
        let days = Set(rounds.map { calendar.startOfDay(for: $0.date) })
        var day = calendar.startOfDay(for: now)
        func back(_ d: Date) -> Date { calendar.date(byAdding: .day, value: -1, to: d) ?? .distantPast }
        if !days.contains(day) { day = back(day) }
        var run = 0
        while days.contains(day) { run += 1; day = back(day) }
        return run
    }

    // MARK: Trends

    var weeks: [WeekPoint] {
        let groups = Dictionary(grouping: rounds) {
            calendar.dateInterval(of: .weekOfYear, for: $0.date)?.start ?? calendar.startOfDay(for: $0.date)
        }
        return groups.map { start, list in
            let words = list.flatMap(\.words)
            let spelt = list.flatMap(\.spelling)
            return WeekPoint(
                start: start,
                foundAlone: words.isEmpty ? 0 : Double(words.filter { $0.found && $0.hints == 0 }.count) / Double(words.count),
                spelling: spelt.isEmpty ? nil : Double(spelt.filter(\.correct).count) / Double(spelt.count),
                rounds: list.count)
        }
        .sorted { $0.start < $1.start }
        .suffix(10).map { $0 }
    }

    /// Weakest first. A pattern needs four tries before it is worth showing.
    var patterns: [PatternScore] {
        SpellingPattern.allCases.compactMap { pattern in
            var right = 0, total = 0
            for round in rounds.suffix(40) {
                for word in round.words where pattern.matches(word.word) {
                    total += 1
                    if word.found && word.hints == 0 { right += 1 }
                }
                for answer in round.spelling where pattern.matches(answer.word) {
                    total += 1
                    if answer.correct { right += 1 }
                }
            }
            return total >= 4 ? PatternScore(pattern: pattern, right: right, total: total) : nil
        }
        .sorted { $0.rate < $1.rate }
    }

    /// Average seconds to find a word, by the way it runs.
    var directions: [DirectionScore] {
        let words = rounds.suffix(30).flatMap(\.words).filter(\.found)
        return Direction.Family.allCases.compactMap { family in
            let mine = words.filter { $0.direction.family == family }
            guard mine.count >= 4 else { return nil }
            return DirectionScore(family: family, seconds: mine.map(\.seconds).reduce(0, +) / Double(mine.count), total: mine.count)
        }
    }

    // MARK: Plain-English findings

    var findings: [Insight] {
        var list: [Insight] = []

        // The last five rounds against the five before them.
        if rounds.count >= 10 {
            let recent = Self.foundAloneRate(rounds.suffix(5)), before = Self.foundAloneRate(rounds.dropLast(5).suffix(5))
            let change = Int(((recent - before) * 100).rounded())
            let nowText = "\(Int((recent * 100).rounded()))%", thenText = "\(Int((before * 100).rounded()))%"
            if change >= 5 {
                list.append(.init(tone: .good, symbol: "arrow.up.right", text: "\(nowText) of words found without help in the last five rounds, up from \(thenText)."))
            } else if change <= -5 {
                list.append(.init(tone: .watch, symbol: "arrow.down.right", text: "\(nowText) of words found without help in the last five rounds, down from \(thenText). Levels get harder, so a practice round could help."))
            } else {
                list.append(.init(tone: .info, symbol: "equal", text: "Holding steady: \(nowText) of words found without help."))
            }
        }

        let answers = rounds.suffix(10).flatMap(\.spelling)
        if answers.count >= 6 {
            let right = answers.filter(\.correct).count
            let rate = Double(right) / Double(answers.count)
            list.append(.init(tone: rate >= 0.7 ? .good : .watch, symbol: "pencil.and.outline",
                              text: "Spelt \(right) of the last \(answers.count) words right from memory."))
        }

        if let weak = patterns.first, weak.rate < 0.75 {
            list.append(.init(tone: .watch, symbol: "textformat.abc", text: "Trickiest pattern: \(weak.pattern.rawValue.prefix(1).lowercased() + weak.pattern.rawValue.dropFirst()), right \(weak.right) times out of \(weak.total)."))
        }

        if let across = directions.first(where: { $0.family == .across }),
           let slow = directions.filter({ $0.family != .across }).max(by: { $0.seconds < $1.seconds }),
           slow.seconds >= across.seconds * 1.4 {
            list.append(.init(tone: .info, symbol: "arrow.down.right.and.arrow.up.left",
                              text: "\(slow.family.rawValue) words take about \(Int(slow.seconds.rounded())) seconds to find, against \(Int(across.seconds.rounded())) for words going across."))
        }

        let turned = turnedAround
        if !turned.isEmpty {
            let names = turned.prefix(3).map(\.word).joined(separator: ", ")
            list.append(.init(tone: .good, symbol: "star.fill", text: "Used to be tricky, now going well: \(names)."))
        }
        return list
    }

    static func foundAloneRate(_ rounds: some Sequence<GameRecord>) -> Double {
        let words = rounds.flatMap(\.words)
        return words.isEmpty ? 0 : Double(words.filter { $0.found && $0.hints == 0 }.count) / Double(words.count)
    }

    /// Up to three words for the memory check: the ones that went worst this round,
    /// then the ones with the weakest history.
    static func memoryWords(for round: GameRecord, stats: [String: WordStat], count: Int = 3) -> [String] {
        func trouble(_ r: WordResult) -> Double {
            (r.found ? 0 : 100) + Double(min(r.hints, 3)) * 20 + (stats[WordText.key(r.word)]?.struggle ?? 0) * 5 + min(r.seconds, 60) / 10
        }
        return round.words.sorted { trouble($0) > trouble($1) }.prefix(count).map(\.word)
    }

    /// Plain text a parent can share, for example with a teacher.
    func summary(name: String, year: Int) -> String {
        var lines = ["Spelloop report\(name.isEmpty ? "" : " for \(name)"), Year \(year)", ""]
        lines.append("Rounds played: \(rounds.count)")
        lines.append("Words found: \(wordsFound)")
        lines.append("Words mastered: \(count(.mastered))")
        if !findings.isEmpty { lines += ["", "How it is going"] + findings.map { "- \($0.text)" } }
        let tricky = struggling.prefix(10)
        if !tricky.isEmpty {
            lines += ["", "Words to practise"]
            lines += tricky.map { stat in
                let slips = stat.recentSlips.isEmpty ? "" : " (wrote: \(stat.recentSlips.joined(separator: ", ")))"
                return "- \(stat.word): \(stat.reason.prefix(1).lowercased() + stat.reason.dropFirst())\(slips)"
            }
        }
        return lines.joined(separator: "\n")
    }
}
