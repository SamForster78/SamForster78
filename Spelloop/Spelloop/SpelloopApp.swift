import SwiftUI

@main
struct SpelloopApp: App {
    @State private var store: PlayerStore
    @State private var bank: WordBank

    init() {
        let store = PlayerStore(), bank = WordBank()
        #if DEBUG
        if ProcessInfo.processInfo.environment["SPELLOOP_SEED"] == "1" { store.seedForScreenshots(words: bank.words(for: 3)) }
        #endif
        _store = State(initialValue: store)
        _bank = State(initialValue: bank)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(bank)
                .fontDesign(.rounded)
                .tint(Theme.accent)
                .smfSplash()
                .task {
                    Speaker.shared.effectsOn = store.soundsOn
                    await bank.refresh()
                }
                .onChange(of: store.soundsOn) { _, on in Speaker.shared.effectsOn = on }
        }
    }
}

struct RootView: View {
    @State private var tab = RootView.firstTab

    var body: some View {
        TabView(selection: $tab) {
            HomeView()
                .tabItem { Label("Play", systemImage: "gamecontroller.fill") }
                .tag(0)
            InsightsView()
                .tabItem { Label("Progress", systemImage: "chart.line.uptrend.xyaxis") }
                .tag(1)
        }
    }

    private static var firstTab: Int {
        #if DEBUG
        ProcessInfo.processInfo.environment["SPELLOOP_SCREEN"] == "progress" ? 1 : 0
        #else
        0
        #endif
    }
}
