import SwiftUI
import NeuroCore

/// One item per page, big icon tiles, tap = score and go to the next item.
/// A live chip bar on top shows every item's score; tap a chip to jump back. The last page is the summary.
struct GuidedScale<Summary: View>: View {
    let items: [OrdinalItem]
    @Binding var selections: [String: ScoreOption]
    /// true for GCS/FOUR (higher = better), false for NIHSS (higher = worse).
    var higherIsBetter = true
    @ViewBuilder let summary: () -> Summary

    @State private var page = 0

    var body: some View {
        VStack(spacing: 0) {
            ScoreChipBar(items: items, selections: selections, higherIsBetter: higherIsBetter, page: $page)
            TabView(selection: $page) {
                ForEach(items.indices, id: \.self) { i in
                    ItemPage(item: items[i], index: i, count: items.count,
                             selection: binding(items[i]), higherIsBetter: higherIsBetter) {
                        withAnimation { page = min(i + 1, items.count) }
                    }
                    .tag(i)
                }
                ScrollView { summary().padding() }
                    .tag(items.count)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        }
    }

    private func binding(_ item: OrdinalItem) -> Binding<ScoreOption?> {
        Binding(get: { selections[item.id] }, set: { selections[item.id] = $0 })
    }
}

// MARK: - Chip bar

private struct ScoreChipBar: View {
    let items: [OrdinalItem]
    let selections: [String: ScoreOption]
    let higherIsBetter: Bool
    @Binding var page: Int

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(items.indices, id: \.self) { i in
                        let item = items[i]
                        let option = selections[item.id]
                        Button { withAnimation { page = i } } label: {
                            VStack(spacing: 0) {
                                Text(verbatim: item.code).font(.caption2.bold())
                                Text(verbatim: option.map { $0.score.map(String.init) ?? $0.label } ?? "–")
                                    .font(.headline.monospacedDigit())
                            }
                            .frame(minWidth: 40, minHeight: 44)
                            .padding(.horizontal, 4)
                            .foregroundStyle(option == nil ? Color.primary : Color.white)
                            .background(option.map { item.color(for: $0, higherIsBetter: higherIsBetter) } ?? Color(.tertiarySystemFill),
                                        in: RoundedRectangle(cornerRadius: 10))
                            .overlay(RoundedRectangle(cornerRadius: 10)
                                .stroke(page == i ? Color.accentColor : .clear, lineWidth: 3))
                        }
                        .buttonStyle(.plain)
                        .id(i)
                    }
                    Button { withAnimation { page = items.count } } label: {
                        Image(systemName: "sum").font(.headline)
                            .frame(width: 44, height: 44)
                            .foregroundStyle(page == items.count ? Color.white : Color.accentColor)
                            .background(page == items.count ? Color.accentColor : Color(.tertiarySystemFill),
                                        in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Result"))
                    .id(items.count)
                }
                .padding(.horizontal).padding(.vertical, 6)
            }
            .onChange(of: page) { _, p in withAnimation { proxy.scrollTo(p, anchor: .center) } }
        }
        .background(.bar)
    }
}

// MARK: - Item page

private struct ItemPage: View {
    let item: OrdinalItem
    let index: Int
    let count: Int
    @Binding var selection: ScoreOption?
    let higherIsBetter: Bool
    let next: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 12) {
                    Image(systemName: item.systemImage)
                        .font(.title)
                        .foregroundStyle(.white)
                        .frame(width: 56, height: 56)
                        .background(Color.accentColor, in: RoundedRectangle(cornerRadius: Bedside.corner))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: "\(index + 1) / \(count)").font(.caption).foregroundStyle(.secondary)
                        Text(item.title).font(.title3.bold())
                    }
                    Spacer()
                    InfoButton(title: item.title, guide: item.guide)
                }
                if let seconds = item.driftSeconds {
                    CountdownRing(seconds: seconds)
                }
                ForEach(item.options) { option in
                    OptionTile(item: item, option: option, selected: selection == option,
                               higherIsBetter: higherIsBetter) {
                        let wasSelected = selection == option
                        selection = wasSelected ? nil : option
                        if !wasSelected {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { next() }
                        }
                    }
                }
            }
            .padding()
        }
        .sensoryFeedback(.selection, trigger: selection)
    }
}

