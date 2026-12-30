import Foundation
import Observation

enum LetterCase: String, Codable, CaseIterable {
    case automatic = "Match the year", capitals = "Capitals", lower = "Lower case"
}

/// Everything that is saved. It all stays in one file on the device.
@MainActor
@Observable
final class PlayerStore {
    private struct Saved: Codable {
        var childName = ""
        var year = 3
        var timerOn = true
        var soundsOn = true
        var letterCase = LetterCase.automatic
        var schoolWords: [String] = []
        var parentCode: String?
        var rounds: [GameRecord] = []
    }

    var childName = "" { didSet { save() } }
    var year = 3 { didSet { save() } }
    var timerOn = true { didSet { save() } }
    var soundsOn = true { didSet { save() } }
    var letterCase = LetterCase.automatic { didSet { save() } }
    var schoolWords: [String] = [] { didSet { save() } }
    var parentCode: String? { didSet { save() } }
    private(set) var rounds: [GameRecord] = []
    private(set) var insights = Insights(rounds: [])
    /// False if the last save failed, for example because the device is full.
    private(set) var lastSaveWorked = true

    @ObservationIgnored private let file: URL
    @ObservationIgnored private var loading = false

    init(file: URL? = nil) {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first ?? FileManager.default.temporaryDirectory
        self.file = file ?? base.appendingPathComponent("Spelloop/progress.json")
        load()
    }

    /// Capitals suit a grid, but Years 1 and 2 are still learning to read lower case.
    var showsLowerCase: Bool {
        switch letterCase {
        case .automatic: year <= 2
        case .capitals: false
        case .lower: true
        }
    }

    func bestStars(_ level: Int) -> Int {
        rounds.filter { $0.year == year && $0.level == level }.map(\.stars).max() ?? 0
    }

    func isCompleted(_ level: Int) -> Bool {
        rounds.contains { $0.year == year && $0.level == level && $0.completed }
    }

    /// The first level that has not been finished yet for this school year.
    var nextLevel: Int {
        let done = Set(rounds.filter { $0.year == year && $0.completed }.compactMap(\.level))
        return min((done.max() ?? 0) + 1, Level.count)
    }

    func record(_ round: GameRecord) {
        rounds.append(round)
        refresh()
    }

    func addSpelling(_ answers: [SpellResult], to id: UUID) {
        guard let index = rounds.firstIndex(where: { $0.id == id }) else { return }
        rounds[index].spelling = answers
        refresh()
    }

    func clearProgress() {
        rounds = []
        refresh()
    }

    private func refresh() {
        insights = Insights(rounds: rounds)
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: file) else { return }
        guard let saved = try? Self.decoder.decode(Saved.self, from: data) else {
            // Never overwrite a file that cannot be read. Move it aside so it can be recovered.
            let aside = file.deletingPathExtension().appendingPathExtension("unreadable.json")
            try? FileManager.default.removeItem(at: aside)
            try? FileManager.default.moveItem(at: file, to: aside)
            return
        }
        loading = true
        childName = saved.childName
        year = min(max(saved.year, 1), 11)
        timerOn = saved.timerOn
        soundsOn = saved.soundsOn
        letterCase = saved.letterCase
        schoolWords = saved.schoolWords
        parentCode = saved.parentCode
        rounds = saved.rounds
        insights = Insights(rounds: rounds)
        loading = false
    }

    private func save() {
        guard !loading else { return }
        let saved = Saved(childName: childName, year: year, timerOn: timerOn, soundsOn: soundsOn, letterCase: letterCase,
                          schoolWords: schoolWords, parentCode: parentCode, rounds: rounds)
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Self.encoder.encode(saved).write(to: file, options: .atomic)
            lastSaveWorked = true
        } catch {
            lastSaveWorked = false
        }
    }

    private static let encoder: JSONEncoder = { let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; return e }()
    private static let decoder: JSONDecoder = { let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d }()

    #if DEBUG
    /// Made-up history for screenshots.
    func seedForScreenshots(words: [String]) {
        loading = true
        childName = "Ella"
        year = 3
        schoolWords = ["island", "museum", "answer", "castle", "listen", "whistle"]
        rounds = []
        loading = false
        var random = SeededRandom(seed: 11)
        let tricky = ["believe": "beleive", "February": "Febuary", "accident": "acident", "business": "buisness"]
        let normal = words.filter { WordText.isPlayable($0) && tricky[$0] == nil }
        for i in 0..<24 {
            let skill = 0.70 + Double(i) * 0.012
            var list = Array(normal.shuffled(using: &random).prefix(5))
            list[0] = tricky.keys.sorted()[i % 4]
            let results = list.map { word in
                let hard = tricky[word] != nil
                let found = Double.random(in: 0...1, using: &random) < (hard ? skill - 0.12 : skill + 0.12)
                let direction: Direction = [.right, .down, .downRight, .right].randomElement(using: &random)!
                return WordResult(word: word, found: found, seconds: Double.random(in: 6...14, using: &random) * (direction == .downRight ? 2 : 1),
                                  hints: hard && Bool.random(using: &random) ? 1 : 0, direction: direction)
            }
            let spelt = list.prefix(3).map { word in
                let right = Double.random(in: 0...1, using: &random) < (tricky[word] != nil ? 0.35 + Double(i) * 0.012 : 0.70 + Double(i) * 0.01)
                return SpellResult(word: word, given: right ? word : (tricky[word] ?? String(word.dropLast())))
            }
            let done = results.allSatisfy(\.found)
            rounds.append(GameRecord(date: Date().addingTimeInterval(Double(i - 23) * 1.7 * 86_400), year: 3, level: 1 + i / 3, mode: .classic,
                                     elapsed: 85, limit: 130, words: results, spelling: spelt, stars: done ? 2 + i % 2 : 0))
        }
        // Finish every level up to the current one, so the map looks played.
        for level in 1...7 {
            let list = normal.shuffled(using: &random).prefix(4)
            rounds.append(GameRecord(date: Date().addingTimeInterval(-3600 * Double(9 - level)), year: 3, level: level, mode: .classic, elapsed: 70, limit: 130,
                                     words: list.map { WordResult(word: $0, found: true, seconds: 9, hints: 0, direction: .right) }, stars: level % 3 == 0 ? 2 : 3))
        }
        insights = Insights(rounds: rounds)
    }
    #endif
}
