import SwiftUI
import NeuroCore

/// Shared bedside UI components: large tap targets, icons, minimal text.
enum Bedside {
    static let tapHeight: CGFloat = 56
    static let corner: CGFloat = 14
}

/// A large selectable tile (icon + short label).
struct ChoiceTile: View {
    let title: String
    var systemImage: String? = nil
    let selected: Bool
    var tint: Color = .accentColor
    /// Narrow tiles (three per row) drop the tick so labels are not hyphenated; the fill shows the choice.
    var showsCheck = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage { Image(systemName: systemImage).font(.title3) }
                Text(title).font(.callout.weight(.semibold)).multilineTextAlignment(.leading)
                    .lineLimit(2).minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                if selected && showsCheck { Image(systemName: "checkmark.circle.fill") }
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: Bedside.tapHeight)
            .foregroundStyle(OnFill(selected ? tint : nil))
            .background(selected ? tint : Color(.secondarySystemBackground),
                        in: RoundedRectangle(cornerRadius: Bedside.corner))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// A labelled row of mutually exclusive choices shown as large chips.
struct ChoiceRow<T: Hashable>: View {
    let title: LocalizedStringKey
    let systemImage: String
    let options: [T]
    let label: (T) -> String
    @Binding var selection: T?
    var columns = 2

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: systemImage).font(.headline)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: columns), spacing: 8) {
                ForEach(options, id: \.self) { option in
                    ChoiceTile(title: label(option), selected: selection == option, showsCheck: columns < 3) {
                        selection = (selection == option) ? nil : option
                    }
                }
            }
        }
    }
}

/// One trial circle; tap cycles · → + → − → 0 → ·
struct TrialDot: View {
    @Binding var mark: TrialMark
    var caption: String? = nil

    private var color: Color {
        switch mark {
        case .none: return Color(.tertiarySystemFill)
        case .correct: return .green
        case .incorrect: return .orange
        case .noResponse: return .gray
        }
    }

    var body: some View {
        VStack(spacing: 2) {
            Button { mark = mark.next } label: {
                Text(mark.symbol)
                    .font(.title2.bold())
                    .frame(width: 52, height: 52)
                    .foregroundStyle(OnFill(mark == .none ? nil : color, otherwise: .secondary))
                    .background(color, in: Circle())
            }
            .buttonStyle(.plain)
            if let caption { Text(caption).font(.caption2).foregroundStyle(.secondary) }
        }
    }
}

struct VisualDot: View {
    @Binding var mark: VisualMark
    let caption: String

    private var fill: Color? {
        switch mark {
        case .none: return nil
        case .pursuit: return .green
        case .fixation: return .teal
        case .noResponse: return .gray
        }
    }

    var body: some View {
        VStack(spacing: 2) {
            Button { mark = mark.next } label: {
                Group {
                    switch mark {
                    case .none: Text("·")
                    case .pursuit: Image(systemName: "arrow.left.and.right")
                    case .fixation: Image(systemName: "scope")
                    case .noResponse: Text("0")
                    }
                }
                .font(.title2.bold())
                .frame(width: 52, height: 52)
                .foregroundStyle(OnFill(fill, otherwise: .secondary))
                .background(fill ?? Color(.tertiarySystemFill), in: Circle())
            }
            .buttonStyle(.plain)
            Text(caption).font(.caption2).foregroundStyle(.secondary)
        }
    }
}

/// Counter with large − / + buttons.
struct BigCounter: View {
    let title: LocalizedStringKey
    let systemImage: String
    @Binding var value: Int
    var target: Int? = nil

    var body: some View {
        HStack {
            Label(title, systemImage: systemImage).font(.headline)
            Spacer()
            Button { if value > 0 { value -= 1 } } label: {
                Image(systemName: "minus").frame(width: 44, height: 44)
            }
            .buttonStyle(.bordered)
            Text("\(value)").font(.title.bold().monospacedDigit()).frame(minWidth: 36)
                .foregroundStyle(target.map { value >= $0 } == true ? Color.green : Color.primary)
            Button { value += 1 } label: {
                Image(systemName: "plus").frame(width: 44, height: 44)
            }
            .buttonStyle(.borderedProminent)
        }
    }
}

/// Primary full-width action button.
struct PrimaryButton: View {
    let title: LocalizedStringKey
    var systemImage: String = "arrow.right"
    var tint: Color = .accentColor
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled
    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.headline)
                .foregroundStyle(OnFill(isEnabled ? tint : nil, otherwise: .secondary))
                .frame(maxWidth: .infinity, minHeight: Bedside.tapHeight)
        }
        .buttonStyle(.borderedProminent)
        .tint(tint)
        .clipShape(RoundedRectangle(cornerRadius: Bedside.corner))
    }
}

/// "i" button that opens the detailed help guide.
struct InfoButton: View {
    let title: String
    let guide: HelpGuide
    var howTitle: LocalizedStringKey = "How to elicit"
    var howIcon = "hand.point.up.left"
    var numbered = true
    var criteriaTitle: LocalizedStringKey = "Scoring criteria"
    var label: LocalizedStringKey = "How to test"
    @State private var show = false
    var body: some View {
        Button { show = true } label: {
            Image(systemName: "info.circle").font(.title2)
        }
        .accessibilityLabel(Text(label))
        .sheet(isPresented: $show) { HelpGuideSheet(title: title, guide: guide, howTitle: howTitle, howIcon: howIcon, numbered: numbered, criteriaTitle: criteriaTitle) }
    }
}

extension FastItem {
    var systemImage: String {
        switch id {
        case CRSRFast.commandFollowing.id: return "hand.point.up.left.fill"
        case CRSRFast.visual.id: return "eye.fill"
        case CRSRFast.automaticMotor.id: return "figure.wave"
        case CRSRFast.localization.id: return "hand.raised.fingers.spread.fill"
        case CRSRFast.intelligibleExpression.id: return "text.bubble.fill"
        case CRSRFast.functionalObjectUse.id: return "cup.and.saucer.fill"
        case CRSRFast.functionalCommunication.id: return "checkmark.bubble.fill"
        default: return "hand.thumbsup.fill"
        }
    }
}

extension DoCLevelSign {
    var color: Color {
        switch self {
        case .mcsMinus: return .teal
        case .mcsPlus: return .blue
        case .emergence: return .purple
        }
    }
}
