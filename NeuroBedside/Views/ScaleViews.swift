import SwiftUI
import SwiftData
import NeuroCore

/// Reusable picker for an ordinal item: big score badges, one short label per row, the detail of the
/// selected option only, and the full procedure behind the (i) button.
/// With `higherIsBetter` set the section is visual: item and option pictograms, badges coloured by
/// severity, and once scored it collapses to the chosen answer (tap it to change).
/// (GCS, FOUR and NIHSS now use the one-item-per-page GuidedScale; this section stays for RASS and lists.)
struct OrdinalItemSection: View {
    let item: OrdinalItem
    @Binding var selection: ScoreOption?
    var higherIsBetter: Bool? = nil
    var onPick: (() -> Void)? = nil
    @State private var showHelp = false

    private var visual: Bool { higherIsBetter != nil }

    private var shownOptions: [ScoreOption] {
        if visual, let selection { return [selection] }
        return item.options
    }

    private func badgeColor(_ option: ScoreOption) -> Color {
        guard let hib = higherIsBetter else { return .accentColor }
        return ScaleVisual.color(badness: ScaleVisual.badness(option.score, in: item, higherIsBetter: hib))
    }

    var body: some View {
        Section {
            ForEach(shownOptions) { option in
                let selected = selection == option
                Button {
                    withAnimation(.snappy) { selection = selected ? nil : option }
                    if !selected { onPick?() }
                } label: {
                    HStack(alignment: .center, spacing: 12) {
                        Text(option.score.map(String.init) ?? "NT")
                            .font(.title3.bold().monospacedDigit())
                            .frame(width: 44, height: 44)
                            .foregroundStyle(OnFill(selected ? badgeColor(option) : nil,
                                                    otherwise: visual ? badgeColor(option) : .primary))
                            .background(selected ? badgeColor(option) :
                                            (visual ? badgeColor(option).opacity(0.15) : Color(.tertiarySystemFill)),
                                        in: RoundedRectangle(cornerRadius: 10))
                        if visual, let icon = ScaleVisual.icon(for: item.id, score: option.score) {
                            Image(systemName: icon)
                                .font(.title3)
                                .frame(width: 28)
                                .foregroundStyle(selected ? badgeColor(option) : Color.secondary)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(option.label).font(.body.weight(selected ? .semibold : .regular))
                            if selected && !option.detail.isEmpty {
                                Text(option.detail).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Spacer(minLength: 0)
                        if visual && selected {
                            Image(systemName: "pencil.circle").font(.title3).foregroundStyle(.tertiary)
                        }
                    }
                    .frame(minHeight: Bedside.tapHeight - 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        } header: {
            HStack(spacing: 8) {
                if visual {
                    Image(systemName: ScaleVisual.icon(for: item.id))
                        .font(.headline)
                        .foregroundStyle(selection.map(badgeColor) ?? Color.accentColor)
                        .frame(width: 26)
                }
                Text(item.title).font(.headline).textCase(nil)
                Spacer()
                if visual && selection != nil {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                }
                Button { showHelp = true } label: { Image(systemName: "info.circle").font(.title3) }
                    .accessibilityLabel(Text("How to test"))
            }
        }
        .id(item.id)
        .sheet(isPresented: $showHelp) { HelpGuideSheet(title: item.title, guide: item.guide) }
    }
}

struct ExaminerField: View {
    @AppStorage("lastExaminer") private var examiner = ""
    var body: some View {
        Section {
            TextField("Examiner initials (optional)", text: $examiner)
        }
    }
}

extension GCS.PupilReactivity {
    var systemImage: String {
        switch self {
        case .bothReact: return "light.max"
        case .oneUnreactive: return "circle.lefthalf.filled"
        case .bothUnreactive: return "circle.fill"
        }
    }
    var tint: Color {
        switch self {
        case .bothReact: return .green
        case .oneUnreactive: return .orange
        case .bothUnreactive: return .red
        }
    }
}

struct GCSView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""
    @State private var selections: [String: ScoreOption] = [:]
    @State private var pupils: GCS.PupilReactivity?

    private var payload: GCSPayload {
        GCSPayload(eye: selections[GCS.eye.id]?.score, verbal: selections[GCS.verbal.id]?.score,
                   motor: selections[GCS.motor.id]?.score, pupils: pupils)
    }
    private var complete: Bool { [GCS.eye, GCS.verbal, GCS.motor].allSatisfy { selections[$0.id] != nil } }

    var body: some View {
        GuidedScale(items: [GCS.eye, GCS.verbal, GCS.motor], selections: $selections,
                    total: payload.total.map(String.init) ?? (complete ? "NT" : "–"),
                    caption: GCS.gcsP(total: payload.total, pupils: pupils).map { "GCS-P \($0)" }) {
            VStack(alignment: .leading, spacing: 16) {
                TotalBadge(value: payload.total.map(String.init) ?? "–", caption: "GCS / 15",
                           color: gcsColor(payload.total))
                Text(verbatim: payload.summary).font(.title3.monospacedDigit())
                if complete && payload.total == nil {
                    Label("One or more components NT: report components, not a total.", systemImage: "exclamationmark.triangle")
                        .font(.callout).foregroundStyle(.orange)
                }
                VStack(alignment: .leading, spacing: 8) {
                    Label("Pupil reactivity (for GCS-P)", systemImage: "circle.circle").font(.headline)
                    ForEach(GCS.PupilReactivity.allCases, id: \.self) { r in
                        Button { pupils = pupils == r ? nil : r } label: {
                            HStack(spacing: 12) {
                                PupilPair(reactivity: r)
                                Text(r.label).font(.callout.weight(.semibold)).multilineTextAlignment(.leading)
                                Spacer()
                                Text(verbatim: "−\(r.rawValue)").font(.headline.monospacedDigit())
                                if pupils == r { Image(systemName: "checkmark.circle.fill").foregroundStyle(r.tint) }
                            }
                            .padding(10)
                            .background(pupils == r ? r.tint.opacity(0.2) : Color(.secondarySystemBackground),
                                        in: RoundedRectangle(cornerRadius: Bedside.corner))
                        }
                        .buttonStyle(.plain)
                    }
                    Text("GCS-P = GCS − pupil score (Brennan 2018).").font(.caption).foregroundStyle(.secondary)
                }
                ExaminerInline()
                PrimaryButton(title: "Save", systemImage: "square.and.arrow.down.fill") {
                    LocalStore.save(payload, module: .gcs, summary: "GCS " + payload.summary,
                                    examiner: examiner, patient: patient, context: context)
                    dismiss()
                }
                .disabled(!complete)
                ReferenceLine(ids: ["teasdale2014", "brennan2018"])
            }
        }
        .navigationTitle("GCS")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func gcsColor(_ t: Int?) -> Color {
        guard let t else { return .gray }
        return t <= 8 ? .red : (t <= 12 ? .orange : .green)
    }
}

struct FOURView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""
    @State private var selections: [String: ScoreOption] = [:]

    private var payload: FOURPayload {
        FOURPayload(e: selections[FOUR.eye.id]?.score, m: selections[FOUR.motor.id]?.score,
                    b: selections[FOUR.brainstem.id]?.score, r: selections[FOUR.respiration.id]?.score)
    }

    var body: some View {
        GuidedScale(items: [FOUR.eye, FOUR.motor, FOUR.brainstem, FOUR.respiration], selections: $selections,
                    total: payload.total.map { "\($0)/16" } ?? "–") {
            VStack(alignment: .leading, spacing: 16) {
                TotalBadge(value: payload.total.map(String.init) ?? "–", caption: "FOUR / 16",
                           color: payload.total == nil ? .gray : .accentColor)
                Text(verbatim: payload.summary).font(.title3.monospacedDigit())
                ExaminerInline()
                PrimaryButton(title: "Save", systemImage: "square.and.arrow.down.fill") {
                    LocalStore.save(payload, module: .four, summary: "FOUR " + payload.summary,
                                    examiner: examiner, patient: patient, context: context)
                    dismiss()
                }
                .disabled(payload.total == nil)
                ReferenceLine(ids: ["wijdicks2005"])
            }
        }
        .navigationTitle("FOUR Score")
        .navigationBarTitleDisplayMode(.inline)
    }
}
