import SwiftUI

enum Theme {
    static let navy = Color(red: 0.02, green: 0.11, blue: 0.27)
    static let ink = Color(red: 0.05, green: 0.16, blue: 0.36)
    static let amber = Color(red: 0.96, green: 0.62, blue: 0.11)
    /// Electric blue from the SMF mark.
    static let accent = Color(red: 0.12, green: 0.64, blue: 1)
    static let green = Color(red: 0.13, green: 0.55, blue: 0.30)
    static let red = Color(red: 0.80, green: 0.22, blue: 0.22)

    /// The two chart lines. Checked for colour-blind separation and contrast on white.
    static let chartFound = Color(hex: 0x1478D4)
    static let chartSpelt = Color(hex: 0xC75F00)

    /// One colour per found word. A word's loop and its chip on the list always match.
    static let loops: [Color] = [
        Color(hex: 0xE8347A), Color(hex: 0x0F9D58), Color(hex: 0x7B3FE4), Color(hex: 0xE86A10), Color(hex: 0x1478D4),
        Color(hex: 0xC4161C), Color(hex: 0x00898F), Color(hex: 0xB5179E), Color(hex: 0x5B7F00), Color(hex: 0x3D4DB7),
    ]
    static func loop(_ index: Int) -> Color { loops[index % loops.count] }
}

/// The look of each stage: a sky, and the colour of the tiles' 3D edge.
struct StageStyle {
    var top: Color
    var bottom: Color
    var edge: Color
    var symbol: String

    static let all: [StageStyle] = [
        .init(top: Color(hex: 0x7BD8F7), bottom: Color(hex: 0x52B85C), edge: Color(hex: 0x2E8540), symbol: "leaf.fill"),
        .init(top: Color(hex: 0x4FC3F7), bottom: Color(hex: 0x0A6EBD), edge: Color(hex: 0x0B5A9A), symbol: "fish.fill"),
        .init(top: Color(hex: 0xFFC857), bottom: Color(hex: 0xE4572E), edge: Color(hex: 0xB23A17), symbol: "sun.horizon.fill"),
        .init(top: Color(hex: 0x9BE15D), bottom: Color(hex: 0x067A5B), edge: Color(hex: 0x05614A), symbol: "tortoise.fill"),
        .init(top: Color(hex: 0xFF8A5C), bottom: Color(hex: 0x8E1B3A), edge: Color(hex: 0x74142E), symbol: "flame.fill"),
        .init(top: Color(hex: 0x7B5BE6), bottom: Color(hex: 0x141B4D), edge: Color(hex: 0x30237A), symbol: "sparkles"),
    ]
    static func of(_ stage: Int) -> StageStyle { all[min(max(stage, 0), all.count - 1)] }

    var sky: LinearGradient { LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom) }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

struct Card<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: Theme.navy.opacity(0.10), radius: 8, y: 4)
    }
}

/// A chunky key with a thick bottom edge that sinks when pressed.
struct KeyButtonStyle: ButtonStyle {
    var color: Color
    var depth: CGFloat = 6
    var corner: CGFloat = 18
    var foreground: Color = .white
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed ? depth - 1 : 0
        let shape = RoundedRectangle(cornerRadius: corner, style: .continuous)
        configuration.label
            .foregroundStyle(foreground)
            .background {
                shape.fill(color)
                    .overlay(shape.fill(LinearGradient(colors: [.white.opacity(0.32), .clear], startPoint: .top, endPoint: .center)))
            }
            .offset(y: down)
            .background { shape.fill(color).overlay(shape.fill(.black.opacity(0.32))).offset(y: depth) }
            .padding(.bottom, depth)
            .saturation(enabled ? 1 : 0.2)
            .opacity(enabled ? 1 : 0.6)
            .animation(.spring(response: 0.18, dampingFraction: 0.6), value: configuration.isPressed)
            .contentShape(shape)
    }
}

struct StarRow: View {
    var stars: Int
    var size: CGFloat = 12
    var empty: Color = .black.opacity(0.22)

    var body: some View {
        HStack(spacing: size * 0.15) {
            ForEach(0..<3, id: \.self) { i in
                Image(systemName: "star.fill")
                    .font(.system(size: size, weight: .bold))
                    .foregroundStyle(i < stars ? Color(hex: 0xFFC61A) : empty)
                    .shadow(color: i < stars ? .black.opacity(0.35) : .clear, radius: 0, y: size * 0.08)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(stars) of 3 stars")
    }
}

/// Wraps its children onto as many lines as they need, centred.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    private func lines(_ width: CGFloat, _ subviews: Subviews) -> [(items: [(Int, CGSize)], width: CGFloat, height: CGFloat)] {
        var lines: [(items: [(Int, CGSize)], width: CGFloat, height: CGFloat)] = []
        for (i, view) in subviews.enumerated() {
            let size = view.sizeThatFits(.unspecified)
            if let last = lines.last, last.width + spacing + size.width <= width {
                lines[lines.count - 1].items.append((i, size))
                lines[lines.count - 1].width += spacing + size.width
                lines[lines.count - 1].height = max(last.height, size.height)
            } else {
                lines.append(([(i, size)], size.width, size.height))
            }
        }
        return lines
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 320
        let rows = lines(width, subviews)
        return CGSize(width: width, height: rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(rows.count - 1, 0)))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for line in lines(bounds.width, subviews) {
            var x = bounds.midX - line.width / 2
            for (index, size) in line.items {
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += line.height + spacing
        }
    }
}

extension Double {
    /// 75 becomes "1:15".
    var clock: String {
        let s = Int(self.rounded(.up))
        return "\(s / 60):" + String(format: "%02d", s % 60)
    }
}
