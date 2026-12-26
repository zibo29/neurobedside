import SwiftUI
import UIKit
import NeuroCore

/// A row with a label and an outlined box to type a number. Empty (nil) until something valid is typed:
/// nothing is pre-filled, so a missing value cannot be mistaken for 0. Tap anywhere on the row to type.
struct NumberBoxRow<Field: Hashable>: View {
    let label: LocalizedStringKey
    let unit: LocalizedStringKey
    @Binding var value: Double?
    let field: Field
    let focus: FocusState<Field?>.Binding
    var wholeNumber = false
    /// Calculated value, shown in grey while the box is empty.
    var suggestion: Double? = nil
    @State private var text = ""
    /// Last value this box wrote. A different one in `value` was set from outside.
    @State private var written: Double?
    private var focused: Bool { focus.wrappedValue == field }
    /// Text that is not a number, such as two decimal separators.
    private var invalid: Bool { !text.isEmpty && Self.parse(text) == nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            row
            if invalid {
                Label("Not a valid number", systemImage: "exclamationmark.triangle.fill").font(.callout).foregroundStyle(.orange)
            }
        }
    }

    private var row: some View {
        HStack(spacing: 10) {
            Text(label).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            ZStack {
                if text.isEmpty, let suggestion {
                    Text(verbatim: Self.format(suggestion)).font(.title3).monospacedDigit().foregroundStyle(.secondary)
                        .accessibilityLabel(Text("Calculated: \(Self.format(suggestion))"))
                } else if text.isEmpty && !focused {
                    Image(systemName: "square.and.pencil").foregroundStyle(Color.accentColor).accessibilityHidden(true)
                }
                TextField("", text: $text)
                    .keyboardType(wholeNumber ? .numberPad : .decimalPad)
                    .multilineTextAlignment(.center)
                    .font(.title3.weight(.semibold)).monospacedDigit()
                    .focused(focus, equals: field)
                    .accessibilityLabel(Text(label))
            }
            .frame(width: 84, height: 44)
            .background(Color.accentColor.opacity(0.10), in: RoundedRectangle(cornerRadius: 10))
            .overlay {
                RoundedRectangle(cornerRadius: 10)
                    .stroke(invalid ? Color.orange : Color.accentColor.opacity(focused ? 1 : 0.6), lineWidth: focused ? 3 : 1.5)
            }
            Text(unit).font(.callout).foregroundStyle(.secondary)
                .lineLimit(1).minimumScaleFactor(0.7).frame(width: 44, alignment: .leading)
        }
        .contentShape(Rectangle())
        .onTapGesture { focus.wrappedValue = field }
        .onReceive(NotificationCenter.default.publisher(for: UITextField.textDidBeginEditingNotification)) { note in
            // Select the old value, so that typing replaces it instead of adding digits to it. At once, for a digit typed
            // immediately, and again after the tap has placed the cursor, unless something was typed in the meantime.
            guard let box = note.object as? UITextField, [.numberPad, .decimalPad].contains(box.keyboardType),
                  let old = box.text, !old.isEmpty else { return }
            box.selectAll(nil)
            DispatchQueue.main.async { if box.isFirstResponder, box.text == old { box.selectAll(nil) } }
        }
        .onAppear { if text.isEmpty { written = value; text = Self.format(value) } }
        .onChange(of: text) { _, new in
            // Text written by the app may be rounded: never read it back, or 29.96 mL would become 30.
            if new != Self.format(value) { written = Self.parse(new); value = written }
        }
        .onChange(of: value) { _, _ in
            // Only for changes from outside, e.g. the ABC/2 button. Comparing with the text instead would undo
            // a digit typed while the previous one is still being processed.
            if value != written { written = value; text = Self.format(value) }
        }
    }

    /// Accepts both "," and "." as decimal separator.
    private static func parse(_ text: String) -> Double? {
        guard let v = Double(text.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")),
              v.isFinite, v >= 0 else { return nil }
        return v
    }
    private static func format(_ value: Double?) -> String {
        value.map { $0.formatted(.number.grouping(.never).precision(.fractionLength(0...2))) } ?? ""
    }
}

/// GCS total 3–15 on one line, coloured by its ICH score points: drag along it or tap a number. nil = not entered.
struct GCSSlider: View {
    @Binding var value: Int?
    private static let range = Array(3...15)

    private static func color(_ gcs: Int) -> Color {
        var i = ICHScoreInput()
        i.gcs = gcs
        switch i.gcsPoints {
        case 2: return .red
        case 1: return .orange
        default: return .green
        }
    }

    var body: some View {
        GeometryReader { geo in
            let cell = geo.size.width / CGFloat(Self.range.count)
            HStack(spacing: 0) {
                ForEach(Self.range, id: \.self) { g in
                    Text(verbatim: "\(g)")
                        .font(.callout.weight(.semibold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
                        .frame(width: cell, height: 54)
                        .overlay {
                            if value == g {
                                RoundedRectangle(cornerRadius: 10).fill(Self.color(g))
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.primary, lineWidth: 2))
                                    .overlay(Text(verbatim: "\(g)").font(.title3.bold()).monospacedDigit()
                                        .foregroundStyle(.black))
                                    .frame(width: cell + 8, height: 54)
                                    .shadow(radius: 2, y: 1)
                            }
                        }
                        .zIndex(value == g ? 1 : 0)
                        .contentShape(Rectangle())
                        .onTapGesture { value = g }
                }
            }
            .background {
                HStack(spacing: 0) { ForEach(Self.range, id: \.self) { Self.color($0).opacity(0.28) } }
                    .frame(height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .gesture(DragGesture(minimumDistance: 8).onChanged { d in
                let i = min(max(Int(d.location.x / cell), 0), Self.range.count - 1)
                if value != Self.range[i] { value = Self.range[i] }
            })
        }
        .frame(height: 54)
        .sensoryFeedback(.selection, trigger: value)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "GCS"))
        .accessibilityValue(value.map { Text(verbatim: "\($0)") } ?? Text("Not recorded"))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(15, (value ?? 14) + 1)
            case .decrement: value = max(3, (value ?? 16) - 1)
            @unknown default: break
            }
        }
    }
}
