import SwiftUI

/// After the puzzle: hear a word, spell it with the list hidden, see the answer straight away.
/// Recalling a spelling teaches more than copying it, which is why this step exists.
struct MemoryCheckView: View {
    let words: [String]
    var done: ([SpellResult]) -> Void

    @State private var index = 0
    @State private var typed = ""
    @State private var answers: [SpellResult] = []
    @State private var checked: SpellResult?

    private var word: String { words[min(index, words.count - 1)] }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                HStack {
                    Text("Memory check").font(.title.bold())
                    Spacer()
                    Text("\(index + 1) of \(words.count)").font(.headline.monospacedDigit())
                }
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.5), radius: 2, y: 1)
                Card {
                    VStack(spacing: 16) {
                        Button { Speaker.shared.speak(word) } label: {
                            Label("Hear the word", systemImage: "speaker.wave.3.fill").font(.title3.bold()).padding(.horizontal, 22).padding(.vertical, 13)
                        }
                        .buttonStyle(KeyButtonStyle(color: Color(hex: 0x1478D4)))
                        if let checked {
                            answer(checked)
                        } else {
                            SpellField(text: $typed, isActive: true, textColor: UIColor(Theme.ink), onSubmit: check)
                                .frame(height: 60)
                                .background(Color(hex: 0xEEF4FA), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .accessibilityLabel("Type the word you heard")
                            Button(action: check) { Text("Check").font(.title3.bold()).frame(maxWidth: .infinity).padding(.vertical, 13) }
                                .buttonStyle(KeyButtonStyle(color: Theme.green))
                                .disabled(WordText.key(typed).isEmpty)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                if checked == nil {
                    Button("Skip the rest") { finish() }.font(.headline).foregroundStyle(.white).shadow(color: .black.opacity(0.5), radius: 2, y: 1)
                }
            }
            .padding(18)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .task(id: index) {
            try? await Task.sleep(for: .milliseconds(450))
            if !Task.isCancelled { Speaker.shared.speak(word) }
        }
    }

    @ViewBuilder private func answer(_ result: SpellResult) -> some View {
        Label(result.correct ? "Spot on!" : "Nearly. Look at the difference.", systemImage: result.correct ? "checkmark.seal.fill" : "eye.fill")
            .font(.title3.bold())
            .foregroundStyle(result.correct ? Theme.green : Theme.ink)
        if !result.correct {
            VStack(spacing: 2) {
                Text("You wrote").font(.footnote).foregroundStyle(.secondary)
                Text(result.given).font(.title2.weight(.semibold)).strikethrough(color: Theme.red).foregroundStyle(.secondary)
            }
        }
        GeometryReader { geo in
            let letters = Array(result.word)
            let size = min(40, (geo.size.width - CGFloat(letters.count - 1) * 3) / CGFloat(max(letters.count, 1)))
            HStack(spacing: 3) {
                ForEach(Array(letters.enumerated()), id: \.offset) { _, letter in
                    TileView(letter: String(letter), size: size, face: .raised, edge: result.correct ? Theme.green : Color(hex: 0x1478D4))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: 46)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("The word is \(result.word)")
        Button(action: next) { Text(index + 1 < words.count ? "Next word" : "See my results").font(.title3.bold()).frame(maxWidth: .infinity).padding(.vertical, 13) }
            .buttonStyle(KeyButtonStyle(color: Color(hex: 0x7B3FE4)))
    }

    private func check() {
        guard checked == nil, !WordText.key(typed).isEmpty else { return }
        let result = SpellResult(word: word, given: typed.trimmingCharacters(in: .whitespacesAndNewlines))
        answers.append(result)
        Speaker.shared.play(result.correct ? .found : .miss)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { checked = result }
    }

    private func next() {
        guard index + 1 < words.count else { return finish() }
        typed = ""
        withAnimation { checked = nil; index += 1 }
    }

    private func finish() { done(answers) }
}
