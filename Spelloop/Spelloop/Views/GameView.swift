import SwiftUI

struct GameView: View {
    let session: GameSession
    var playNext: (Int) -> Void
    var close: () -> Void

    private enum Step { case puzzle, memory, results }

    @Environment(PlayerStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var widthClass
    @State private var step: Step = .puzzle
    @State private var record: GameRecord?
    @State private var banner = false
    @State private var lookedAtBoard = false

    private var style: StageStyle { StageStyle.of(session.stage) }

    var body: some View {
        ZStack {
            style.sky.ignoresSafeArea()
            switch step {
            case .puzzle:
                puzzle.transition(.opacity)
            case .memory:
                if let record {
                    MemoryCheckView(words: Insights.memoryWords(for: record, stats: store.insights.stats)) { answers in
                        if !answers.isEmpty { store.addSpelling(answers, to: record.id) }
                        go(.results)
                    }
                    .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            case .results:
                if let record {
                    ResultsView(record: store.rounds.first { $0.id == record.id } ?? record, stage: session.stage, playNext: playNext, close: close)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
        }
        .onAppear { session.start() }
        .onDisappear {
            session.stop()
            Speaker.shared.stop()
        }
        .onChange(of: scenePhase) { _, phase in if phase != .active { session.pause() } }
        .onChange(of: session.phase, initial: true) { _, phase in
            if phase == .won || phase == .timeUp { finish() }
        }
    }

    private func go(_ next: Step) { withAnimation(.easeInOut(duration: 0.35)) { step = next } }

    private func finish() {
        guard record == nil else { return }
        let done = session.record
        record = done
        store.record(done)
        #if DEBUG
        switch ProcessInfo.processInfo.environment["SPELLOOP_SCREEN"] {
        case "memory": step = .memory; return
        case "results":
            store.addSpelling([.init(word: done.words[0].word, given: done.words[0].word), .init(word: done.words[1].word, given: String(done.words[1].word.dropLast()))], to: done.id)
            step = .results
            return
        default: break
        }
        #endif
        withAnimation(.spring(response: 0.5, dampingFraction: 0.65).delay(0.7)) { banner = true }
    }

    // MARK: Puzzle

    private var puzzle: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height
            let roomy = widthClass == .regular
            let rows = CGFloat(session.puzzle.rows), cols = CGFloat(session.puzzle.cols)
            let bar: CGFloat = 64
            let listWidth: CGFloat = roomy ? 300 : 220
            let listHeight: CGFloat = roomy ? 190 : 138
            // The tray adds about 0.8 of a tile round the letters.
            let cell = wide
                ? min((geo.size.width - listWidth - 48) / (cols + 0.4), (geo.size.height - bar - 24) / (rows + 0.9))
                : min((geo.size.width - 20) / (cols + 0.4), (geo.size.height - bar - listHeight - 16) / (rows + 0.9))
            VStack(spacing: 8) {
                topBar.frame(height: bar)
                if wide {
                    HStack(spacing: 24) {
                        BoardView(session: session, lowerCase: store.showsLowerCase, cell: max(cell, 12))
                        WordListView(session: session, large: roomy).frame(width: listWidth)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    BoardView(session: session, lowerCase: store.showsLowerCase, cell: max(cell, 12))
                        .padding(.bottom, cell * 0.3)
                    WordListView(session: session, large: roomy).padding(.horizontal, 10)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
        }
        .overlay(alignment: .bottom) {
            if session.phase == .timeUp && !banner && lookedAtBoard {
                Button { withAnimation { banner = true } } label: { Text("Carry on").font(.title3.bold()).padding(.horizontal, 36).padding(.vertical, 13) }
                    .buttonStyle(KeyButtonStyle(color: Theme.green))
                    .padding(.bottom, 12)
            }
        }
        .overlay { if session.phase == .paused { pauseCard } }
        .overlay { if banner { endBanner } }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            Button { session.pause() } label: {
                Image(systemName: "pause.fill").font(.headline).frame(width: 44, height: 40)
            }
            .buttonStyle(KeyButtonStyle(color: .white, depth: 4, corner: 13, foreground: Theme.ink))
            .accessibilityLabel("Pause")
            VStack(alignment: .leading, spacing: 0) {
                Text(session.title).font(.headline)
                Text(session.mode.title).font(.caption.weight(.semibold))
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.5), radius: 2, y: 1)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            Spacer(minLength: 4)
            TimerPill(session: session)
            Button { session.hint() } label: {
                Image(systemName: "lightbulb.fill").font(.headline).frame(width: 44, height: 40)
            }
            .buttonStyle(KeyButtonStyle(color: Color(hex: 0xFFC61A), depth: 4, corner: 13, foreground: Theme.navy))
            .accessibilityLabel("Hint")
            .accessibilityHint("Lights up the first letter of a word. Using hints costs stars.")
        }
        .padding(.horizontal, 14)
    }

    private var pauseCard: some View {
        ZStack {
            // Solid, so the puzzle cannot be studied while the clock is stopped.
            style.sky.ignoresSafeArea()
            VStack(spacing: 14) {
                Text("Paused").font(.largeTitle.bold()).foregroundStyle(Theme.ink)
                Text(session.mode.blurb).multilineTextAlignment(.center).foregroundStyle(.secondary)
                Button { session.resume() } label: { Text("Carry on").font(.title3.bold()).frame(maxWidth: .infinity).padding(.vertical, 14) }
                    .buttonStyle(KeyButtonStyle(color: Theme.green))
                Button(action: close) { Text("Leave this puzzle").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12) }
                    .buttonStyle(KeyButtonStyle(color: Color(hex: 0xE3E9F0), foreground: Theme.ink))
            }
            .padding(24)
            .frame(maxWidth: 360)
            .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .padding(24)
        }
        .accessibilityAddTraits(.isModal)
    }

    private var endBanner: some View {
        let won = session.phase == .won
        return ZStack {
            Color.black.opacity(0.25).ignoresSafeArea()
            if won { ConfettiView().ignoresSafeArea() }
            VStack(spacing: 14) {
                Text(won ? "All looped!" : "Time's up").font(.largeTitle.bold()).foregroundStyle(Theme.ink)
                if won, let record {
                    StarRow(stars: record.stars, size: 40)
                } else {
                    Text("You found \(session.found.count) of \(session.words.count). The ones you missed are ringed in red.")
                        .multilineTextAlignment(.center).foregroundStyle(.secondary)
                }
                Text("Can you spell three of them with the list hidden?").font(.headline).multilineTextAlignment(.center).foregroundStyle(Theme.ink)
                Button { go(.memory) } label: {
                    Label("Memory check", systemImage: "brain.head.profile").font(.title3.bold()).frame(maxWidth: .infinity).padding(.vertical, 14)
                }
                .buttonStyle(KeyButtonStyle(color: Color(hex: 0x7B3FE4)))
                Button { go(.results) } label: { Text("Skip").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 11) }
                    .buttonStyle(KeyButtonStyle(color: Color(hex: 0xE3E9F0), foreground: Theme.ink))
                if !won {
                    Button("Look at the board") { lookedAtBoard = true; withAnimation { banner = false } }
                        .font(.subheadline.weight(.semibold))
                }
            }
            .padding(24)
            .frame(maxWidth: 380)
            .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .shadow(color: .black.opacity(0.3), radius: 20, y: 10)
            .padding(24)
        }
        .transition(.scale(scale: 0.8).combined(with: .opacity))
        .accessibilityAddTraits(.isModal)
    }
}

/// Its own view, so the clock ticking does not redraw the board.
struct TimerPill: View {
    let session: GameSession

