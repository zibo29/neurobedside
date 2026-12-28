import SwiftUI
import NeuroCore

/// Sliding switch between the two drawings: anatomy on the left, ultrasound on the right, one over the other in between.
/// It follows the finger and stops at every quarter.
struct TCCDBlendSwitch: View {
    /// 0 = anatomy, 1 = ultrasound.
    @Binding var blend: Double
    /// Value while the finger is down: the stored one changes only at the end.
    @Binding var live: Double?
    @State private var start: Double?
    @GestureState private var dragging = false

    private static let height: CGFloat = 48, margin: CGFloat = 16, line: CGFloat = 35

    var body: some View {
        let value = live ?? blend
        GeometryReader { geo in
            let w = geo.size.width, travel = max(1, w - 2 * Self.margin)
            ZStack(alignment: .topLeading) {
                // Each word lights up as much as its drawing shows.
                RoundedRectangle(cornerRadius: 10).fill(Color(.tertiarySystemFill))
                RoundedRectangle(cornerRadius: 10).fill(LinearGradient(
                    stops: [.init(color: Color.accentColor.opacity(0.38 * (1 - value)), location: 0.2),
                            .init(color: Color.accentColor.opacity(0.38 * value), location: 0.8)],
                    startPoint: .leading, endPoint: .trailing))
                HStack(spacing: 0) {
                    name("Anatomy", 1 - value)
                    name("Ultrasound", value)
                }
                .frame(height: 28)
                Capsule().fill(Color.primary.opacity(0.22)).frame(width: travel, height: 3)
                    .position(x: w / 2, y: Self.line)
                ForEach(0..<5) { i in
                    Circle().fill(Color.primary.opacity(0.45)).frame(width: 5, height: 5)
                        .position(x: Self.margin + travel * CGFloat(i) / 4, y: Self.line)
                }
                Circle().fill(Color.accentColor).frame(width: 16, height: 16)
                    .overlay(Circle().stroke(.white, lineWidth: 2))
                    .position(x: Self.margin + travel * value, y: Self.line)
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 5)
                .updating($dragging) { _, state, _ in state = true }
                .onChanged { g in
                    let from = start ?? value
                    start = from
                    live = min(max(from + Double(g.translation.width / travel), 0), 1)
                }
                // Only if the finger did not slide: a word shows its drawing, a point of the line its mixture.
                .exclusively(before: SpatialTapGesture().onEnded { g in
                    let x = Double((g.location.x - Self.margin) / travel)
                    stop(at: g.location.y < 26 ? (x < 0.5 ? 0 : 1) : min(max((x * 4).rounded() / 4, 0), 1))
                }))
        }
        .frame(height: Self.height)
        // At the end of the drag, and also when the system interrupts it.
        .onChange(of: dragging) { _, on in
            if !on, let live { stop(at: (live * 4).rounded() / 4) }
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .sensoryFeedback(.selection, trigger: Int((value * 4).rounded()))
        .accessibilityRepresentation {
            Slider(value: $blend, in: 0...1, step: 0.25) { Text("Drawing") }
                .accessibilityValue(Text("Anatomy \(100 - Int(blend * 100))%, ultrasound \(Int(blend * 100))%"))
        }
    }

    private func stop(at value: Double) {
        withAnimation(.snappy) { blend = value; live = nil }
        start = nil
    }

    private func name(_ title: LocalizedStringKey, _ weight: Double) -> some View {
        Text(title).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
            .opacity(0.5 + 0.5 * weight)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity)
    }
}

/// The arteries as on the ultrasound screen, probe at the top. Skull, brain and coloured arteries are drawn in the picture;
/// names, scales and the selected artery are drawn here from `TCCD.mapFrame`, which comes from the same model.
struct TCCDMap2D: View {
    let window: TCCD.Window
    let probeSide: TCCD.Side
    /// 0 = anatomy, 1 = ultrasound: in between the two pictures, drawn from the same model, lie one over the other.
    let blend: Double
    @Binding var selected: TCCD.Site?

    private struct Item: Identifiable {
        let id: Int
        let segment: TCCD.MapSegment
        let site: TCCD.Site?
        let flow: TCCD.Flow?
        let points: [CGPoint]
        let labelAt: CGPoint
    }

    private var data: TCCD.MapFrame { TCCD.mapFrame(window) }
    /// Orbital and submandibular show one side only: the picture is the right side, mirrored for the left.
    private var isOneSided: Bool { window == .orbital || window == .submandibular }
    private var isMirrored: Bool { isOneSided && probeSide == .left }
    private func picture(_ name: String) -> some View {
        Image(name + window.rawValue.capitalized).resizable()
            .scaleEffect(x: isMirrored ? -1 : 1)
            .accessibilityHidden(true)
    }

