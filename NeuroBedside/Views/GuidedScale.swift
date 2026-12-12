import SwiftUI
import NeuroCore

/// One item per page, big icon tiles, tap = score and go to the next item.
/// A live chip bar on top shows every item's score; tap a chip to jump back. The last page is the summary.
struct GuidedScale<Summary: View>: View {
    let items: [OrdinalItem]
    @Binding var selections: [String: ScoreOption]
    /// true for GCS/FOUR (higher = better), false for NIHSS (higher = worse).
    var higherIsBetter = true
    /// Score strip (Dave's ScaleVisuals): total text, colour, caption, compact grid for long scales.
    var total: String = "–"
    var totalColor: Color = .primary
    var caption: String? = nil
    var compact = false
    @ViewBuilder let summary: () -> Summary

    @State private var page = 0

    var body: some View {
        VStack(spacing: 0) {
            ScoreStrip(items: items, selections: selections, higherIsBetter: higherIsBetter,
                       total: total, totalColor: totalColor, caption: caption, compact: compact,
                       current: page < items.count ? items[page].id : nil,
                       onTotal: { withAnimation { page = items.count } }) { id in
                if let i = items.firstIndex(where: { $0.id == id }) { withAnimation { page = i } }
            }
            TabView(selection: $page) {
                ForEach(items.indices, id: \.self) { i in
                    ItemPage(item: items[i], index: i, count: items.count,
                             selection: binding(items[i]), higherIsBetter: higherIsBetter) {
                        withAnimation { page = nextPage(after: i) }
                    }
                    .tag(i)
                }
                ScrollView { summary().padding() }
                    .tag(items.count)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        }
    }

    /// Next unanswered item after i (wrapping), or the summary when all are answered.
    private func nextPage(after i: Int) -> Int {
        let order = Array(items.indices[(i + 1)...]) + Array(items.indices[..<i])
        return order.first { selections[items[$0].id] == nil } ?? items.count
    }

    private func binding(_ item: OrdinalItem) -> Binding<ScoreOption?> {
        Binding(get: { selections[item.id] }, set: { selections[item.id] = $0 })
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
                    Image(systemName: ScaleVisual.icon(for: item.id))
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
        let color = ScaleVisual.color(option, in: item, higherIsBetter: higherIsBetter)
        Button(action: action) {
            HStack(spacing: 12) {
                Text(verbatim: option.score.map(String.init) ?? option.label)
                    .font(.title2.bold().monospacedDigit())
                    .minimumScaleFactor(0.6)
                    .frame(width: 48, height: 48)
                    .foregroundStyle(OnFill(color))
                    .background(color, in: RoundedRectangle(cornerRadius: 12))
                if let icon = ScaleVisual.icon(for: item.id, score: option.score) {
                    Image(systemName: icon).font(.title2).frame(width: 34)
                        .foregroundStyle(OnFill(selected ? color : nil, otherwise: color))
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
            .foregroundStyle(OnFill(selected ? color : nil))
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
    var idle: LocalizedStringKey = "Tap to count drift"
    var running: LocalizedStringKey = "Counting… watch for drift"
    var done: LocalizedStringKey = "Time up – score now"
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
                        Text(start == nil ? idle : (remaining == 0 ? done : running))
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
        .foregroundStyle(OnFill(color))
        .frame(maxWidth: .infinity)
        .padding()
        .background(color.gradient, in: RoundedRectangle(cornerRadius: Bedside.corner))
    }
}

// MARK: - NIHSS drift time

extension OrdinalItem {
    /// NIHSS motor drift time (10 s arms, 5 s legs).
    var driftSeconds: Int? {
        switch id {
        case "nihss.5a", "nihss.5b": return 10
        case "nihss.6a", "nihss.6b": return 5
        default: return nil
        }
    }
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
