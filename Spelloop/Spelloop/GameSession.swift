import Foundation
import Observation

/// One puzzle being played.
@MainActor
@Observable
final class GameSession: Identifiable {
    enum Phase: Equatable { case playing, paused, won, timeUp }

    struct Found: Identifiable, Equatable {
        var placement: Placement
        var colour: Int
        var id: String { placement.word }
    }

    let id = UUID()
    let title: String
    let level: Int?
    let stage: Int
    let mode: PlayMode
    let year: Int
    let limit: Double?
    let puzzle: Puzzle

    private(set) var phase: Phase = .playing
    private(set) var elapsed: Double = 0
    private(set) var found: [Found] = []
    private(set) var selection: [Cell] = []
    private(set) var anchor: Cell?
    private(set) var hints: [String: Int] = [:]
    private(set) var hintCell: Cell?
    /// Goes up on every wrong loop, so the board can shake.
    private(set) var misses = 0
    var target: String?

    @ObservationIgnored private var results: [String: WordResult] = [:]
    @ObservationIgnored private var lastFind: Double = 0
    @ObservationIgnored private var ticker: Task<Void, Never>?

    init(title: String, level: Int?, stage: Int, mode: PlayMode, year: Int, limit: Double?, puzzle: Puzzle) {
        self.title = title
        self.level = level
        self.stage = stage
        self.mode = mode
        self.year = year
        self.limit = limit
        self.puzzle = puzzle
    }

    var words: [String] { puzzle.placements.map(\.word) }
    var remaining: Double? { limit.map { max($0 - elapsed, 0) } }
    var hintsUsed: Int { hints.values.reduce(0, +) }

    func isFound(_ word: String) -> Bool { found.contains { $0.placement.word == word } }
    func colour(of word: String) -> Int? { found.first { $0.placement.word == word }?.colour }

    /// What the list shows for a word that has not been found yet.
    func clue(for word: String) -> String {
        if isFound(word) || phase == .timeUp || hints[word] != nil { return word }
        switch mode {
        case .classic: return word
        case .missingLetters: return WordText.gapped(word)
        case .listen: return String(repeating: "•", count: WordText.tiles(word).count)
        }
    }

    // MARK: Clock

    func start() {
        guard ticker == nil else { return }
        ticker = Task { [weak self] in
            var last = Date()
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(200))
                let now = Date()
                guard let self else { return }
                self.tick(min(now.timeIntervalSince(last), 0.5))
                last = now
            }
        }
    }

    func stop() {
        ticker?.cancel()
        ticker = nil
    }

    private func tick(_ seconds: Double) {
        guard phase == .playing else { return }
        elapsed += seconds
        if let limit, elapsed >= limit {
            elapsed = limit
            clearSelection()
            phase = .timeUp
            Speaker.shared.play(.timeup)
        }
    }

    func pause() {
        guard phase == .playing else { return }
        clearSelection()
        phase = .paused
    }

    func resume() { if phase == .paused { phase = .playing } }

    // MARK: Looping words

    /// A drag, measured in tiles from the centre of the first tile.
    func drag(from start: Cell, rowOffset: Double, colOffset: Double) {
        guard phase == .playing, puzzle.contains(start) else { return }
        let path = puzzle.path(from: start, rowOffset: rowOffset, colOffset: colOffset)
        if path != selection { selection = path }
    }

    func endDrag() {
        guard phase == .playing, !selection.isEmpty else { return clearSelection() }
        if selection.count > 1 {
            anchor = nil
            submit(selection)
        } else {
            tap(selection[0])
        }
    }

    /// Tapping the first letter and then the last works too, for children who find dragging hard.
    private func tap(_ cell: Cell) {
        guard let from = anchor, from != cell else {
            anchor = anchor == cell ? nil : cell
            selection = []
            return
        }
        let path = puzzle.path(from: from, rowOffset: Double(cell.row - from.row), colOffset: Double(cell.col - from.col))
        if path.last == cell {
            anchor = nil
            submit(path)
        } else {
            anchor = cell
            selection = []
        }
    }

    private func submit(_ path: [Cell]) {
        selection = []
        guard let hit = puzzle.match(path), !isFound(hit.word) else {
            misses += 1
            Speaker.shared.play(.miss)
            return
        }
        loop(hit)
        Speaker.shared.play(phase == .won ? .win : .found)
        if Speaker.shared.effectsOn { Speaker.shared.speak(hit.word) }
    }

    private func loop(_ hit: Placement) {
        results[hit.word] = WordResult(word: hit.word, found: true, seconds: elapsed - lastFind, hints: hints[hit.word] ?? 0, direction: hit.direction)
        lastFind = elapsed
        found.append(Found(placement: hit, colour: found.count))
        if target == hit.word { target = nil }
        if hintCell == hit.start { hintCell = nil }
        if found.count == puzzle.placements.count { phase = .won }
    }

    private func clearSelection() {
        selection = []
        anchor = nil
    }

    /// Lights up the first letter of the chosen word, or of the next one on the list.
    func hint() {
        guard phase == .playing else { return }
        let left = puzzle.placements.filter { !isFound($0.word) }
        guard let pick = left.first(where: { $0.word == target }) ?? left.first else { return }
        // Asking again while the same letter is still lit does not cost another hint.
        if hintCell != pick.start { hints[pick.word, default: 0] += 1 }
        hintCell = pick.start
        target = pick.word
    }

    // MARK: Result

    var record: GameRecord {
        let words = puzzle.placements.map {
            results[$0.word] ?? WordResult(word: $0.word, found: false, seconds: elapsed - lastFind, hints: hints[$0.word] ?? 0, direction: $0.direction)
        }
        let done = found.count == words.count
        // Without a timer there is nothing to race, so stars depend on hints alone.
        let stars = limit.map { Level.stars(found: found.count, total: words.count, hints: hintsUsed, elapsed: elapsed, limit: $0) }
            ?? (done ? (hintsUsed == 0 ? 3 : (hintsUsed == 1 ? 2 : 1)) : 0)
        return GameRecord(id: id, date: .now, year: year, level: level, mode: mode, elapsed: elapsed, limit: limit, words: words, stars: stars)
    }

    #if DEBUG
    /// Loops a few words without touch, for screenshots.
    func loopForScreenshots(_ count: Int) {
        for placement in puzzle.placements.prefix(count) { loop(placement) }
        elapsed = 34
    }
    #endif
}

