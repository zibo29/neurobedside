import SwiftUI
import SwiftData
import NeuroCore

/// Reusable picker for an ordinal item: big score badges, one short label per row, the detail of the
/// selected option only, and the full procedure behind the (i) button.
struct OrdinalItemSection: View {
    let item: OrdinalItem
    @Binding var selection: ScoreOption?
    @State private var showHelp = false

    var body: some View {
        Section {
            ForEach(item.options) { option in
                let selected = selection == option
                Button {
                    selection = selected ? nil : option
                } label: {
                    HStack(alignment: .center, spacing: 12) {
                        Text(option.score.map(String.init) ?? "NT")
                            .font(.title3.bold().monospacedDigit())
                            .frame(width: 44, height: 44)
                            .foregroundStyle(selected ? Color.white : Color.primary)
                            .background(selected ? Color.accentColor : Color(.tertiarySystemFill),
                                        in: RoundedRectangle(cornerRadius: 10))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(option.label).font(.body.weight(selected ? .semibold : .regular))
                            if selected && !option.detail.isEmpty {
                                Text(option.detail).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(minHeight: Bedside.tapHeight - 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        } header: {
            HStack {
                Text(item.title).font(.headline).textCase(nil)
                Spacer()
                Button { showHelp = true } label: { Image(systemName: "info.circle").font(.title3) }
                    .accessibilityLabel(Text("How to test"))
            }
        }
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
        GuidedScale(items: [GCS.eye, GCS.verbal, GCS.motor], selections: $selections) {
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
                                if pupils == r { Image(systemName: "checkmark.circle.fill").foregroundStyle(.tint) }
                            }
                            .padding(10)
                            .background(pupils == r ? Color.accentColor.opacity(0.15) : Color(.secondarySystemBackground),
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
        GuidedScale(items: [FOUR.eye, FOUR.motor, FOUR.brainstem, FOUR.respiration], selections: $selections) {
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
