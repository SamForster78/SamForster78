import Foundation
import Observation

/// The words for each school year. Uses the same published list as Spelling Check, so a
/// change on the website reaches both apps. The bundled copy means no signal is needed.
@MainActor
@Observable
final class WordBank {
    private(set) var catalogue: WordCatalogue
    private(set) var source: String
    private let remote: URL?

    init(bundle: Bundle = .main) {
        let bundled = Self.load(bundle.url(forResource: "Words", withExtension: "json"))
            ?? WordCatalogue(version: 0, updated: "", language: "en-GB", years: [])
        remote = (bundle.object(forInfoDictionaryKey: "SpelloopWordsURL") as? String).flatMap(URL.init(string:))
        if let cached = Self.load(Self.cachedURL), Self.usable(cached), cached.version >= bundled.version {
            catalogue = cached
            source = "Saved copy of the published list, updated \(cached.updated)"
        } else {
            catalogue = bundled
            source = "List included with the app"
        }
    }

    func list(for year: Int) -> YearList? { catalogue.years.first { $0.year == year } }
    func words(for year: Int) -> [String] { list(for: year)?.words ?? [] }

    /// Words from earlier years that are not also on this year's list.
    func earlier(than year: Int) -> [String] {
        var seen = Set(words(for: year).map(WordText.key))
        return catalogue.years.filter { $0.year < year }.flatMap(\.words).filter { seen.insert(WordText.key($0)).inserted }
    }

    func refresh() async {
        guard let remote else { return }
        let request = URLRequest(url: remote, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let file = try? JSONDecoder().decode(WordCatalogue.self, from: data), Self.usable(file)
        else { return }
        catalogue = file
        source = "Published list, updated \(file.updated)"
        if let url = Self.cachedURL {
            try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? data.write(to: url, options: .atomic)
        }
    }

    private static func usable(_ file: WordCatalogue) -> Bool {
        file.version >= 1 && Set(file.years.map(\.year)) == Set(1...11)
            && file.years.allSatisfy { $0.words.filter(WordText.isPlayable).count >= 10 }
    }

    private static func load(_ url: URL?) -> WordCatalogue? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(WordCatalogue.self, from: data)
    }

    private static var cachedURL: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?.appendingPathComponent("Spelloop/words.json")
    }
}
