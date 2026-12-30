import Foundation

struct Cell: Hashable, Codable, Sendable {
    var row: Int
    var col: Int
}

enum Direction: String, CaseIterable, Codable, Sendable {
    case right, down, downRight, upRight, left, up, upLeft, downLeft

    var step: (row: Int, col: Int) {
        switch self {
        case .right: (0, 1)
        case .down: (1, 0)
        case .downRight: (1, 1)
        case .upRight: (-1, 1)
        case .left: (0, -1)
        case .up: (-1, 0)
        case .upLeft: (-1, -1)
        case .downLeft: (1, -1)
        }
    }

    enum Family: String, CaseIterable, Sendable {
        case across = "Across", down = "Down", diagonal = "Diagonal", backwards = "Backwards"
    }

    var family: Family {
        switch self {
        case .right: .across
        case .down: .down
        case .downRight, .upRight: .diagonal
        case .left, .up, .upLeft, .downLeft: .backwards
        }
    }
}

struct Placement: Equatable, Sendable {
    var word: String
    var start: Cell
    var direction: Direction
    var length: Int

    var cells: [Cell] {
        let step = direction.step
        return (0..<length).map { Cell(row: start.row + step.row * $0, col: start.col + step.col * $0) }
    }

    var end: Cell { cells.last ?? start }
}

struct Puzzle: Sendable {
    var rows: Int
    var cols: Int
    var letters: [[Character]]
    var placements: [Placement]

    subscript(cell: Cell) -> Character { letters[cell.row][cell.col] }

    func contains(_ cell: Cell) -> Bool {
        (0..<rows).contains(cell.row) && (0..<cols).contains(cell.col)
    }

    /// The word whose tiles are exactly these. Dragging from either end counts.
    func match(_ path: [Cell]) -> Placement? {
        guard let first = path.first, let last = path.last else { return nil }
        return placements.first {
            $0.length == path.count
                && (($0.start == first && $0.end == last) || ($0.start == last && $0.end == first))
        }
    }

    /// Snaps a drag to the nearest of the eight straight lines and keeps it on the board.
    /// A child's finger never travels perfectly straight, so this is what makes diagonals easy.
    /// `rowOffset` and `colOffset` are measured in tiles from the centre of `start`.
    func path(from start: Cell, rowOffset: Double, colOffset: Double) -> [Cell] {
        guard contains(start) else { return [] }
        let distance = max(abs(rowOffset), abs(colOffset))
        guard distance >= 0.5 else { return [start] }
        let octant = Int((atan2(rowOffset, colOffset) / (.pi / 4)).rounded())
        let steps: [(Int, Int)] = [(0, 1), (1, 1), (1, 0), (1, -1), (0, -1), (-1, -1), (-1, 0), (-1, 1)]
        let step = steps[(octant + 8) % 8]
        var cells = [start]
        for i in 1...max(1, Int(distance.rounded())) {
            let next = Cell(row: start.row + step.0 * i, col: start.col + step.1 * i)
            guard contains(next) else { break }
            cells.append(next)
        }
        return cells
    }

    /// Every place a run of letters appears, reading in all eight directions.
    func occurrences(of tiles: [Character]) -> [[Cell]] {
        guard let first = tiles.first else { return [] }
        var found: [[Cell]] = []
        for row in 0..<rows {
            for col in 0..<cols where letters[row][col] == first {
                for direction in Direction.allCases {
                    let run = Placement(word: "", start: Cell(row: row, col: col), direction: direction, length: tiles.count)
                    guard contains(run.end) else { continue }
                    let cells = run.cells
                    if zip(cells, tiles).allSatisfy({ self[$0] == $1 }) { found.append(cells) }
                }
            }
        }
        return found
    }
}

enum PuzzleBuilder {
    /// Rude words that random filler letters must never spell. Stored with each letter
    /// moved 13 places (ROT13), so the list is not sitting in the app in plain text.
    private static let blocked: [[Character]] = [
        "SHPX", "FUVG", "PHAG", "CVFF", "NEFR", "NFF", "GVG", "GVGF", "PBPX", "QVPX", "JNAX", "FYHG",
        "FRK", "FRKL", "OHZ", "CBEA", "ENCR", "XVYY", "UBZB", "SNT", "AVT", "ANMV", "CRAVF", "GHEQ",
        "PENC", "OVGPU", "OBBO", "GJNG", "CEVPX", "JUBER", "QNZA", "CBB", "JRR", "SNEG", "CNXV", "FCVP",
    ].map { $0.map(rot13) }

