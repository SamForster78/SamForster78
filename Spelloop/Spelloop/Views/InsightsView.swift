import Charts
import SwiftUI

struct InsightsView: View {
    @Environment(PlayerStore.self) private var store
    @Environment(WordBank.self) private var bank
    @State private var game: GameSession?
    @State private var picked: Date?
    @State private var showAll = false

    var body: some View {
        let insights = store.insights
        NavigationStack {
            Group {
                if insights.rounds.isEmpty {
                    ContentUnavailableView("Nothing to show yet", systemImage: "chart.line.uptrend.xyaxis",
                                           description: Text("Play a level and your progress will appear here."))
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            totals(insights)
                            findings(insights)
                            trend(insights)
                            tricky(insights)
                            mastery(insights)
                            patterns(insights)
                        }
                        .padding(16)
                        .frame(maxWidth: 760)
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .background(Color(hex: 0xEFF6FC).ignoresSafeArea())
            .navigationTitle("Progress")
        }
        .fullScreenCover(item: $game) { live in
            GameView(session: live, playNext: { _ in game = nil }, close: { game = nil })
        }
    }

    // MARK: Sections

    private func totals(_ insights: Insights) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 145), spacing: 12)], spacing: 12) {
            stat("\(insights.wordsFound)", "words looped", "circle.dashed.inset.filled")
            stat("\(insights.count(.mastered))", "words mastered", "star.fill")
            stat("\(insights.streak)", insights.streak == 1 ? "day in a row" : "days in a row", "flame.fill")
            stat(Self.duration(insights.secondsPlayed), "played", "clock.fill")
        }
    }

    private static func duration(_ seconds: Double) -> String {
        let minutes = Int(seconds / 60)
        return minutes < 60 ? "\(minutes) min" : "\(minutes / 60) h \(minutes % 60) min"
    }

    private func stat(_ value: String, _ label: String, _ symbol: String) -> some View {
        Card {
            Image(systemName: symbol).foregroundStyle(Theme.chartFound)
            VStack(alignment: .leading, spacing: 0) {
                Text(value).font(.title.bold()).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.6)
                Text(label).font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private func findings(_ insights: Insights) -> some View {
        let list = insights.findings
        Card {
            Text("How it is going").font(.title3.bold()).foregroundStyle(Theme.ink)
            if list.isEmpty {
                Text("After a few more rounds, this will show what is improving and what needs practice.").foregroundStyle(.secondary)
            }
            ForEach(list) { item in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: item.symbol).font(.body.bold()).foregroundStyle(colour(item.tone)).frame(width: 24)
                    Text(item.text).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func colour(_ tone: Insight.Tone) -> Color {
        switch tone {
        case .good: Theme.green
        case .watch: Theme.chartSpelt
        case .info: Theme.chartFound
        }
    }

    @ViewBuilder private func trend(_ insights: Insights) -> some View {
        let weeks = insights.weeks
        if weeks.count >= 2 {
            let shown = weeks.last { $0.start <= (picked ?? .distantFuture) } ?? weeks[weeks.count - 1]
            Card {
                Text("Week by week").font(.title3.bold()).foregroundStyle(Theme.ink)
                Text(caption(shown)).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Chart {
                    ForEach(weeks) { week in
                        LineMark(x: .value("Week", week.start), y: .value("Share", week.foundAlone), series: .value("Line", "Found without help"))
                            .foregroundStyle(by: .value("Line", "Found without help"))
                            .symbol(by: .value("Line", "Found without help"))
                        if let spelling = week.spelling {
                            LineMark(x: .value("Week", week.start), y: .value("Share", spelling), series: .value("Line", "Spelt from memory"))
                                .foregroundStyle(by: .value("Line", "Spelt from memory"))
                                .symbol(by: .value("Line", "Spelt from memory"))
                        }
                    }
                    if picked != nil {
                        RuleMark(x: .value("Week", shown.start)).foregroundStyle(Theme.ink.opacity(0.25)).lineStyle(StrokeStyle(lineWidth: 1))
                    }
                }
                .chartForegroundStyleScale(["Found without help": Theme.chartFound, "Spelt from memory": Theme.chartSpelt])
                .chartYScale(domain: 0...1)
                .chartYAxis {
                    AxisMarks(position: .leading, values: [0, 0.5, 1]) { value in
                        AxisGridLine()
                        AxisValueLabel { if let share = value.as(Double.self) { Text(share, format: .percent.precision(.fractionLength(0))) } }
                    }
                }
                .chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) { _ in AxisValueLabel(format: .dateTime.day().month(.abbreviated)) } }
                .chartLegend(position: .bottom, alignment: .leading)
                .chartXSelection(value: $picked)
                .frame(height: 200)
            }
        }
    }

    private func caption(_ week: WeekPoint) -> String {
        func percent(_ share: Double) -> String { "\(Int((share * 100).rounded()))%" }
        let date = week.start.formatted(.dateTime.day().month(.abbreviated))
        let spelt = week.spelling.map { ", spelt \(percent($0)) from memory" } ?? ""
        return "Week of \(date): found \(percent(week.foundAlone)) without help\(spelt), over \(week.rounds) \(week.rounds == 1 ? "round" : "rounds")."
    }

    private func tricky(_ insights: Insights) -> some View {
        let list = insights.struggling
        return Card {
            Text("Struggling words").font(.title3.bold()).foregroundStyle(Theme.ink)
            if list.isEmpty {
                Text("None right now. Words that go wrong will show up here and come back more often in the puzzles.").foregroundStyle(.secondary)
            } else {
                ForEach(showAll ? list : Array(list.prefix(6))) { stat in
                    HStack(alignment: .center, spacing: 12) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(stat.word).font(.headline).foregroundStyle(Theme.ink)
                            Text(stat.reason).font(.footnote).foregroundStyle(.secondary)
                            if !stat.recentSlips.isEmpty {
                                Text("Wrote: \(stat.recentSlips.joined(separator: ", "))").font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Button { Speaker.shared.speak(stat.word) } label: { Image(systemName: "speaker.wave.2.fill").frame(width: 44, height: 44) }
                            .accessibilityLabel("Say \(stat.word)")
                    }
                    Divider()
                }
                if list.count > 6 { Button(showAll ? "Show fewer" : "Show all \(list.count)") { showAll.toggle() } }
                Button { game = GameFactory.practice(store: store, bank: bank) } label: {
                    Label("Practise these", systemImage: "target").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 13)
                }
                .buttonStyle(KeyButtonStyle(color: Color(hex: 0xE8347A)))
            }
        }
    }

    private func mastery(_ insights: Insights) -> some View {
        let total = max(insights.stats.count, 1)
        return Card {
            Text("Every word so far").font(.title3.bold()).foregroundStyle(Theme.ink)
            Text("A word is mastered once it has been spelt from memory and gone right three times running.").font(.subheadline).foregroundStyle(.secondary)
            ForEach(WordStat.Mastery.allCases, id: \.self) { step in
                bar(step.rawValue, value: "\(insights.count(step))", share: Double(insights.count(step)) / Double(total))
            }
        }
    }

    @ViewBuilder private func patterns(_ insights: Insights) -> some View {
        let list = insights.patterns
        if !list.isEmpty {
            Card {
                Text("Spelling patterns").font(.title3.bold()).foregroundStyle(Theme.ink)
                Text("How often words with each pattern go right. Weakest first.").font(.subheadline).foregroundStyle(.secondary)
                ForEach(list) { bar($0.pattern.rawValue, value: "\(Int(($0.rate * 100).rounded()))%", share: $0.rate) }
            }
        }
    }

    private func bar(_ label: String, value: String, share: Double) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                Spacer()
                Text(value).monospacedDigit().bold()
            }
            .font(.subheadline)
            .foregroundStyle(Theme.ink)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4).fill(Theme.ink.opacity(0.08))
                    RoundedRectangle(cornerRadius: 4).fill(Theme.chartFound).frame(width: geo.size.width * min(max(share, 0), 1))
                }
            }
            .frame(height: 10)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(value)
    }
}
