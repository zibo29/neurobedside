import SwiftUI
import NeuroCore

/// Geometry of our own simplified pictogram (not the ISNCSCI worksheet drawing). Design space 270 × 364.
/// `dx` is the distance from the midline; each level exists once on the right and once on the left.
enum BodyMapLayout {
    static let size = CGSize(width: 270, height: 364)
    static let midX: CGFloat = 135

    /// Trunk levels drawn as horizontal bands, from top to bottom.
    static let bands = ["T3", "T4", "T5", "T6", "T7", "T8", "T9", "T10", "T11", "T12", "L1"]
    static let bandTop: CGFloat = 86
    static let bandHeight: CGFloat = 14

    /// Levels drawn as dots on the front.
    static let front: [(level: String, dx: CGFloat, y: CGFloat)] = [
        ("C3", 19, 67), ("C4", 46, 75), ("T2", 50, 103), ("C5", 85, 143), ("T1", 63, 152),
        ("C6", 119, 226), ("C7", 106, 249), ("C8", 88, 234),
        ("L2", 24, 264), ("L3", 21, 293), ("L4", 18, 326), ("L5", 36, 349)
    ]
    /// Levels tested on the back of the body.
    static let back: [(level: String, dx: CGFloat, y: CGFloat)] = [
        ("C2", 13, 32), ("S4-5", 16, 230), ("S3", 28, 257), ("S2", 25, 293), ("S1", 31, 341)
    ]
    static func isBack(_ level: String) -> Bool { back.contains { $0.level == level } }

    /// Centre of a level in design space.
    static func center(_ level: String, _ side: ISNCSCI.Side, back isBack: Bool) -> CGPoint? {
        let dx: CGFloat, y: CGFloat
        if let p = (isBack ? back : front).first(where: { $0.level == level }) {
            (dx, y) = (p.dx, p.y)
        } else if !isBack, let i = bands.firstIndex(of: level) {
            (dx, y) = (20, bandTop + (CGFloat(i) + 0.5) * bandHeight)
        } else { return nil }
        return CGPoint(x: x(dx, side, back: isBack), y: y)
    }

    /// Front view: the patient faces you, so their right is on your left. Back view: the other way round.
    static func x(_ dx: CGFloat, _ side: ISNCSCI.Side, back: Bool) -> CGFloat {
        (side == .right) == back ? midX + dx : midX - dx
    }
    static func side(atX x: CGFloat, back: Bool) -> ISNCSCI.Side { (x > midX) == back ? .right : .left }

    /// Nearest level to a point, or nil when far from the body.
    static func hit(_ p: CGPoint, back isBack: Bool) -> String? {
        let d = abs(p.x - midX)
        let bottom = bandTop + CGFloat(bands.count) * bandHeight
        if !isBack, d < 37, p.y >= bandTop, p.y < bottom { return bands[Int((p.y - bandTop) / bandHeight)] }
        let nearest = (isBack ? back : front).min { hypot($0.dx - d, $0.y - p.y) < hypot($1.dx - d, $1.y - p.y) }
        guard let n = nearest, hypot(n.dx - d, n.y - p.y) < 34 else { return nil }
        return n.level
    }
}

