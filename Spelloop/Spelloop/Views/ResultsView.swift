import SwiftUI

struct ResultsView: View {
    let record: GameRecord
    let stage: Int
    var playNext: (Int) -> Void
    var close: () -> Void
    @Environment(PlayerStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text(heading).font(.largeTitle.bold()).foregroundStyle(.white).shadow(color: .black.opacity(0.5), radius: 2, y: 1)
                if record.completed { StarRow(stars: record.stars, size: 44, empty: .black.opacity(0.3)) }
                HStack(spacing: 10) {
                    tile("\(record.found)/\(record.words.count)", "words looped")
                    tile(record.elapsed.clock, "time")
                    tile("\(record.hints)", record.hints == 1 ? "hint" : "hints")
                }
                if !record.spelling.isEmpty { spelling }
                words
                buttons
            }
            .padding(18)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
    }

    private var heading: String {
        if !record.completed { return "Good try" }
        return record.stars == 3 ? "Brilliant!" : "Well done!"
    }

    private func tile(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.title2.bold().monospacedDigit()).foregroundStyle(Theme.ink)
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var spelling: some View {
        Card {
            Text("From memory").font(.headline).foregroundStyle(Theme.ink)
            ForEach(record.spelling, id: \.word) { answer in
                HStack {
                    Image(systemName: answer.correct ? "checkmark.circle.fill" : "arrow.uturn.backward.circle.fill")
                        .foregroundStyle(answer.correct ? Theme.green : Theme.amber)
                    Text(answer.word).font(.body.weight(.semibold))
                    Spacer()
                    Text(answer.correct ? "Right" : "You wrote \(answer.given)").font(.subheadline).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private var words: some View {
        Card {
            Text("Words").font(.headline).foregroundStyle(Theme.ink)
            ForEach(record.words, id: \.word) { result in
                HStack {
                    Image(systemName: result.found ? "checkmark.circle.fill" : "circle.dashed").foregroundStyle(result.found ? Theme.green : Theme.red)
                    Text(result.word).font(.body.weight(.semibold))
                    if result.hints > 0 { Image(systemName: "lightbulb.fill").font(.caption).foregroundStyle(Theme.amber).accessibilityLabel("with a hint") }
                    Spacer()
                    Text(result.found ? "\(Int(result.seconds.rounded(.up))) sec" : "Not found").font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    @ViewBuilder private var buttons: some View {
        if let level = record.level {
            let forward = record.completed && level < Level.count
            Button { playNext(forward ? level + 1 : level) } label: {
                Text(forward ? "Next level" : "Play level \(level) again").font(.title3.bold()).frame(maxWidth: .infinity).padding(.vertical, 15)
            }
            .buttonStyle(KeyButtonStyle(color: Color(hex: 0xFFC61A), depth: 7, foreground: Theme.navy))
            if forward && record.stars < 3 {
                Button { playNext(level) } label: { Text("Try for three stars").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12) }
                    .buttonStyle(KeyButtonStyle(color: .white, foreground: Theme.ink))
            }
        }
        Button(action: close) { Text("Home").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12) }
            .buttonStyle(KeyButtonStyle(color: .white, foreground: Theme.ink))
    }
}