private struct OptionTile: View {
    let item: OrdinalItem
    let option: ScoreOption
    let selected: Bool
    let higherIsBetter: Bool
    let action: () -> Void

    var body: some View {
        let color = item.color(for: option, higherIsBetter: higherIsBetter)
        Button(action: action) {
            HStack(spacing: 12) {
                Text(verbatim: option.score.map(String.init) ?? option.label)
                    .font(.title2.bold().monospacedDigit())
                    .minimumScaleFactor(0.6)
                    .frame(width: 48, height: 48)
                    .foregroundStyle(.white)
                    .background(color, in: RoundedRectangle(cornerRadius: 12))
                if let icon = item.optionIcon(option) {
                    Image(systemName: icon).font(.title2).frame(width: 34)
                        .foregroundStyle(selected ? Color.white : color)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(option.score == nil ? String(localized: "Not testable") : option.label)
                        .font(.body.weight(.semibold)).multilineTextAlignment(.leading)
                    if selected && !option.detail.isEmpty {
                        Text(option.detail).font(.caption).multilineTextAlignment(.leading)
                    }
                }
                Spacer(minLength: 0)
                if selected { Image(systemName: "checkmark.circle.fill").font(.title2) }
            }
            .padding(10)
            .frame(maxWidth: .infinity, minHeight: Bedside.tapHeight + 8)
            .foregroundStyle(selected ? Color.white : Color.primary)
            .background(selected ? color.opacity(0.9) : Color(.secondarySystemBackground),
                        in: RoundedRectangle(cornerRadius: Bedside.corner))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Drift countdown for NIHSS motor items (10 s arms, 5 s legs). Tap to start or restart.
struct CountdownRing: View {
    let seconds: Int
    @State private var start: Date?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.2)) { ctx in
            let elapsed = start.map { min(Double(seconds), ctx.date.timeIntervalSince($0)) } ?? 0
            let remaining = Int((Double(seconds) - elapsed).rounded(.up))
            Button { start = Date() } label: {
                HStack(spacing: 14) {
                    ZStack {
                        Circle().stroke(Color(.tertiarySystemFill), lineWidth: 8)
                        Circle().trim(from: 0, to: elapsed / Double(seconds))
                            .stroke(remaining == 0 && start != nil ? Color.green : Color.accentColor,
                                    style: StrokeStyle(lineWidth: 8, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Text(verbatim: start == nil ? "\(seconds)" : "\(remaining)")
                            .font(.title2.bold().monospacedDigit())
                    }
                    .frame(width: 64, height: 64)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(start == nil ? LocalizedStringKey("Tap to count drift")
                             : (remaining == 0 ? LocalizedStringKey("Time up – score now") : LocalizedStringKey("Counting… watch for drift")))
                            .font(.callout.weight(.semibold))
                        Text("Tap again to restart").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                }
                .padding(10)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: Bedside.corner))
            }
            .buttonStyle(.plain)
        }
    }
}

/// Big total for the summary page.
struct TotalBadge: View {
    let value: String
    let caption: LocalizedStringKey
    var color: Color = .accentColor
    var body: some View {
        VStack(spacing: 4) {
            Text(verbatim: value).font(.system(size: 56, weight: .bold, design: .rounded).monospacedDigit())
            Text(caption).font(.callout.weight(.semibold))
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .padding()
        .background(color.gradient, in: RoundedRectangle(cornerRadius: Bedside.corner))
    }
}

// MARK: - Visual mapping (icons, short codes, colours)

extension OrdinalItem {
    /// Short code shown in the chip bar.
    var code: String {
        switch id {
        case "gcs.eye", "four.eye": return "E"
        case "gcs.verbal": return "V"
        case "gcs.motor", "four.motor": return "M"
        case "four.brainstem": return "B"
        case "four.respiration": return "R"
        default: return id.replacingOccurrences(of: "nihss.", with: "")
        }
    }

