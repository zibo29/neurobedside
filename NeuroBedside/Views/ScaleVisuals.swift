import SwiftUI
import NeuroCore

/// Visual aids for the ordinal scales (GCS, FOUR, NIHSS): one pictogram per item and per option,
/// colour by severity, and a sticky score strip. Presentation only: no scoring logic lives here.
enum ScaleVisual {

    /// Pictogram for a whole item (section header, score strip).
    static func icon(for itemID: String) -> String {
        switch itemID {
        case "gcs.eye", "four.eye": return "eye.fill"
        case "gcs.verbal": return "bubble.left.fill"
        case "gcs.motor", "four.motor": return "hand.raised.fill"
        case "four.brainstem": return "brain.head.profile"
        case "four.respiration": return "lungs.fill"
        case "nihss.1a": return "powersleep"
        case "nihss.1b": return "questionmark.bubble.fill"
        case "nihss.1c": return "hand.point.up.left.fill"
        case "nihss.2": return "eyes"
        case "nihss.3": return "eye.trianglebadge.exclamationmark"
        case "nihss.4": return "face.smiling"
        case "nihss.5a", "nihss.5b": return "hand.raised.fill"
        case "nihss.6a", "nihss.6b": return "figure.walk"
        case "nihss.7": return "scope"
        case "nihss.8": return "hand.tap.fill"
        case "nihss.9": return "text.bubble.fill"
        case "nihss.10": return "mouth.fill"
        case "nihss.11": return "rectangle.lefthalf.inset.filled"
        default: return "circle.fill"
        }
    }

    /// Pictogram for one option, where a picture helps recognise the response. nil = badge only.
    static func icon(for itemID: String, score: Int?) -> String? {
        guard let s = score else { return "nosign" }
        switch itemID {
        case "gcs.eye":
            return [4: "eye.fill", 3: "ear.fill", 2: "hand.point.down.fill", 1: "eye.slash.fill"][s]
        case "gcs.verbal":
            return [5: "checkmark.bubble.fill", 4: "questionmark.bubble.fill", 3: "text.bubble.fill",
                    2: "waveform", 1: "speaker.slash.fill"][s]
        case "gcs.motor":
            return [6: "hand.thumbsup.fill", 5: "hand.point.up.left.fill", 4: "arrow.uturn.left",
                    3: "arrow.down.left", 2: "arrow.down", 1: "minus.circle"][s]
        case "four.eye":
            return [4: "eye.fill", 3: "eye", 2: "speaker.wave.3.fill", 1: "hand.point.down.fill", 0: "eye.slash.fill"][s]
        case "four.motor":
            return [4: "hand.thumbsup.fill", 3: "hand.point.up.left.fill", 2: "arrow.uturn.left",
                    1: "arrow.down", 0: "minus.circle"][s]
        case "four.brainstem":
            return [4: "circle.circle", 3: "circle.lefthalf.filled", 2: "circle.dashed", 1: "circle.slash", 0: "xmark.circle"][s]
        case "four.respiration":
            return [4: "lungs.fill", 3: "waveform.path", 2: "waveform.path.ecg", 1: "wind", 0: "pause.circle"][s]
        case "nihss.5a", "nihss.5b", "nihss.6a", "nihss.6b":
            return [0: "arrow.right", 1: "arrow.down.right", 2: "arrow.turn.right.down", 3: "arrow.down", 4: "minus.circle"][s]
        default:
            return nil
        }
    }

    /// 0 = best response, 1 = worst, for the option's score within the item. nil for NT/UN.
    static func badness(_ score: Int?, in item: OrdinalItem, higherIsBetter: Bool) -> Double? {
        guard let s = score else { return nil }
        let scores = item.options.compactMap(\.score)
        guard let lo = scores.min(), let hi = scores.max(), hi > lo else { return 0 }
        let f = Double(s - lo) / Double(hi - lo)
        return higherIsBetter ? 1 - f : f
    }

    /// Green → yellow → orange → red.
    static func color(badness: Double?) -> Color {
        guard let b = badness else { return .gray }
        switch b {
        case ..<0.01: return .green
        case ..<0.4: return .yellow
        case ..<0.75: return .orange
        default: return .red
        }
    }

