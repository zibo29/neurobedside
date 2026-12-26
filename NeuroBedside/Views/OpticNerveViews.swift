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

/// Schematic eye and optic nerve seen from above. The sheath widens with the value typed; the bar marks where to measure.
struct OpticNerveDrawing: View {
    let diameter: Double?
    let tint: Color

    var body: some View {
        Canvas { context, size in
            let u = min(size.width / 95, size.height / 100)         // drawing space 95 × 100
            let mid = size.width / 2
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: mid + x * u, y: y * u) }
            let half = CGFloat(min(max(diameter ?? 5, 3), 9)) * 2.2  // half width of the sheath at the measuring point
            let retina: CGFloat = 52, level: CGFloat = 70

            var sheath = Path()
            sheath.move(to: p(-half * 0.7, retina - 2))
            sheath.addQuadCurve(to: p(-half, level), control: p(-half, retina + 6))
            sheath.addLine(to: p(-half * 0.9, 98))
            sheath.addLine(to: p(half * 0.9, 98))
            sheath.addLine(to: p(half, level))
            sheath.addQuadCurve(to: p(half * 0.7, retina - 2), control: p(half, retina + 6))
            context.fill(sheath, with: .color(tint.opacity(0.25)))
            context.stroke(sheath, with: .color(tint), lineWidth: 1.5)

            var nerve = Path()
            nerve.addRect(CGRect(x: mid - 5.5 * u, y: (retina - 2) * u, width: 11 * u, height: (100 - retina) * u))
            context.fill(nerve, with: .color(.secondary.opacity(0.45)))

            let globe = Path(ellipseIn: CGRect(x: mid - 27 * u, y: 2 * u, width: 54 * u, height: (retina - 2) * u))
            context.fill(globe, with: .color(Color(white: 0.96)))
            context.stroke(globe, with: .color(Color(white: 0.5)), lineWidth: 2)
            let lens = Path(ellipseIn: CGRect(x: mid - 10 * u, y: 5 * u, width: 20 * u, height: 8 * u))
            context.stroke(lens, with: .color(Color(white: 0.5)), lineWidth: 1.5)

            // Width at 3 mm
            var bar = Path()
            bar.move(to: p(-half, level)); bar.addLine(to: p(half, level))
            for x in [-half, half] { bar.move(to: p(x, level - 4)); bar.addLine(to: p(x, level + 4)) }
            context.stroke(bar, with: .color(.primary), lineWidth: 2.5)
            // Distance from the retina
            var ruler = Path()
            ruler.move(to: p(25, retina)); ruler.addLine(to: p(25, level))
            for y in [retina, level] { ruler.move(to: p(22.5, y)); ruler.addLine(to: p(27.5, y)) }
            context.stroke(ruler, with: .color(.secondary), lineWidth: 1.5)
            context.draw(Text(verbatim: "3 mm").font(.caption2.weight(.semibold)).foregroundStyle(.secondary), at: p(38, (retina + level) / 2 + 3))
            if let diameter {
                context.draw(Text(verbatim: diameter.formatted(.number.precision(.fractionLength(1)))).font(.headline.monospacedDigit()), at: p(-34, level))
            }
        }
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