    private var items: [Item] {
        let d = data
        func place(_ p: [Double]) -> CGPoint { CGPoint(x: isMirrored ? d.width - p[0] : p[0], y: p[1]) }
        return d.segments.enumerated().map { i, s in
            let side: TCCD.Side?
            switch s.place {
            case .near: side = probeSide
            case .far: side = probeSide == .right ? .left : .right
            case .right: side = .right
            case .left: side = .left
            case .middle: side = nil
            }
            let flow = s.vessel.flatMap { TCCD.expectedFlow($0, side: side, window: window, probeSide: probeSide) }
            return Item(id: i, segment: s, site: s.vessel.map { TCCD.Site($0, side) }, flow: flow,
                        points: s.points.map(place), labelAt: place(s.labelAt))
        }
    }

    var body: some View {
        let d = data, items = self.items
        let active = items.filter { $0.flow != nil }
        return GeometryReader { geo in
            let k = geo.size.width / d.width            // points per mm
            let u = geo.size.width / 160                // the same size of text and lines in every window
            ZStack(alignment: .topLeading) {
                picture("TCCDAnatomy")
                picture("TCCDUltrasound").opacity(blend)
                scales(d, k, u).opacity(blend)
                ForEach(active.filter { $0.site == selected }) { outline($0, k, u) }
                // The grey arteries belong to the anatomy: their names fade with it.
                ForEach(items) { name($0, k, u).opacity($0.flow == nil ? 1 - blend : 1) }
                sideNames(geo.size, u)
                UnevenRoundedRectangle(bottomLeadingRadius: 2 * u, bottomTrailingRadius: 2 * u).fill(Color.white)
                    .frame(width: 16 * u, height: (d.probe[1] + 1.6) * k)          // down to the first echoes
                    .position(x: d.probe[0] * k, y: (d.probe[1] + 1.6) * k / 2)
                    .accessibilityHidden(true)
                // On its own layer: a gesture on the ZStack merges a window with one artery into a frame as large as the map.
                Color.clear.contentShape(Rectangle())
                    .gesture(SpatialTapGesture().onEnded { tap($0.location, active, k) })
                    .accessibilityHidden(true)
                ForEach(active) { button($0, k) }
            }
        }
        .aspectRatio(d.width / d.height, contentMode: .fit)
        .background(Color.black)
        .clipShape(RoundedRectangle(cornerRadius: Bedside.corner))
        .overlay(RoundedRectangle(cornerRadius: Bedside.corner).stroke(Color.secondary.opacity(0.4), lineWidth: 1))
        .environment(\.colorScheme, .dark)
        .id("\(window.rawValue)-\(probeSide.rawValue)")
        .transition(.opacity)
        .dynamicTypeSize(...DynamicTypeSize.large)       // the drawing does not grow with the text; the card below does
    }

    private func line(_ item: Item, _ k: CGFloat) -> Path {
        var p = Path()
        p.addLines(item.points.map { CGPoint(x: $0.x * k, y: $0.y * k) })
        return p
    }

    /// Yellow edge around the selected artery.
    private func outline(_ item: Item, _ k: CGFloat, _ u: CGFloat) -> some View {
        let w = CGFloat(item.segment.width) * k
        return ZStack {
            line(item, k).stroke(Color.yellow, style: StrokeStyle(lineWidth: w + 3.4 * u, lineCap: .round, lineJoin: .round))
            line(item, k).stroke(Color.black, style: StrokeStyle(lineWidth: w + 1.2 * u, lineCap: .round, lineJoin: .round))
                .blendMode(.destinationOut)
        }
        .compositingGroup()
        .accessibilityHidden(true)
    }

    private func name(_ item: Item, _ k: CGFloat, _ u: CGFloat) -> some View {
        let on = item.site != nil && item.site == selected
        return Text(LocalizedStringKey(item.segment.label))
            .font(.system(size: (item.flow == nil ? 4 : 4.8) * u, weight: .bold))
            .foregroundStyle(on ? Color.yellow : Color.white.opacity(item.flow == nil ? 0.85 : 1))
            .shadow(color: .black, radius: 1).shadow(color: .black, radius: 1).shadow(color: .black.opacity(0.7), radius: 2)
            .fixedSize()
            .position(x: item.labelAt.x * k, y: item.labelAt.y * k)
            .accessibilityHidden(true)
    }

