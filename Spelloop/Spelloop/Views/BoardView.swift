import SwiftUI

/// One letter as a raised key.
struct TileView: View, Equatable {
    enum Face: Equatable { case raised, pressed, looped(Color), hint, missed }

    var letter: String
    var size: CGFloat
    var face: Face
    var edge: Color

    private var fill: Color {
        switch face {
        case .raised: .white
        case .pressed: Color(hex: 0xFFE27A)
        case .looped(let colour): colour.opacity(0.30)
        case .hint: Color(hex: 0xFFC61A)
        case .missed: Color(hex: 0xFFD9D9)
        }
    }

    private var sunk: Bool { face == .pressed }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
        let depth = size * 0.11
        ZStack {
            shape.fill(edge).offset(y: depth)
            ZStack {
                shape.fill(.white)
                shape.fill(fill)
                shape.fill(LinearGradient(colors: [.white.opacity(0.75), .clear, .black.opacity(0.07)], startPoint: .top, endPoint: .bottom))
                shape.strokeBorder(.white.opacity(0.9), lineWidth: max(size * 0.03, 1))
                Text(letter)
                    .font(.system(size: size * 0.6, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .minimumScaleFactor(0.5)
            }
            .offset(y: sunk ? depth * 0.85 : 0)
        }
        .frame(width: size, height: size - depth)
        .frame(width: size, height: size, alignment: .top)
    }
}

/// The capsule drawn round a word, from the middle of its first tile to the middle of its last.
struct LoopShape: Shape {
    var from: CGPoint
    var to: CGPoint
    var radius: CGFloat

    func path(in rect: CGRect) -> Path {
        let dx = to.x - from.x, dy = to.y - from.y
        let length = hypot(dx, dy)
        let capsule = Path(roundedRect: CGRect(x: -radius, y: -radius, width: length + radius * 2, height: radius * 2), cornerRadius: radius)
        return capsule.applying(CGAffineTransform(translationX: from.x, y: from.y).rotated(by: atan2(dy, dx)))
    }
}

/// A glossy tube that draws itself round a found word.
struct LoopRing: View {
    var from: CGPoint
    var to: CGPoint
    var radius: CGFloat
    var colour: Color
    var dashed = false
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var drawn: CGFloat = 0

    var body: some View {
        let shape = LoopShape(from: from, to: to, radius: radius)
        let width = max(radius * 0.26, 3)
        let line = StrokeStyle(lineWidth: width, lineCap: .round, dash: dashed ? [width * 2, width * 1.6] : [])
        ZStack {
            shape.trim(from: 0, to: drawn).stroke(.black.opacity(0.28), style: line).offset(y: width * 0.7)
            shape.trim(from: 0, to: drawn).stroke(colour, style: line)
            if !dashed {
                shape.trim(from: 0, to: drawn).stroke(.white.opacity(0.55), style: StrokeStyle(lineWidth: width * 0.28, lineCap: .round)).offset(y: -width * 0.22)
            }
        }
        .onAppear { withAnimation(still ? nil : .easeOut(duration: 0.55)) { drawn = 1 } }
        .allowsHitTesting(false)
    }
}

struct BoardView: View {
    let session: GameSession
    let lowerCase: Bool
    let cell: CGFloat

    @Environment(\.accessibilityReduceMotion) private var still
    @State private var arrived = false

    private var puzzle: Puzzle { session.puzzle }
    private var style: StageStyle { StageStyle.of(session.stage) }
    private var width: CGFloat { cell * CGFloat(puzzle.cols) }
    private var height: CGFloat { cell * CGFloat(puzzle.rows) }

    private func centre(_ c: Cell) -> CGPoint {
        // Nudged up a little, because a tile's face sits above its 3D edge.
        CGPoint(x: (CGFloat(c.col) + 0.5) * cell, y: (CGFloat(c.row) + 0.5) * cell - cell * 0.05)
    }