    var body: some View {
        let left = session.remaining
        let share = left.map { $0 / max(session.limit ?? 1, 1) } ?? 1
        let low = share < 0.2
        HStack(spacing: 7) {
            ZStack {
                Circle().stroke(Theme.ink.opacity(0.15), lineWidth: 5)
                Circle().trim(from: 0, to: share)
                    .stroke(low ? Theme.red : Theme.green, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 24, height: 24)
            Text(left?.clock ?? session.elapsed.clock).font(.headline.monospacedDigit()).foregroundStyle(low ? Theme.red : Theme.ink)
        }
        .padding(.horizontal, 12)
        .frame(height: 40)
        .background {
            let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)
            shape.fill(.white).overlay(shape.fill(.black.opacity(0.32))).offset(y: 4)
            shape.fill(.white)
        }
        .padding(.bottom, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(left == nil ? "Time so far" : "Time left")
        .accessibilityValue(left?.clock ?? session.elapsed.clock)
    }
}

struct WordListView: View {
    let session: GameSession
    var large: Bool

    var body: some View {
        ScrollView {
            FlowLayout(spacing: large ? 10 : 7) {
                ForEach(session.words, id: \.self) { WordChip(session: session, word: $0, large: large) }
            }
            .padding(.vertical, 4)
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}

/// A word on the list. Finding it draws a line through it in the colour of its loop.
struct WordChip: View {
    let session: GameSession
    let word: String
    var large: Bool
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        let colour = session.colour(of: word)
        let done = colour != nil
        let missed = session.phase == .timeUp && !done
        let tint = colour.map(Theme.loop) ?? Theme.ink
        Button {
            session.target = done ? nil : word
            Speaker.shared.speak(word)
        } label: {
            HStack(spacing: 5) {
                if done { Image(systemName: "checkmark.circle.fill").foregroundStyle(tint) }
                else if missed { Image(systemName: "xmark.circle").foregroundStyle(Theme.red) }
                else if session.mode == .listen { Image(systemName: "speaker.wave.2.fill").foregroundStyle(Theme.accent) }
                Text(session.clue(for: word))
                    .tracking(session.mode == .missingLetters && !done ? 1.5 : 0)
                    .foregroundStyle(done ? tint : Theme.ink)
                    .overlay {
                        Capsule().fill(tint)
                            .frame(height: large ? 3.5 : 2.5)
                            .scaleEffect(x: done ? 1 : 0, anchor: .leading)
                            .animation(still ? nil : .easeOut(duration: 0.45).delay(0.35), value: done)
                    }
            }
            .font(.system(large ? .title3 : .callout, design: .rounded).weight(.bold))
            .padding(.horizontal, large ? 14 : 10)
            .padding(.vertical, large ? 9 : 6)
            .overlay {
                if session.target == word && !done {
                    RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.accent, lineWidth: 2.5)
                }
            }
        }
        .buttonStyle(KeyButtonStyle(color: done ? Color(hex: 0xEEF2F6) : .white, depth: done ? 1 : 4, corner: 12))
        .accessibilityLabel(label(done: done, missed: missed))
        .accessibilityHint("Says the word")
    }

