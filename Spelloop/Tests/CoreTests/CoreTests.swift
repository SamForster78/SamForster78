import XCTest
@testable import SpelloopCore

final class CoreTests: XCTestCase {
    private var catalogue: WordCatalogue!

    override func setUpWithError() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        catalogue = try JSONDecoder().decode(WordCatalogue.self, from: Data(contentsOf: root.appendingPathComponent("Spelloop/Words.json")))
    }

    private func words(_ year: Int) -> [String] { catalogue.years.first { $0.year == year }!.words }

    // MARK: Puzzles

    /// Every year and every level, several times: the puzzle always builds, each word is in
    /// the grid exactly once, spelled correctly, and runs only in the level's directions.
    func testFairPuzzlesYears1To3() { checkFairPuzzles(1...3) }
    func testFairPuzzlesYears4To6() { checkFairPuzzles(4...6) }
    func testFairPuzzlesYears7To8() { checkFairPuzzles(7...8) }
    func testFairPuzzlesYears9To10() { checkFairPuzzles(9...10) }
    func testFairPuzzlesYear11() { checkFairPuzzles(11...11) }

    private func checkFairPuzzles(_ years: ClosedRange<Int>) {
        var random = SeededRandom(seed: 42)
        for year in years {
            let earlier = (1..<year).flatMap(words)
            for number in 1...Level.count {
                let level = Level.make(number, year: year)
                for _ in 0..<3 {
                    let list = WordPicker.pick(count: level.wordCount, longest: level.longestWord, current: words(year), earlier: earlier, stats: [:], using: &random)
                    XCTAssertEqual(list.count, level.wordCount, "year \(year) level \(number)")
                    guard let puzzle = PuzzleBuilder.build(words: list, rows: level.rows, cols: level.cols, directions: level.directions, using: &random) else {
                        XCTFail("No puzzle for year \(year) level \(number): \(list)"); continue
                    }
                    XCTAssertEqual(puzzle.placements.map(\.word), list)
                    for placement in puzzle.placements {
                        let tiles = WordText.tiles(placement.word)
                        XCTAssertEqual(placement.cells.map { puzzle[$0] }, tiles)
                        XCTAssertTrue(level.directions.contains(placement.direction))
                        XCTAssertEqual(Set(puzzle.occurrences(of: tiles).map(Set.init)).count, 1, "\(placement.word) appears twice")
                    }
                }
            }
        }
    }

    func testFillerNeverSpellsARudeWord() {
        var random = SeededRandom(seed: 7)
        let rude = ["FUVG", "OHZ", "SNEG", "NFF"].map { $0.map(PuzzleBuilder.rot13) }
        for _ in 0..<150 {
            let puzzle = PuzzleBuilder.build(words: ["class", "shift", "burnt"], rows: 9, cols: 8, directions: Direction.allCases, using: &random)!
            let real = puzzle.placements.map { Set($0.cells) }
            for word in rude {
                XCTAssertTrue(puzzle.occurrences(of: word).allSatisfy { run in real.contains { $0.isSuperset(of: run) } })
            }
        }
    }

    func testEveryPlayableWordCanAppear() {
        for year in 1...11 {
            // The last stage must be able to use the whole list. Only words over 14 letters are left out.
            let longest = Level.make(Level.count, year: year).longestWord
            let lost = words(year).filter { WordText.isPlayable($0) && WordText.tiles($0).count > longest }
            XCTAssertEqual(lost, [], "year \(year)")
        }
    }

    func testSameSeedGivesSamePuzzle() {
        func make() -> [[Character]] {
            var random = SeededRandom(seed: 99)
            return PuzzleBuilder.build(words: ["island", "learn"], rows: 8, cols: 8, directions: [.right, .down], using: &random)!.letters
        }
        XCTAssertEqual(make(), make())
    }

    func testDragSnapsToStraightLinesAndStaysOnTheBoard() {
        let puzzle = Puzzle(rows: 5, cols: 5, letters: Array(repeating: Array("ABCDE"), count: 5), placements: [])
        let start = Cell(row: 2, col: 2)
        XCTAssertEqual(puzzle.path(from: start, rowOffset: 0.2, colOffset: 0.3), [start])
        XCTAssertEqual(puzzle.path(from: start, rowOffset: 0.3, colOffset: 2.1).last, Cell(row: 2, col: 4))
        XCTAssertEqual(puzzle.path(from: start, rowOffset: 1.8, colOffset: 2.2).last, Cell(row: 4, col: 4))
        XCTAssertEqual(puzzle.path(from: start, rowOffset: -2.0, colOffset: 0.4).last, Cell(row: 0, col: 2))
        XCTAssertEqual(puzzle.path(from: start, rowOffset: -1.7, colOffset: -2.0).last, Cell(row: 0, col: 0))
        XCTAssertEqual(puzzle.path(from: start, rowOffset: 0, colOffset: -40).last, Cell(row: 2, col: 0))
    }

    func testMatchWorksFromEitherEnd() {
        let word = Placement(word: "cat", start: Cell(row: 0, col: 0), direction: .right, length: 3)
        let puzzle = Puzzle(rows: 1, cols: 4, letters: [Array("CATS")], placements: [word])
        XCTAssertEqual(puzzle.match(word.cells)?.word, "cat")
        XCTAssertEqual(puzzle.match(word.cells.reversed())?.word, "cat")
        XCTAssertNil(puzzle.match(Array(word.cells.dropLast())))
    }

    // MARK: Levels and words

    func testInfantsNeverGetBackwardsWords() {
        for year in 1...2 {
            for number in 1...Level.count {
                XCTAssertFalse(Level.make(number, year: year).directions.contains { $0.family == .backwards })
            }
        }
    }

    func testStars() {
        XCTAssertEqual(Level.stars(found: 5, total: 5, hints: 0, elapsed: 60, limit: 100), 3)
        XCTAssertEqual(Level.stars(found: 5, total: 5, hints: 0, elapsed: 90, limit: 100), 2)
        XCTAssertEqual(Level.stars(found: 5, total: 5, hints: 3, elapsed: 10, limit: 100), 1)
        XCTAssertEqual(Level.stars(found: 4, total: 5, hints: 0, elapsed: 10, limit: 100), 0)
    }

    func testPickedWordsNeverSitInsideEachOther() {
        var random = SeededRandom(seed: 3)
        for _ in 0..<200 {
            let list = WordPicker.pick(count: 8, longest: 11, current: words(4), earlier: words(3), stats: [:], using: &random)
            for (i, a) in list.enumerated() { for b in list[(i + 1)...] { XCTAssertFalse(WordPicker.clashes(a, b), "\(a) \(b)") } }
        }
        XCTAssertTrue(WordPicker.clashes("though", "although"))
    }

    func testStrugglingWordsComeUpMoreOften() {
        var random = SeededRandom(seed: 5)
        let bad = WordStat(word: "believe", spelledWrong: 2)
        var hits = 0
        for _ in 0..<400 {
            if WordPicker.pick(count: 5, longest: 12, current: words(3), stats: ["believe": bad], using: &random).contains("believe") { hits += 1 }
        }
        // By chance alone it would be about 5 in 55, or 36 of 400.
        XCTAssertGreaterThan(hits, 90)
    }

    func testTextHelpers() {
        XCTAssertEqual(WordText.gapped("believe"), "b_l__v_")
        XCTAssertEqual(WordText.gapped("rhythm"), "rh_thm")
        XCTAssertTrue(WordText.sameSpelling(" February ", "february"))
        XCTAssertFalse(WordText.sameSpelling("", "cat"))
        XCTAssertEqual(WordText.parseList("cat, Dog\ncat; a 1. house café"), ["cat", "Dog", "house"])
        XCTAssertFalse(WordText.isPlayable("Mr"))
    }

    // MARK: Insights

    private func round(_ day: Int, _ words: [WordResult], _ spelling: [SpellResult] = []) -> GameRecord {
        GameRecord(date: Date(timeIntervalSince1970: 1_790_000_000 + Double(day) * 86_400), year: 3, level: 1, mode: .classic,
                   elapsed: 60, limit: 100, words: words, spelling: spelling, stars: 2)
    }
    private func hit(_ word: String, _ seconds: Double = 5, hints: Int = 0, _ d: Direction = .right) -> WordResult {
        WordResult(word: word, found: true, seconds: seconds, hints: hints, direction: d)
    }
    private func miss(_ word: String) -> WordResult { WordResult(word: word, found: false, seconds: 30, hints: 0, direction: .down) }

    func testWrongSpellingMakesAWordAStruggleAndCleanRunsClearIt() {
        var rounds = [round(0, [hit("believe")], [SpellResult(word: "believe", given: "beleive")])]
        var stat = Insights(rounds: rounds).stats["believe"]!
        XCTAssertEqual(stat.mastery, .struggling)
        XCTAssertEqual(stat.recentSlips, ["beleive"])
        XCTAssertEqual(stat.reason, "Spelt wrong once")
        for day in 1...3 { rounds.append(round(day, [hit("believe")], [SpellResult(word: "believe", given: "believe")])) }
        let later = Insights(rounds: rounds)
        stat = later.stats["believe"]!
        XCTAssertEqual(stat.mastery, .mastered)
        XCTAssertEqual(later.turnedAround.map(\.word), ["believe"])
    }

    func testFindingAloneIsNotMastery() {
        let rounds = (0..<5).map { round($0, [hit("island")]) }
        XCTAssertEqual(Insights(rounds: rounds).stats["island"]!.mastery, .nearly)
    }

    func testStreakCountsBackFromTodayOrYesterday() {
        let rounds = [0, 2, 3, 4].map { round($0, [hit("cat")]) }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        func streak(_ day: Int) -> Int { Insights(rounds: rounds, now: Date(timeIntervalSince1970: 1_790_000_000 + Double(day) * 86_400), calendar: calendar).streak }
        XCTAssertEqual(streak(4), 3)
        XCTAssertEqual(streak(5), 3)
        XCTAssertEqual(streak(6), 0)
    }

    func testTrendPatternAndDirectionFindings() {
        var rounds = (0..<5).map { round($0, [miss("address"), miss("possess"), hit("fruit", 5)]) }
        rounds += (5..<10).map { round($0, [hit("address", 20, .downRight), hit("fruit", 5), hit("guide", 6)]) }
        let insights = Insights(rounds: rounds)
        XCTAssertTrue(insights.findings.contains { $0.tone == .good && $0.text.contains("up from") })
        XCTAssertEqual(insights.patterns.first?.pattern, .doubles)
        XCTAssertTrue(insights.findings.contains { $0.text.contains("Diagonal words") })
        XCTAssertTrue(insights.summary(name: "Ella", year: 3).contains("Words to practise"))
    }

    func testMemoryCheckPicksTheHardestWords() {
        let game = round(0, [hit("fruit", 4), miss("height"), hit("guard", 9, hints: 1), hit("heart", 3)])
        XCTAssertEqual(Insights.memoryWords(for: game, stats: [:]), ["height", "guard", "fruit"])
    }
}