    var maxScore: Int { options.compactMap(\.score).max() ?? 1 }

    /// Green → red scale; for NIHSS the colour is inverted (higher = worse).
    func color(for option: ScoreOption, higherIsBetter: Bool) -> Color {
        guard let s = option.score else { return .gray }
        let f = Double(s) / Double(max(maxScore, 1))
        let good = higherIsBetter ? f : 1 - f
        switch good {
        case 0.99...: return .green
        case 0.6..<0.99: return .teal
        case 0.35..<0.6: return .orange
        default: return .red
        }
    }

    /// NIHSS motor drift time.
    var driftSeconds: Int? {
        switch id {
        case "nihss.5a", "nihss.5b": return 10
        case "nihss.6a", "nihss.6b": return 5
        default: return nil
        }
    }

    var systemImage: String {
        switch id {
        case "gcs.eye", "four.eye", "nihss.1a": return "eye.fill"
        case "gcs.verbal": return "bubble.left.fill"
        case "gcs.motor", "four.motor": return "hand.raised.fill"
        case "four.brainstem": return "circle.circle.fill"
        case "four.respiration": return "lungs.fill"
        case "nihss.1b": return "questionmark.bubble.fill"
        case "nihss.1c": return "hand.point.up.left.fill"
        case "nihss.2": return "eyes"
        case "nihss.3": return "square.grid.2x2.fill"
        case "nihss.4": return "face.smiling"
        case "nihss.5a", "nihss.5b": return "figure.arms.open"
        case "nihss.6a", "nihss.6b": return "figure.walk"
        case "nihss.7": return "scope"
        case "nihss.8": return "hand.point.up.fill"
        case "nihss.9": return "text.bubble.fill"
        case "nihss.10": return "mouth.fill"
        case "nihss.11": return "rectangle.lefthalf.inset.filled"
        default: return "list.bullet"
        }
    }

    /// Pictogram for each response level (GCS and FOUR). NT/UN → "nosign".
    func optionIcon(_ option: ScoreOption) -> String? {
        guard let s = option.score else { return "nosign" }
        let flexion = "arrow.down.right.and.arrow.up.left"
        let extension_ = "arrow.up.left.and.arrow.down.right"
        switch id {
        case "gcs.eye":
            return ["eye.slash", "hand.point.down.fill", "speaker.wave.2.fill", "eye"][safe: s - 1]
        case "gcs.verbal":
            return ["speaker.slash.fill", "waveform", "text.bubble", "questionmark.bubble", "checkmark.bubble"][safe: s - 1]
        case "gcs.motor":
            return ["minus.circle", extension_, flexion, "arrow.uturn.backward", "hand.point.up.left.fill", "hand.thumbsup.fill"][safe: s - 1]
        case "four.eye":
            return ["eye.slash", "hand.point.down.fill", "speaker.wave.3.fill", "eye", "arrow.left.and.right.circle"][safe: s]
        case "four.motor":
            return ["minus.circle", extension_, flexion, "hand.point.up.left.fill", "hand.thumbsup.fill"][safe: s]
        case "four.brainstem":
            return ["xmark.circle", "circle.slash", "circle.dashed", "circle.lefthalf.filled", "circle.circle"][safe: s]
        case "four.respiration":
            return ["pause.circle", "lungs.fill", "waveform.path.ecg", "waveform.path", "lungs"][safe: s]
        default:
            return nil
        }
    }
}

extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}

/// Simple pupil drawing for the GCS-P pupil choice (no images, drawn shapes only).
struct PupilPair: View {
    let reactivity: GCS.PupilReactivity
    var body: some View {
        HStack(spacing: 10) {
            eye(large: reactivity == .bothUnreactive)
            eye(large: reactivity != .bothReact)
        }
    }
    private func eye(large: Bool) -> some View {
        ZStack {
            Circle().fill(Color(.systemGray5))
            Circle().fill(Color.brown.opacity(0.6)).padding(5)
            Circle().fill(Color.black).frame(width: large ? 20 : 8, height: large ? 20 : 8)
        }
        .frame(width: 32, height: 32)
    }
}