@MainActor
enum GameFactory {
    static func level(_ number: Int, store: PlayerStore, bank: WordBank, seed: UInt64? = nil) -> GameSession? {
        let level = Level.make(number, year: store.year)
        return make(title: "Level \(number)", number: number, level: level, mode: level.mode, limit: store.timerOn ? Double(level.seconds) : nil,
                    current: bank.words(for: store.year), earlier: bank.earlier(than: store.year), store: store, seed: seed)
    }

    /// The struggling words, topped up from the year's list. No timer.
    static func practice(store: PlayerStore, bank: WordBank) -> GameSession? {
        var level = Level.make(store.nextLevel, year: store.year)
        let tricky = store.insights.struggling.prefix(8).map(\.word)
        guard !tricky.isEmpty else { return nil }
        level.wordCount = max(min(tricky.count, 8), 4)
        level.rows = max(level.rows, tricky.map { WordText.tiles($0).count }.max() ?? 0)
        return make(title: "Tricky words", number: nil, level: level, mode: .classic, limit: nil,
                    current: Array(tricky), earlier: [], topUp: bank.words(for: store.year), store: store)
    }

    /// The list a parent typed in. No timer.
    static func schoolList(store: PlayerStore) -> GameSession? {
        guard !store.schoolWords.isEmpty else { return nil }
        var level = Level.make(store.nextLevel, year: store.year)
        level.wordCount = min(store.schoolWords.count, store.year <= 2 ? 6 : 8)
        level.rows = max(level.rows, store.schoolWords.map { WordText.tiles($0).count }.max() ?? 0)
        return make(title: "School list", number: nil, level: level, mode: .classic, limit: nil,
                    current: store.schoolWords, earlier: [], store: store)
    }

    private static func make(title: String, number: Int?, level: Level, mode: PlayMode, limit: Double?,
                             current: [String], earlier: [String], topUp: [String] = [], store: PlayerStore, seed: UInt64? = nil) -> GameSession? {
        var random = SeededRandom(seed: seed ?? UInt64.random(in: .min ... .max))
        let stats = store.insights.stats
        // An unlucky set of words may not fit, so try a few sets.
        for _ in 0..<8 {
            var words = WordPicker.pick(count: level.wordCount, longest: level.longestWord, current: current, earlier: earlier, stats: stats, using: &random)
            if words.count < level.wordCount && !topUp.isEmpty {
                let extra = topUp.filter { word in !words.contains { WordPicker.clashes($0, word) } }
                words += WordPicker.pick(count: level.wordCount - words.count, longest: level.longestWord, current: extra, stats: stats, using: &random)
            }
            if let puzzle = PuzzleBuilder.build(words: words, rows: level.rows, cols: level.cols, directions: level.directions, using: &random) {
                return GameSession(title: title, level: number, stage: level.stage, mode: mode, year: store.year, limit: limit, puzzle: puzzle)
            }
        }
        return nil
    }
}