/// Interactive body: tap or slide a finger over it to choose a level. Fill = sensation, ring = strength.
struct BodyMapView: View {
    let payload: ISNCSCIPayload
    @Binding var level: String
    @Binding var sides: [ISNCSCI.Side]
    @Binding var showBack: Bool

    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width / BodyMapLayout.size.width, geo.size.height / BodyMapLayout.size.height)
            let origin = CGPoint(x: (geo.size.width - BodyMapLayout.size.width * s) / 2,
                                 y: (geo.size.height - BodyMapLayout.size.height * s) / 2)
            Canvas { ctx, _ in
                ctx.translateBy(x: origin.x, y: origin.y)
                ctx.scaleBy(x: s, y: s)
                draw(&ctx)
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { g in
                let p = CGPoint(x: (g.location.x - origin.x) / s, y: (g.location.y - origin.y) / s)
                guard let hit = BodyMapLayout.hit(p, back: showBack) else { return }
                if hit != level { level = hit }
                if sides.count == 1 {   // one side being tested: touching the other half switches side
                    let side = BodyMapLayout.side(atX: p.x, back: showBack)
                    if sides != [side] { sides = [side] }
                }
            })
        }
        .sensoryFeedback(.selection, trigger: level)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Body map"))
        .accessibilityValue(Text(verbatim: "\(level), \(ISNCSCI.landmark(level))"))
        .accessibilityAdjustableAction { direction in
            let all = ISNCSCI.dermatomes
            guard let i = all.firstIndex(of: level) else { return }
            switch direction {
            case .increment: level = all[min(i + 1, all.count - 1)]
            case .decrement: level = all[max(i - 1, 0)]
            @unknown default: break
            }
        }
    }

    // MARK: Colours

    static func sensoryColor(_ v: Int?) -> Color? {
        v.map { ScaleVisual.color(badness: 1 - Double($0) / 2) }
    }
    static func motorColor(_ v: Int?) -> Color? {
        v.map { ScaleVisual.color(badness: 1 - Double($0) / 5) }
    }
    /// Worst of light touch and pin prick; paler while one of the two is still missing.
    private func fill(_ side: ISNCSCI.Side, _ l: String) -> Color? {
        let values = [payload.lt(side, l), payload.pp(side, l)].compactMap { $0 }
        guard let worst = values.min(), let c = Self.sensoryColor(worst) else { return nil }
        return values.count == 2 ? c : c.opacity(0.45)
    }

    // MARK: Drawing

    private func isTagged(_ side: ISNCSCI.Side, _ l: String) -> Bool {
        ISNCSCI.Score.allCases.contains { payload.tag($0, side, l) != nil }
    }
    private func drawStar(_ ctx: GraphicsContext, at c: CGPoint) {
        let box = CGRect(x: c.x - 6, y: c.y - 6, width: 12, height: 12)
        ctx.fill(Path(ellipseIn: box.insetBy(dx: -1, dy: -1)), with: .color(Color(.systemBackground)))
        ctx.fill(Path(ellipseIn: box), with: .color(StarMark.color))
        ctx.draw(Text(verbatim: "*").font(.system(size: 13, weight: .heavy)).foregroundStyle(Color.white), at: CGPoint(x: c.x, y: c.y + 2))
    }

    private func draw(_ ctx: inout GraphicsContext) {
        let skin = GraphicsContext.Shading.color(Color(.systemGray5))
        let mid = BodyMapLayout.midX
        ctx.fill(Path(ellipseIn: CGRect(x: mid - 23, y: 2, width: 46, height: 54)), with: skin)
        ctx.fill(Path(CGRect(x: mid - 11, y: 48, width: 22, height: 22)), with: skin)
        for m in [CGFloat(-1), 1] {
            func p(_ dx: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: mid + m * dx, y: y) }
            func limb(_ points: [CGPoint], _ width: CGFloat) {
                ctx.stroke(Path { $0.addLines(points) }, with: skin,
                           style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            }
            limb([p(50, 82), p(74, 148)], 27)
            limb([p(74, 148), p(95, 212)], 21)
            ctx.fill(Path(ellipseIn: CGRect(x: mid + m * 103 - 22, y: 214, width: 44, height: 48)), with: skin)
            limb([p(23, 246), p(25, 293)], 38)
            limb([p(25, 293), p(25, 338)], 27)
            limb([p(24, 349), p(37, 351)], 20)
        }
        let trunk = trunkPath(mid)
        ctx.fill(trunk, with: skin)
        if !showBack { drawBands(ctx, trunk) }
        if !showBack { drawFace(ctx, mid) }
        for d in showBack ? BodyMapLayout.back : BodyMapLayout.front {
            for side in ISNCSCI.Side.allCases {
                drawDot(ctx, d.level, side, at: CGPoint(x: BodyMapLayout.x(d.dx, side, back: showBack), y: d.y))
            }
        }
    }

    private func trunkPath(_ mid: CGFloat) -> Path {
        Path { p in
            p.move(to: CGPoint(x: mid - 14, y: 62))
            p.addLine(to: CGPoint(x: mid + 14, y: 62))
            p.addQuadCurve(to: CGPoint(x: mid + 56, y: 78), control: CGPoint(x: mid + 48, y: 66))
            p.addQuadCurve(to: CGPoint(x: mid + 37, y: 185), control: CGPoint(x: mid + 46, y: 130))
            p.addQuadCurve(to: CGPoint(x: mid + 42, y: 250), control: CGPoint(x: mid + 38, y: 220))
            p.addLine(to: CGPoint(x: mid - 42, y: 250))
            p.addQuadCurve(to: CGPoint(x: mid - 37, y: 185), control: CGPoint(x: mid - 38, y: 220))
            p.addQuadCurve(to: CGPoint(x: mid - 56, y: 78), control: CGPoint(x: mid - 46, y: 130))
            p.addQuadCurve(to: CGPoint(x: mid - 14, y: 62), control: CGPoint(x: mid - 48, y: 66))
            p.closeSubpath()
        }
    }

    private func drawFace(_ ctx: GraphicsContext, _ mid: CGFloat) {
        let ink = GraphicsContext.Shading.color(Color(.systemGray))
        for dx in [CGFloat(-8), 8] { ctx.fill(Path(ellipseIn: CGRect(x: mid + dx - 2, y: 24, width: 4, height: 4)), with: ink) }
        ctx.stroke(Path { $0.addLines([CGPoint(x: mid - 5, y: 41), CGPoint(x: mid + 5, y: 41)]) },
                   with: ink, style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
    }

    private func drawBands(_ ctx: GraphicsContext, _ trunk: Path) {
        let mid = BodyMapLayout.midX, h = BodyMapLayout.bandHeight
        var clipped = ctx
        clipped.clip(to: trunk)
        for (i, l) in BodyMapLayout.bands.enumerated() {
            let y = BodyMapLayout.bandTop + CGFloat(i) * h
            for side in ISNCSCI.Side.allCases {
                let left = BodyMapLayout.x(1, side, back: false) < mid
                let r = CGRect(x: left ? mid - 46 : mid, y: y + 0.6, width: 46, height: h - 1.2)
                clipped.fill(Path(r), with: .color(fill(side, l) ?? Color(.systemGray4)))
                if l == level && sides.contains(side) {
                    clipped.stroke(Path(r.insetBy(dx: 1, dy: 1)), with: .color(.accentColor), lineWidth: 2.5)
                }
                if isTagged(side, l) { drawStar(ctx, at: CGPoint(x: left ? mid - 24 : mid + 24, y: y + h / 2)) }
            }
            // Number plate on the midline, readable on every colour.
            let plate = CGRect(x: mid - 12, y: y + 1.5, width: 24, height: h - 3)
            ctx.fill(Path(roundedRect: plate, cornerRadius: 4), with: .color(l == level ? .accentColor : Color(.systemBackground)))
            ctx.draw(Text(verbatim: l).font(.system(size: 9.5, weight: .bold)).foregroundStyle(l == level ? Color.white : Color.primary),
                     at: CGPoint(x: mid, y: y + h / 2))
        }
    }

    private func drawDot(_ ctx: GraphicsContext, _ l: String, _ side: ISNCSCI.Side, at c: CGPoint) {
        let r: CGFloat = 11
        func circle(_ radius: CGFloat) -> Path {
            Path(ellipseIn: CGRect(x: c.x - radius, y: c.y - radius, width: 2 * radius, height: 2 * radius))
        }
        let color = fill(side, l)
        if l == level && sides.contains(side) { ctx.fill(circle(r + 4.5), with: .color(.accentColor)) }
        ctx.fill(circle(r + 1), with: .color(Color(.systemBackground)))
        ctx.fill(circle(r), with: .color(color ?? Color(.systemBackground)))
        if ISNCSCI.keyMuscles.contains(l) {
            let m = Self.motorColor(payload.m(side, l))
            ctx.stroke(circle(r - 0.5), with: .color(Color(.systemBackground)), lineWidth: 4.5)
            ctx.stroke(circle(r - 0.5), with: .color(m ?? Color(.systemGray)),
                       style: StrokeStyle(lineWidth: 3, dash: m == nil ? [3, 2.5] : []))
        } else {
            ctx.stroke(circle(r), with: .color(Color(.systemGray)), lineWidth: 0.8)
        }
        ctx.draw(Text(verbatim: l).font(.system(size: l.count > 2 ? 7.5 : 9.5, weight: .heavy)).foregroundStyle(color == nil ? Color.primary : Color.black), at: c)
        if isTagged(side, l) { drawStar(ctx, at: CGPoint(x: c.x + (c.x < BodyMapLayout.midX ? -10 : 10), y: c.y - 10)) }
    }
}