    private func sideNames(_ size: CGSize, _ u: CGFloat) -> some View {
        func corner(_ t: LocalizedStringKey, _ trailing: Bool, _ y: CGFloat) -> some View {
            Text(t).fixedSize()
                .frame(width: size.width - 8 * u, alignment: trailing ? .trailing : .leading)
                .position(x: size.width / 2, y: y * u)
        }
        return ZStack {
            if window == .temporal {
                corner("Front", false, 6)
                corner("Back", true, 6)
                corner(probeSide == .right ? "Right" : "Left", true, 27)
                corner(probeSide == .right ? "Left" : "Right", true, 122)
            } else if isOneSided {
                corner(probeSide == .right ? "Right" : "Left", false, 6)
            } else {
                corner("Right", false, 6)
                corner("Left", true, 6)
            }
        }
        .font(.caption.bold()).foregroundStyle(.white)
        .shadow(color: .black, radius: 1).shadow(color: .black, radius: 2)
        .accessibilityHidden(true)
    }

    /// Colour scale and depth in centimetres, as on the machine.
    private func scales(_ d: TCCD.MapFrame, _ k: CGFloat, _ u: CGFloat) -> some View {
        Canvas { context, size in
            var depth = 10.0
            while d.probe[1] + depth < d.height - 2 {
                let y = (d.probe[1] + depth) * k, long = Int(depth) % 50 == 0
                var tick = Path()
                tick.move(to: CGPoint(x: 0, y: y)); tick.addLine(to: CGPoint(x: (long ? 4 : 2.2) * u, y: y))
                context.stroke(tick, with: .color(.white.opacity(0.6)), lineWidth: 0.6 * u)
                if long {
                    context.draw(Text(verbatim: "\(Int(depth) / 10) cm").font(.system(size: 3.8 * u, weight: .medium)).foregroundStyle(.white.opacity(0.75)),
                                 at: CGPoint(x: 5.5 * u, y: y), anchor: .leading)
                }
                depth += 10
            }
            let bar = CGRect(x: 6 * u, y: 13 * u, width: 3.4 * u, height: 28 * u)
            context.fill(Path(bar), with: .linearGradient(
                Gradient(stops: [.init(color: Color(red: 1, green: 0.82, blue: 0.23), location: 0), .init(color: Color(red: 1, green: 0.23, blue: 0.13), location: 0.25),
                                 .init(color: Color(red: 0.42, green: 0.02, blue: 0.02), location: 0.47), .init(color: .black, location: 0.5),
                                 .init(color: Color(red: 0.02, green: 0.06, blue: 0.42), location: 0.53), .init(color: Color(red: 0.11, green: 0.42, blue: 1), location: 0.75),
                                 .init(color: Color(red: 0.5, green: 0.91, blue: 1), location: 1)]),
                startPoint: CGPoint(x: bar.midX, y: bar.minY), endPoint: CGPoint(x: bar.midX, y: bar.maxY)))
        }
        .accessibilityHidden(true)
    }

    /// Element for VoiceOver over the artery; touches are read by the whole map, which picks the nearest artery.
    private func button(_ item: Item, _ k: CGFloat) -> some View {
        let box = line(item, k).boundingRect.insetBy(dx: -8, dy: -8)
        let on = item.site == selected
        return Color.clear
            .frame(width: box.width, height: box.height)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: [item.site?.vessel.title, item.site?.side?.title].compactMap { $0 }.joined(separator: ", ")))
            .accessibilityValue(Text(verbatim: item.flow?.title ?? ""))
            .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { selected = on ? nil : item.site }
            .position(x: box.midX, y: box.midY)              // after the accessibility lines, or every frame is the whole map
            .allowsHitTesting(false)
    }

    private func tap(_ at: CGPoint, _ active: [Item], _ k: CGFloat) {
        let p = CGPoint(x: at.x / k, y: at.y / k)
        let nearest = active.map { ($0, Self.distance(p, $0.points) - CGFloat($0.segment.width) / 2) }.min { $0.1 < $1.1 }
        guard let nearest, nearest.1 * k < 24 else { selected = nil; return }
        selected = selected == nearest.0.site ? nil : nearest.0.site
    }

    private static func distance(_ p: CGPoint, _ line: [CGPoint]) -> CGFloat {
        var best = CGFloat.infinity
        for (a, b) in zip(line, line.dropFirst()) {
            let dx = b.x - a.x, dy = b.y - a.y, l = dx * dx + dy * dy
            let t = l > 0 ? max(0, min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / l)) : 0
            best = min(best, hypot(p.x - a.x - t * dx, p.y - a.y - t * dy))
        }
        return best
    }
}