    static func color(_ option: ScoreOption?, in item: OrdinalItem, higherIsBetter: Bool) -> Color {
        color(badness: badness(option?.score, in: item, higherIsBetter: higherIsBetter))
    }

    /// Short item code shown in the strip: "E", "V", "M" (GCS), "E", "M", "B", "R" (FOUR), "1a"… (NIHSS).
    static func code(for itemID: String) -> String {
        switch itemID {
        case "gcs.eye", "four.eye": return "E"
        case "gcs.verbal": return "V"
        case "gcs.motor", "four.motor": return "M"
        case "four.brainstem": return "B"
        case "four.respiration": return "R"
        default:
            return itemID.hasPrefix("nihss.") ? String(itemID.dropFirst("nihss.".count)) : itemID
        }
    }
}

/// Sticky strip at the top of a scale: one coloured chip per item (tap to jump there) and the total
/// (tap the total to open the result page, when `onTotal` is set).
struct ScoreStrip: View {
    let items: [OrdinalItem]
    let selections: [String: ScoreOption]
    let higherIsBetter: Bool
    let total: String
    var totalColor: Color = .primary
    var caption: String? = nil
    var compact = false
    var current: String? = nil
    var onTotal: (() -> Void)? = nil
    let jump: (String) -> Void

    var body: some View {
        VStack(spacing: 6) {
            if compact {
                // Long scales: the grid takes the full width and the total has its own row.
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 8), spacing: 4) {
                    ForEach(items) { chip($0) }
                }
                HStack {
                    if let caption {
                        Text(caption).font(.callout.weight(.semibold)).foregroundStyle(totalColor)
                    }
                    Spacer(minLength: 4)
                    totalButton
                }
            } else {
                HStack(alignment: .center, spacing: 6) {
                    ForEach(items) { chip($0) }
                    Spacer(minLength: 4)
                    totalButton
                }
            }
            if !compact, let caption {
                Text(caption).font(.caption.weight(.semibold)).foregroundStyle(totalColor)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .padding(.horizontal).padding(.vertical, 8)
        .background(BarSurface())
        .animation(.snappy, value: total)
    }

    private var totalButton: some View {
        Button { onTotal?() } label: {
            Text(verbatim: total)
                .font(.title2.bold().monospacedDigit())
                .foregroundStyle(totalColor)
                .contentTransition(.numericText())
                .lineLimit(1).minimumScaleFactor(0.6)
        }
        .buttonStyle(.plain)
        .disabled(onTotal == nil)
        .accessibilityLabel(Text("Result"))
        .accessibilityValue(Text(verbatim: total))
    }

    private func chip(_ item: OrdinalItem) -> some View {
        let option = selections[item.id]
        let answered = option != nil
        let tint = answered ? ScaleVisual.color(badness: ScaleVisual.badness(option?.score, in: item, higherIsBetter: higherIsBetter))
                            : Color(.tertiarySystemFill)
        return Button { jump(item.id) } label: {
            VStack(spacing: 0) {
                if compact {
                    Text(verbatim: ScaleVisual.code(for: item.id)).font(.caption2.weight(.semibold))
                    Text(verbatim: option.map { $0.score.map(String.init) ?? "UN" } ?? "·")
                        .font(.caption.bold().monospacedDigit())
                } else {
                    HStack(spacing: 3) {
                        Image(systemName: ScaleVisual.icon(for: item.id)).font(.caption)
                        Text(verbatim: ScaleVisual.code(for: item.id)).font(.caption.weight(.semibold))
                    }
                    Text(verbatim: option.map { $0.score.map(String.init) ?? "NT" } ?? "·")
                        .font(.title3.bold().monospacedDigit())
                }
            }
            .frame(minWidth: compact ? 0 : 50, maxWidth: compact ? .infinity : nil, minHeight: compact ? 40 : 50)
            .foregroundStyle(OnFill(answered ? tint : nil, otherwise: .secondary))
            .background(tint, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10)
                .stroke(current == item.id ? Color.accentColor : .clear, lineWidth: 3))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: item.title))
        .accessibilityValue(Text(verbatim: option?.label ?? "–"))
    }
}
