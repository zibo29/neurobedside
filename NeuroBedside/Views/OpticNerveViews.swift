import SwiftUI
import NeuroCore

/// Suggested ultrasound settings in small tiles. The power line is always visible; the rest can be folded.
struct MachineSetupPanel: View {
    let setup: TCCD.Setup
    @AppStorage("showMachineSettings") private var open = true

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button { withAnimation(.snappy) { open.toggle() } } label: {
                HStack(spacing: 12) {
                    IconBadge(systemImage: "slider.horizontal.3")
                    Text("Machine settings").font(.callout.weight(.semibold))
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down").rotationEffect(.degrees(open ? 180 : 0)).foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(open ? Text("Open") : Text("Closed"))
            if open {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(setup.settings) { tile($0) }
                }
            }
            Label(setup.power, systemImage: setup.crossesEye ? "exclamationmark.shield.fill" : "bolt.fill")
                .font(.callout.weight(setup.crossesEye ? .semibold : .regular)).fixedSize(horizontal: false, vertical: true)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .foregroundStyle(OnFill(setup.crossesEye ? .orange : nil))
                .background(setup.crossesEye ? Color.orange : Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
        }
        .bedsideCard()
    }

    private func tile(_ s: TCCD.Setting) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Label(s.title, systemImage: s.kind.systemImage).font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7)
            Text(verbatim: s.value).font(.callout.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: 64, alignment: .topLeading)
        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .combine)
    }
}

/// Optic nerve as it looks on ultrasound, in both light and dark mode: black globe, dark nerve, bright band around it, and the
/// dura as a dark line on each side. The bar ends on the inner edges of the dark lines. Below the globe everything is to scale.
struct OpticNerveDrawing: View {
    let diameter: Double?
    let tint: Color

    var body: some View {
        Canvas { context, size in
            let u = min(size.width / 95, size.height / 100)         // drawing space 95 × 100, 5 units = 1 mm
            let mid = size.width / 2
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: mid + x * u, y: y * u) }
            let half = CGFloat(min(max(diameter ?? 5, 3.5), 9)) * 2.5
            let retina: CGFloat = 44, level: CGFloat = 59            // 3 mm apart
            func sheath(_ w: CGFloat) -> Path {
                Path { s in
                    s.move(to: p(-w * 0.8, retina - 4))
                    s.addQuadCurve(to: p(-w, level), control: p(-w, retina + 4))
                    s.addLine(to: p(-w * 0.93, 101))
                    s.addLine(to: p(w * 0.93, 101))
                    s.addLine(to: p(w, level))
                    s.addQuadCurve(to: p(w * 0.8, retina - 4), control: p(w, retina + 4))
                    s.closeSubpath()
                }
            }
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(white: 0.42)))
            context.fill(sheath(half + 3), with: .color(Color(white: 0.06)))       // dura
            context.fill(sheath(half), with: .color(Color(white: 0.88)))           // fluid
            context.fill(Path(CGRect(x: mid - 7.5 * u, y: (retina - 4) * u, width: 15 * u, height: 64 * u)), with: .color(Color(white: 0.3)))

            let globe = Path(ellipseIn: CGRect(x: mid - 30 * u, y: -8 * u, width: 60 * u, height: (retina + 8) * u))
            context.fill(globe, with: .color(Color(white: 0.04)))
            context.stroke(globe, with: .color(Color(white: 0.9)), lineWidth: 2)
            let lens = Path(ellipseIn: CGRect(x: mid - 11 * u, y: -1 * u, width: 22 * u, height: 10 * u))
            context.stroke(lens, with: .color(Color(white: 0.7)), lineWidth: 1.5)

            // Diameter
            var bar = Path()
            bar.move(to: p(-half, level)); bar.addLine(to: p(half, level))
            for x in [-half, half] { bar.move(to: p(x, level - 4)); bar.addLine(to: p(x, level + 4)) }
            context.stroke(bar, with: .color(tint), lineWidth: 3)
            // Distance from the retina, with thin lines that tie the ruler to the nerve
            var levels = Path()
            for y in [retina, level] { levels.move(to: p(y == level ? half + 4 : 0, y)); levels.addLine(to: p(28, y)) }
            context.stroke(levels, with: .color(.white.opacity(0.8)), style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
            var ruler = Path()
            ruler.move(to: p(31, retina)); ruler.addLine(to: p(31, level))
            for y in [retina, level] { ruler.move(to: p(28.5, y)); ruler.addLine(to: p(33.5, y)) }
            context.stroke(ruler, with: .color(.white), lineWidth: 1.5)
            context.draw(Text(verbatim: "3 mm").font(.system(size: 6.8 * u, weight: .semibold)).foregroundStyle(.white), at: p(37.5, level + 8))
            if let diameter {
                context.draw(Text(verbatim: diameter.formatted(.number.precision(.fractionLength(1)))).font(.system(size: 9.5 * u, weight: .bold).monospacedDigit())
                    .foregroundStyle(.white), at: p(-37, level))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

extension TCCD.Setting.Kind {
    var systemImage: String {
        switch self {
        case .probe: return "dot.radiowaves.left.and.right"
        case .depth: return "arrow.down.to.line"
        case .scale, .colour: return "paintpalette.fill"
        case .filter: return "line.3.horizontal.decrease"
        case .gate: return "scope"
        case .angle: return "angle"
        case .velocity: return "speedometer"
        case .gain: return "sun.max.fill"
        case .measure: return "ruler.fill"
        }
    }
}

extension TCCD.SheathFinding {
    var tint: Color {
        switch self {
        case .normal: return .green
        case .borderline: return .orange
        case .widened, .enlarged: return .red
        }
    }
    var systemImage: String {
        switch self {
        case .normal: return "checkmark.circle.fill"
        case .borderline: return "exclamationmark.circle.fill"
        case .widened, .enlarged: return "exclamationmark.triangle.fill"
        }
    }
}

extension TCCD.SignState {
    var tint: Color {
        switch self {
        case .negative: return .green
        case .borderline: return .orange
        case .abnormal: return .red
        }
    }
}

extension Optional where Wrapped == TCCD.SignState {
    var systemImage: String {
        switch self {
        case nil: return "circle.dashed"
        case .negative?: return "checkmark.circle.fill"
        case .borderline?: return "exclamationmark.circle.fill"
        case .abnormal?: return "exclamationmark.triangle.fill"
        }
    }
    var spoken: Text {
        switch self {
        case nil: return Text("Not measured")
        case .negative?: return Text("Normal")
        case .borderline?: return Text("Borderline")
        case .abnormal?: return Text("Abnormal")
        }
    }
}

extension TCCD.ICPScreen {
    var tint: Color {
        switch self {
        case .incomplete: return .gray
        case .unlikely: return .green
        case .uncertain: return .orange
        case .suspected: return .red
        }
    }
    var systemImage: String {
        switch self {
        case .incomplete: return "hourglass"
        case .unlikely: return "checkmark.circle.fill"
        case .uncertain: return "questionmark.circle.fill"
        case .suspected: return "exclamationmark.triangle.fill"
        }
    }
}
