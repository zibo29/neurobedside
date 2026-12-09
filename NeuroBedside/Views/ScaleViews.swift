import SwiftUI
import SwiftData
import NeuroCore

/// Reusable picker for an ordinal item, with a "How to test" help sheet.
struct OrdinalItemSection: View {
    let item: OrdinalItem
    @Binding var selection: ScoreOption?
    @State private var showHelp = false

    var body: some View {
        Section {
            ForEach(item.options) { option in
                Button {
                    selection = option
                } label: {
                    HStack(alignment: .top) {
                        Text(option.score.map(String.init) ?? "NT")
                            .font(.headline.monospacedDigit()).frame(width: 32)
                        VStack(alignment: .leading) {
                            Text(option.label)
                            if !option.detail.isEmpty {
                                Text(option.detail).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        if selection == option { Image(systemName: "checkmark.circle.fill").foregroundStyle(.tint) }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        } header: {
            HStack {
                Text(item.title)
                Spacer()
                Button("How to test") { showHelp = true }.font(.caption)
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
    @State private var e: ScoreOption?
    @State private var v: ScoreOption?
    @State private var m: ScoreOption?
    @State private var pupils: GCS.PupilReactivity?

    private var payload: GCSPayload { GCSPayload(eye: e?.score, verbal: v?.score, motor: m?.score, pupils: pupils) }
    private var complete: Bool { e != nil && v != nil && m != nil }

    var body: some View {
        Form {
            OrdinalItemSection(item: GCS.eye, selection: $e)
            OrdinalItemSection(item: GCS.verbal, selection: $v)
            OrdinalItemSection(item: GCS.motor, selection: $m)
            Section {
                Picker("Pupils", selection: $pupils) {
                    Text("Not recorded").tag(GCS.PupilReactivity?.none)
                    ForEach(GCS.PupilReactivity.allCases, id: \.self) { Text($0.label).tag(Optional($0)) }
                }
            } header: { Text("Pupil reactivity (for GCS-P)") }
              footer: { Text("GCS-P = GCS − pupil score (Brennan 2018).") }
            ExaminerField()
            Section("Result") {
                Text(payload.summary).font(.title3.monospacedDigit())
                if complete && payload.total == nil {
                    Text("One or more components NT: report components, not a total.").font(.caption)
                }
            }
        }
        .navigationTitle("GCS")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    LocalStore.save(payload, module: .gcs, summary: "GCS " + payload.summary,
                                    examiner: examiner, patient: patient, context: context)
                    dismiss()
                }.disabled(!complete)
            }
        }
    }
}

struct FOURView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""
    @State private var e: ScoreOption?
    @State private var m: ScoreOption?
    @State private var b: ScoreOption?
    @State private var r: ScoreOption?

    private var payload: FOURPayload { FOURPayload(e: e?.score, m: m?.score, b: b?.score, r: r?.score) }

    var body: some View {
        Form {
            OrdinalItemSection(item: FOUR.eye, selection: $e)
            OrdinalItemSection(item: FOUR.motor, selection: $m)
            OrdinalItemSection(item: FOUR.brainstem, selection: $b)
            OrdinalItemSection(item: FOUR.respiration, selection: $r)
            ExaminerField()
            Section("Result") { Text(payload.summary).font(.title3.monospacedDigit()) }
        }
        .navigationTitle("FOUR Score")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    LocalStore.save(payload, module: .four, summary: "FOUR " + payload.summary,
                                    examiner: examiner, patient: patient, context: context)
                    dismiss()
                }.disabled(payload.total == nil)
            }
        }
    }
}