    private func label(done: Bool, missed: Bool) -> String {
        if done { return "\(word), found" }
        if missed { return "\(word), not found" }
        return session.mode == .classic ? "\(word), not found yet" : "Hidden word, \(word.count) letters, not found yet"
    }
}

struct ConfettiView: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var start = Date()

    private struct Piece { var x, delay, speed, sway, size, spin: Double; var colour: Int }
    private static let pieces: [Piece] = {
        var random = SeededRandom(seed: 21)
        func r(_ range: ClosedRange<Double>) -> Double { .random(in: range, using: &random) }
        return (0..<90).map { Piece(x: r(0...1), delay: r(0...0.9), speed: r(0.28...0.55), sway: r(10...40), size: r(7...13), spin: r(2...7), colour: $0) }
    }()

    var body: some View {
        if !still {
            TimelineView(.animation) { timeline in
                Canvas { context, size in
                    let t = timeline.date.timeIntervalSince(start)
                    for piece in Self.pieces {
                        let age = t - piece.delay
                        guard age > 0 else { continue }
                        let y = age * piece.speed * size.height - 20
                        guard y < size.height + 20 else { continue }
                        var copy = context
                        copy.translateBy(x: piece.x * size.width + sin(age * 3 + piece.x * 9) * piece.sway, y: y)
                        copy.rotate(by: .radians(age * piece.spin))
                        // Squashing the width as it turns makes flat paper look 3D.
                        copy.scaleBy(x: cos(age * piece.spin * 1.4), y: 1)
                        let box = CGRect(x: -piece.size / 2, y: -piece.size / 3, width: piece.size, height: piece.size * 0.66)
                        copy.fill(Path(roundedRect: box, cornerRadius: 2), with: .color(Theme.loop(piece.colour)))
                    }
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}
