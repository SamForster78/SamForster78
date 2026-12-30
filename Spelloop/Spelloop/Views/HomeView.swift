import SwiftUI

struct HomeView: View {
    @Environment(PlayerStore.self) private var store
    @Environment(WordBank.self) private var bank
    @State private var game: GameSession?
    @State private var showingParent = false
    @State private var couldNotStart = false

    private var next: Level { Level.make(store.nextLevel, year: store.year) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    TitleTiles().padding(.top, 4)
                    playCard
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .top, spacing: 14) { sideCards.frame(minWidth: 300) }
                        VStack(spacing: 14) { sideCards }
                    }
                    ForEach(0..<Level.stageNames.count, id: \.self) { stageCard($0) }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
            .background {
                LinearGradient(colors: [Color(hex: 0x8FDCFF), Color(hex: 0xEAF7FF), Color(hex: 0xFFF3DC)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    SMFInfoButton(info: SMFAppInfo(
                        summary: "Word searches made from UK school spelling lists, Years 1 to 11.",
                        website: URL(string: "https://smftech.co.uk/spelloop/")))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingParent = true } label: { Label("Parent", systemImage: "lock.fill") }
                }
            }
        }
        .sheet(isPresented: $showingParent) { ParentGateView() }
        .fullScreenCover(item: $game) { live in
            GameView(session: live, playNext: { open(level: $0) }, close: { game = nil })
                .id(live.id)
        }
        .alert("That puzzle would not build", isPresented: $couldNotStart) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Please try again. If it keeps happening with the school list, take out the longest words.")
        }
        .onAppear(perform: openForScreenshots)
    }

    private func open(level: Int) { open(GameFactory.level(level, store: store, bank: bank)) }

    private func open(_ session: GameSession?) {
        if let session { game = session } else { couldNotStart = true }
    }

    // MARK: Cards

    private var playCard: some View {
        let level = next
        let style = StageStyle.of(level.stage)
        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(store.childName.isEmpty ? "Ready to loop?" : "Hello, \(store.childName)")
                    .font(.title2.bold())
                Text("Year \(store.year) · \(level.stageName) · Level \(level.number)")
                    .font(.headline)
                Label(level.mode.title, systemImage: level.mode.symbol).font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
            Button { open(level: level.number) } label: {
                Label("Play level \(level.number)", systemImage: "play.fill")
                    .font(.title2.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .buttonStyle(KeyButtonStyle(color: Color(hex: 0xFFC61A), depth: 8, corner: 22, foreground: Theme.navy))
            HStack(spacing: 14) {
                Label("\(level.wordCount) words", systemImage: "list.bullet")
                Label(store.timerOn ? Double(level.seconds).clock : "No timer", systemImage: "timer")
                if store.insights.streak > 1 { Label("\(store.insights.streak) days in a row", systemImage: "flame.fill") }
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
        }
        .padding(18)
        .background {
            let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
            shape.fill(style.edge).offset(y: 7)
            shape.fill(style.sky).overlay(shape.strokeBorder(.white.opacity(0.5), lineWidth: 2))
        }
        .padding(.bottom, 7)
        .shadow(color: style.edge.opacity(0.35), radius: 14, y: 10)
    }

    @ViewBuilder private var sideCards: some View {
        let tricky = store.insights.struggling
        sideCard(title: "Tricky words", symbol: "target", colour: Color(hex: 0xE8347A),
                 text: tricky.isEmpty ? "Words you find hard will wait here for a calm practice round." : tricky.prefix(4).map(\.word).joined(separator: ", "),
                 enabled: !tricky.isEmpty) { open(GameFactory.practice(store: store, bank: bank)) }
        sideCard(title: "School list", symbol: "backpack.fill", colour: Color(hex: 0x7B3FE4),
                 text: store.schoolWords.isEmpty ? "A grown-up can add this week's spellings in the Parent area." : store.schoolWords.prefix(4).joined(separator: ", "),
                 enabled: !store.schoolWords.isEmpty) { open(GameFactory.schoolList(store: store)) }
    }

    private func sideCard(title: String, symbol: String, colour: Color, text: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Card {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Label(title, systemImage: symbol).font(.headline).foregroundStyle(Theme.ink)
                    Text(text).font(.subheadline).foregroundStyle(.secondary).lineLimit(2, reservesSpace: true)
                }
                Spacer(minLength: 0)
                Button(action: action) {
                    Image(systemName: "play.fill").font(.headline).frame(width: 48, height: 44)
                }
                .buttonStyle(KeyButtonStyle(color: colour, depth: 5, corner: 14))
                .disabled(!enabled)
                .accessibilityLabel("Practise \(title.lowercased())")
            }
        }
    }

    private func stageCard(_ stage: Int) -> some View {
        let style = StageStyle.of(stage)
        return VStack(alignment: .leading, spacing: 12) {
            Label(Level.stageNames[stage], systemImage: style.symbol)
                .font(.title3.bold())
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
            HStack(spacing: 10) {
                ForEach(1...Level.perStage, id: \.self) { step in
                    levelButton(stage * Level.perStage + step, style: style)
                }
            }
        }
        .padding(16)
        .background {
            let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
            shape.fill(style.edge).offset(y: 6)
            shape.fill(style.sky)
        }
        .padding(.bottom, 6)
    }

    private func levelButton(_ number: Int, style: StageStyle) -> some View {
        let open = number <= store.nextLevel
        let stars = store.bestStars(number)
        let mode = Level.make(number, year: store.year).mode
        return Button { self.open(level: number) } label: {
            VStack(spacing: 3) {
                if open {
                    Text("\(number)").font(.title3.bold())
                } else {
                    Image(systemName: "lock.fill").font(.headline).frame(height: 24)
                }
                StarRow(stars: stars, size: 10, empty: .black.opacity(0.16))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 56)
        }
        .buttonStyle(KeyButtonStyle(color: open ? .white : Color(hex: 0xD5DCE4), depth: 5, corner: 14, foreground: open ? Theme.ink : Theme.ink.opacity(0.55)))
        .disabled(!open)
        .accessibilityLabel(open ? "Level \(number), \(mode.title), \(stars) of 3 stars" : "Level \(number), locked")
    }

    private func openForScreenshots() {
        #if DEBUG
        let screen = ProcessInfo.processInfo.environment["SPELLOOP_SCREEN"] ?? ""
        guard game == nil, ["game", "listen", "memory", "results", "galaxy"].contains(screen) else { return }
        let number = screen == "listen" ? 10 : (screen == "galaxy" ? 27 : 8)
        guard let live = GameFactory.level(number, store: store, bank: bank, seed: 4) else { return }
        live.loopForScreenshots(screen == "game" || screen == "listen" || screen == "galaxy" ? 4 : live.words.count)
        game = live
        #endif
    }
}

/// The app's name as chunky letter tiles with a loop round it.
struct TitleTiles: View {
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var drawn = false

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array("SPELLOOP".enumerated()), id: \.offset) { i, letter in
                TileView(letter: String(letter), size: 38, face: .raised, edge: Theme.loop(i))
                    .rotationEffect(.degrees(i.isMultiple(of: 2) ? -3 : 3))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .overlay {
            Capsule().trim(from: 0, to: drawn ? 1 : 0)
                .stroke(Color(hex: 0xE8347A), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .shadow(color: .black.opacity(0.25), radius: 0, y: 3)
        }
        .onAppear { withAnimation(still ? nil : .easeInOut(duration: 1).delay(0.3)) { drawn = true } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Spelloop")
        .accessibilityAddTraits(.isHeader)
    }
}
