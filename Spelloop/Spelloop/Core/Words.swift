import Foundation

/// Same file format as Spelling Check's word list, so both apps share one published list.
struct YearList: Codable, Identifiable, Sendable {
    var year: Int
    var title: String
    var statutory: Bool
    var source: String
    var note: String
    var words: [String]
    var id: Int { year }
}

struct WordCatalogue: Codable, Sendable {
    var version: Int
    var updated: String
    var language: String
    var years: [YearList]
}

enum WordText {
    /// The key used for statistics: lower case, letters only.
    static func key(_ raw: String) -> String {
        raw.lowercased().filter(\.isLetter)
    }

    /// The capitals that go in the grid.
    static func tiles(_ raw: String) -> [Character] {
        Array(key(raw).uppercased())
    }

    /// Case, spaces and punctuation do not count as a spelling mistake.
    static func sameSpelling(_ typed: String, _ word: String) -> Bool {
        !key(typed).isEmpty && key(typed) == key(word)
    }

    /// Two-letter words are found by accident, and very long ones do not fit a phone.
    static let playableLengths = 3...14

    static func isPlayable(_ word: String) -> Bool {
        let tiles = tiles(word)
        return playableLengths.contains(tiles.count)
            && tiles.allSatisfy { $0.isASCII && $0.isLetter }
            && !["mr", "mrs"].contains(key(word))
    }

    /// Splits what a parent typed or pasted into clean, unique, playable words.
    static func parseList(_ text: String, limit: Int = 40) -> [String] {
        var seen = Set<String>()
        return text
            .components(separatedBy: CharacterSet(charactersIn: ",;\n\r\t "))
            .map { $0.trimmingCharacters(in: CharacterSet.letters.inverted) }
            .filter { isPlayable($0) && seen.insert(key($0)).inserted }
            .prefix(limit)
            .map { $0 }
    }

    /// Shows a word with its vowels missing: "believe" becomes "b_l__v_".
    /// Words without a, e, i, o or u ("rhythm") lose their y instead.
    static func gapped(_ word: String) -> String {
        let vowels: Set<Character> = ["a", "e", "i", "o", "u"]
        let lower = word.lowercased()
        let hide = lower.contains(where: vowels.contains) ? vowels : ["y"]
        return String(word.map { hide.contains(Character($0.lowercased())) ? "_" : $0 })
    }
}

/// Small seeded generator, so a puzzle can be repeated exactly in tests and screenshots.
struct SeededRandom: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