    static func rot13(_ c: Character) -> Character {
        guard let v = c.asciiValue, (65...90).contains(v) else { return c }
        return Character(UnicodeScalar((v - 65 + 13) % 26 + 65))
    }

    static func build<R: RandomNumberGenerator>(
        words: [String], rows: Int, cols: Int, directions: [Direction], using random: inout R
    ) -> Puzzle? {
        guard !words.isEmpty, !directions.isEmpty else { return nil }
        for _ in 0..<200 {
            if let puzzle = attempt(words: words, rows: rows, cols: cols, directions: directions, using: &random) {
                return puzzle
            }
        }
        return nil
    }

    private static func attempt<R: RandomNumberGenerator>(
        words: [String], rows: Int, cols: Int, directions: [Direction], using random: inout R
    ) -> Puzzle? {
        var board = [[Character?]](repeating: Array(repeating: nil, count: cols), count: rows)
        var placements: [Placement] = []
        let longestFirst = words.sorted { WordText.tiles($0).count > WordText.tiles($1).count }

        for word in longestFirst {
            let tiles = WordText.tiles(word)
            var options: [(Placement, Int)] = []
            for direction in directions {
                for row in 0..<rows {
                    for col in 0..<cols {
                        let spot = Placement(word: word, start: Cell(row: row, col: col), direction: direction, length: tiles.count)
                        let end = spot.end
                        guard (0..<rows).contains(end.row), (0..<cols).contains(end.col) else { continue }
                        var shared = 0
                        var fits = true
                        for (cell, letter) in zip(spot.cells, tiles) {
                            guard let there = board[cell.row][cell.col] else { continue }
                            if there == letter { shared += 1 } else { fits = false; break }
                        }
                        if fits && shared < tiles.count { options.append((spot, shared)) }
                    }
                }
            }
            // Choose the direction first. Otherwise long words, which have few places to go,
            // would nearly always end up in whichever direction has the most room.
            let open = directions.filter { d in options.contains { $0.0.direction == d } }
            guard let direction = open.randomElement(using: &random) else { return nil }
            let mine = options.filter { $0.0.direction == direction }
            // Two draws, keep the one that crosses more words. Crossings make a better puzzle.
            guard let a = mine.randomElement(using: &random), let b = mine.randomElement(using: &random) else { return nil }
            let spot = a.1 >= b.1 ? a.0 : b.0
            for (cell, letter) in zip(spot.cells, tiles) { board[cell.row][cell.col] = letter }
            placements.append(spot)
        }

        let used = Set(placements.flatMap(\.cells))
        // Filler leans on the letters of the hidden words, so the words do not stand out.
        let pool = words.flatMap(WordText.tiles) + Array("AABCDEEEFGHIILMNOOPRSTTUWY")
        let letters = board.map { row in row.map { $0 ?? pool.randomElement(using: &random)! } }
        // Keep the grid in the order the word list was given.
        let ordered = words.compactMap { word in placements.first { $0.word == word } }
        var puzzle = Puzzle(rows: rows, cols: cols, letters: letters, placements: ordered)
        return clean(&puzzle, used: used, pool: pool, using: &random) ? puzzle : nil
    }

    /// Re-rolls filler letters until every word appears exactly once and no rude word was
    /// made by chance. A rude run inside a real word ("class") is left alone.
    private static func clean<R: RandomNumberGenerator>(
        _ puzzle: inout Puzzle, used: Set<Cell>, pool: [Character], using random: inout R
    ) -> Bool {
        for _ in 0..<60 {
            var bad: [[Cell]] = []
            for placement in puzzle.placements {
                let own = Set(placement.cells)
                bad += puzzle.occurrences(of: WordText.tiles(placement.word)).filter { Set($0) != own }
            }
            let real = puzzle.placements.map { Set($0.cells) }
            for word in blocked {
                bad += puzzle.occurrences(of: word).filter { run in !real.contains { $0.isSuperset(of: run) } }
            }
            if bad.isEmpty { return true }
            for run in bad {
                guard let cell = run.filter({ !used.contains($0) }).randomElement(using: &random) else { return false }
                puzzle.letters[cell.row][cell.col] = pool.randomElement(using: &random)!
            }
        }
        return false
    }
}