    var body: some View {
        let looped = loopedColours
        let selected = Set(session.selection)
        ZStack(alignment: .topLeading) {
            VStack(spacing: 0) {
                ForEach(0..<puzzle.rows, id: \.self) { row in
                    HStack(spacing: 0) {
                        ForEach(0..<puzzle.cols, id: \.self) { col in
                            tile(Cell(row: row, col: col), looped: looped, selected: selected)
                        }
                    }
                }
            }
            ForEach(session.found) { item in
                LoopRing(from: centre(item.placement.start), to: centre(item.placement.end), radius: cell * 0.44, colour: Theme.loop(item.colour))
            }
            if session.phase == .timeUp {
                ForEach(puzzle.placements.filter { !session.isFound($0.word) }, id: \.word) { item in
                    LoopRing(from: centre(item.start), to: centre(item.end), radius: cell * 0.44, colour: Theme.red, dashed: true)
                }
            }
            if let first = session.selection.first, let last = session.selection.last, session.selection.count > 1 {
                LoopShape(from: centre(first), to: centre(last), radius: cell * 0.46)
                    .stroke(Theme.loop(session.found.count), style: StrokeStyle(lineWidth: max(cell * 0.11, 3), lineCap: .round))
                    .allowsHitTesting(false)
            }
        }
        .frame(width: width, height: height)
        .contentShape(Rectangle())
        .gesture(drag)
        .padding(cell * 0.2)
        .background { tray }
        .modifier(Shake(travel: CGFloat(session.misses)))
        .animation(still ? nil : .linear(duration: 0.3), value: session.misses)
        .rotation3DEffect(.degrees(arrived || still ? 0 : 55), axis: (x: 1, y: 0, z: 0), perspective: 0.5)
        .scaleEffect(arrived || still ? 1 : 0.8)
        .onAppear { withAnimation(.spring(response: 0.7, dampingFraction: 0.7)) { arrived = true } }
        .sensoryFeedback(.selection, trigger: session.selection.count)
        .sensoryFeedback(.success, trigger: session.found.count)
        .sensoryFeedback(.error, trigger: session.misses)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Letter grid, \(puzzle.rows) rows by \(puzzle.cols) columns")
    }

    /// The board the tiles sit in, with its own thick front edge.
    private var tray: some View {
        let shape = RoundedRectangle(cornerRadius: cell * 0.5, style: .continuous)
        return ZStack {
            shape.fill(Theme.navy.opacity(0.35)).offset(y: cell * 0.5).blur(radius: 10)
            shape.fill(style.edge).overlay(shape.fill(.black.opacity(0.35))).offset(y: cell * 0.26)
            shape.fill(style.edge)
            shape.fill(LinearGradient(colors: [.white.opacity(0.28), .clear], startPoint: .top, endPoint: .bottom))
            shape.strokeBorder(.white.opacity(0.35), lineWidth: 2)
        }
    }

    private var loopedColours: [Cell: Int] {
        var map: [Cell: Int] = [:]
        for item in session.found { for c in item.placement.cells { map[c] = item.colour } }
        return map
    }

    private func tile(_ c: Cell, looped: [Cell: Int], selected: Set<Cell>) -> some View {
        let colour = looped[c]
        let face: TileView.Face = selected.contains(c) || session.anchor == c ? .pressed
            : (session.hintCell == c ? .hint : (colour.map { .looped(Theme.loop($0)) } ?? .raised))
        let letter = String(puzzle[c])
        let order = session.found.last?.placement.cells.firstIndex(of: c) ?? 0
        return TileView(letter: lowerCase ? letter.lowercased() : letter, size: cell * 0.92, face: face, edge: style.edge.opacity(0.75))
            .equatable()
            .frame(width: cell, height: cell)
            .rotation3DEffect(.degrees(colour != nil && !still ? 360 : 0), axis: (x: 1, y: 0, z: 0), perspective: 0.4)
            .animation(still ? nil : .easeInOut(duration: 0.5).delay(Double(order) * 0.05), value: colour != nil)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(letter), row \(c.row + 1), column \(c.col + 1)")
            .accessibilityAddTraits(colour != nil ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction {
                session.drag(from: c, rowOffset: 0, colOffset: 0)
                session.endDrag()
            }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let col = Int((value.startLocation.x / cell).rounded(.down)), row = Int((value.startLocation.y / cell).rounded(.down))
                let start = Cell(row: min(max(row, 0), puzzle.rows - 1), col: min(max(col, 0), puzzle.cols - 1))
                let middle = CGPoint(x: (CGFloat(start.col) + 0.5) * cell, y: (CGFloat(start.row) + 0.5) * cell)
                session.drag(from: start, rowOffset: Double((value.location.y - middle.y) / cell), colOffset: Double((value.location.x - middle.x) / cell))
            }
            .onEnded { _ in session.endDrag() }
    }
}

private struct Shake: GeometryEffect {
    var travel: CGFloat
    var animatableData: CGFloat {
        get { travel }
        set { travel = newValue }
    }
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 6 * sin(travel * .pi * 4), y: 0))
    }
}
