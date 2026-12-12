import SwiftUI
import NeuroCore

// MARK: - Investigational-use banner

/// Compact, always visible reminder; tap it to read the full notice.
struct InvestigationalBanner: View {
    @State private var showNotice = false
    var body: some View {
        Button { showNotice = true } label: {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                Text("Investigational – not for clinical decision-making")
                    .lineLimit(1).minimumScaleFactor(0.7)
                Image(systemName: "info.circle")
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.black)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 30)
            .background(Color.yellow, ignoresSafeAreaEdges: [])
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .alert("Investigational use only", isPresented: $showNotice) {
            Button("Close", role: .cancel) {}
        } message: { Text(Disclaimer.mdr) }
    }
}

extension View {
    /// Puts the investigational-use banner above a whole screen or sheet.
    /// Currently unused: Dave asked for the banner on the patient list (first page) only.
    func investigationalBanner() -> some View {
        VStack(spacing: 0) {
            InvestigationalBanner()
            self
        }
        .oledBackground()
    }
}

// MARK: - Tiles

/// Tile with the icon above the text, so long labels stay readable in two columns.
struct TallTile: View {
    let title: String
    let systemImage: String
    let selected: Bool
    var tint: Color = .orange
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: systemImage).font(.title3)
                    Spacer()
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(selected ? Color.black : Color.secondary)
                }
                Text(title).font(.callout.weight(.semibold)).multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .foregroundStyle(selected ? Color.black : Color.primary)
            .background(selected ? tint : Color(.secondarySystemBackground),
                        in: RoundedRectangle(cornerRadius: Bedside.corner))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Tap-to-count tile: what to look for, how many are needed, and a way to undo.
struct CountTile: View {
    let title: LocalizedStringKey
    let example: LocalizedStringKey
    let systemImage: String
    let count: Int
    let target: Int
    var tint: Color = .accentColor
    let add: () -> Void
    let remove: () -> Void

    private var reached: Bool { count >= target }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: systemImage).font(.title2).foregroundStyle(OnFill(reached ? .green : tint))
                    .frame(width: 48, height: 48)
                    .background(reached ? Color.green : tint, in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.callout.weight(.semibold))
                    Text(example).font(.caption).foregroundStyle(.secondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            HStack(spacing: 8) {
                ForEach(0..<target, id: \.self) { i in
                    Image(systemName: i < count ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(i < count ? Color.green : Color.secondary)
                }
                Text("\(count) seen · \(target) needed").font(.caption.weight(.semibold)).monospacedDigit()
                    .foregroundStyle(reached ? Color.green : Color.secondary)
                Spacer(minLength: 0)
                Button(action: remove) { Image(systemName: "minus").frame(width: 32, height: 32) }
                    .buttonStyle(.bordered).disabled(count == 0)
                    .accessibilityLabel(Text("Remove one"))
                Button(action: add) { Image(systemName: "plus").foregroundStyle(OnFill(tint)).frame(width: 44, height: 32) }
                    .buttonStyle(.borderedProminent).tint(tint)
                    .accessibilityLabel(Text("Add one"))
            }
        }
        .padding(12)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: Bedside.corner))
        .sensoryFeedback(.selection, trigger: count)
    }
}

/// Filled button that opens another screen: subtitle, chevron and shadow make clear it can be pressed.
struct OpenButton: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    let systemImage: String
    var tint: Color = .orange
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: systemImage).font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline).multilineTextAlignment(.leading)
                    Label(subtitle, systemImage: "hand.tap.fill").font(.caption.weight(.semibold))
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right.circle.fill").font(.title2)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: Bedside.tapHeight)
            .foregroundStyle(.black)
        }
        .buttonStyle(RaisedButtonStyle(tint: tint))
    }
}

private struct RaisedButtonStyle: ButtonStyle {
    let tint: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                RoundedRectangle(cornerRadius: Bedside.corner).fill(tint)
                    .shadow(color: .black.opacity(configuration.isPressed ? 0 : 0.25), radius: 3, y: configuration.isPressed ? 0 : 3)
            }
            .offset(y: configuration.isPressed ? 2 : 0)
    }
}

// MARK: - RASS

enum RASSVisual {
    static let range = Array(-5...4)

    static func color(_ r: Int) -> Color {
        switch r {
        case ...(-4): return .indigo
        case -3: return .blue
        case -2, -1: return .cyan
        case 0: return .green
        case 1: return .yellow
        case 2: return .orange
        default: return .red
        }
    }
    static func icon(_ r: Int) -> String {
        switch r {
        case -5: return "zzz"
        case -4: return "hand.raised.fill"
        case -3 ... -1: return "speaker.wave.2.fill"
        case 0: return "face.smiling"
        case 1: return "figure.walk.motion"
        case 2: return "figure.wave"
        default: return "exclamationmark.triangle.fill"
        }
    }
    static func text(_ r: Int) -> String { r > 0 ? "+\(r)" : (r < 0 ? "−\(-r)" : "0") }
    static func option(_ r: Int) -> ScoreOption? { RASS.item.options.first { $0.score == r } }
}

/// The whole RASS (−5 … +4) on one line: drag along it or tap a number. nil = not recorded.
struct RASSSlider: View {
    @Binding var value: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            track
            HStack {
                Text("Unarousable")
                Spacer()
                Text("Alert and calm")
                Spacer()
                Text("Combative")
            }
            .font(.caption2).foregroundStyle(.secondary)
            readout
        }
        .sensoryFeedback(.selection, trigger: value)
    }

    private var track: some View {
        GeometryReader { geo in
            let cell = geo.size.width / CGFloat(RASSVisual.range.count)
            HStack(spacing: 0) {
                ForEach(RASSVisual.range, id: \.self) { r in
                    let selected = value == r
                    Text(verbatim: RASSVisual.text(r))
                        .font(selected ? .title3.bold() : .callout.weight(.semibold))
                        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                        .foregroundStyle(selected ? Color.white : Color.primary)
                        .frame(width: cell, height: 44)
                        .overlay {
                            if selected {
                                RoundedRectangle(cornerRadius: 10).fill(RASSVisual.color(r))
                                    .overlay(RoundedRectangle(cornerRadius: 10).fill(.black.opacity(0.25)))
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(.white, lineWidth: 2))
                                    .overlay(Text(verbatim: RASSVisual.text(r)).font(.title3.bold())
                                        .monospacedDigit().foregroundStyle(.white))
                                    .frame(width: cell + 8, height: 54)
                                    .shadow(radius: 2, y: 1)
                            }
                        }
                        .zIndex(selected ? 1 : 0)
                        .contentShape(Rectangle())
                        .onTapGesture { withAnimation(.snappy(duration: 0.15)) { value = r } }
                }
            }
            .background {
                HStack(spacing: 0) {
                    ForEach(RASSVisual.range, id: \.self) { RASSVisual.color($0).opacity(0.28) }
                }
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .frame(height: 54)
            .gesture(DragGesture(minimumDistance: 8).onChanged { g in
                let i = min(max(Int(g.location.x / cell), 0), RASSVisual.range.count - 1)
                if value != RASSVisual.range[i] { value = RASSVisual.range[i] }
            })
        }
        .frame(height: 54)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "RASS"))
        .accessibilityValue(value.flatMap(RASSVisual.option).map { Text(verbatim: $0.label) } ?? Text("Not recorded"))
        .accessibilityAdjustableAction { direction in
            let now = value ?? 0
            switch direction {
            case .increment: value = value == nil ? 0 : min(4, now + 1)
            case .decrement: value = value == nil ? 0 : max(-5, now - 1)
            @unknown default: break
            }
        }
    }

    @ViewBuilder private var readout: some View {
        if let r = value, let o = RASSVisual.option(r) {
            HStack(spacing: 12) {
                Image(systemName: RASSVisual.icon(r)).font(.title2).foregroundStyle(RASSVisual.color(r)).frame(width: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(o.label).font(.callout.weight(.semibold))
                    if !o.detail.isEmpty { Text(o.detail).font(.caption).foregroundStyle(.secondary) }
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Button { value = nil } label: { Image(systemName: "xmark.circle.fill").font(.title3) }
                    .buttonStyle(.plain).foregroundStyle(.secondary)
                    .accessibilityLabel(Text("Clear"))
            }
        } else {
            Label("Drag along the scale or tap a number", systemImage: "hand.draw.fill")
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}

/// The 3-step RASS procedure as pictograms; the step matching the current score is highlighted.
struct RASSSteps: View {
    let value: Int?
    var body: some View {
        HStack(alignment: .top, spacing: 4) {
            step("eye.fill", "1. Observe", "0 to +4", .green, value.map { $0 >= 0 } ?? false)
            arrow
            step("speaker.wave.2.fill", "2. Call by name", "−1 to −3", .cyan, value.map { (-3 ... -1).contains($0) } ?? false)
            arrow
            step("hand.raised.fill", "3. Touch", "−4 to −5", .indigo, value.map { $0 <= -4 } ?? false)
        }
    }
    private var arrow: some View {
        Image(systemName: "arrow.right").font(.caption).foregroundStyle(.secondary).padding(.top, 20)
    }
    private func step(_ icon: String, _ title: LocalizedStringKey, _ range: LocalizedStringKey,
                      _ color: Color, _ active: Bool) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon).font(.title2)
                .foregroundStyle(OnFill(active ? color : nil, otherwise: color))
                .frame(width: 52, height: 52)
                .background(color.opacity(active ? 1 : 0.18), in: RoundedRectangle(cornerRadius: Bedside.corner))
            Text(title).font(.caption.weight(.semibold)).multilineTextAlignment(.center)
            Text(range).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Drugs

/// Tap the running drugs; the text below stays editable for dose and time.
struct DrugPicker: View {
    @Binding var text: String
    let placeholder: LocalizedStringKey
    var drugs = ICUDrug.names

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: 6)], spacing: 6) {
                ForEach(drugs, id: \.self) { drug in
                    let on = ICUDrug.contains(drug, in: text)
                    Button { text = ICUDrug.toggle(drug, in: text) } label: {
                        Text(drug).font(.footnote.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
                            .padding(.horizontal, 6)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundStyle(on ? Color.black : Color.primary)
                            .background(on ? Color.orange : Color(.secondarySystemBackground), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            TextField(placeholder, text: $text, axis: .vertical).textFieldStyle(.roundedBorder)
        }
    }
}
