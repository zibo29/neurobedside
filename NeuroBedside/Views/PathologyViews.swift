import SwiftUI
import SwiftData
import NeuroCore

struct NIHSSView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""
    @State private var selections: [String: ScoreOption] = [:]
    @State private var notes = ""

    private var payload: NIHSSPayload {
        var p = NIHSSPayload()
        for (k, v) in selections { p.scores[k] = .some(v.score) }
        p.notes = notes
        return p
    }

    private var severityColor: Color {
        guard let t = payload.total else { return .secondary }
        switch t {
        case 0: return .green
        case 1...4: return .yellow
        case 5...15: return .orange
        default: return .red
        }
    }

    var body: some View {
        GuidedScale(items: NIHSS.items, selections: $selections, higherIsBetter: false,
                    total: payload.total.map { "\($0)/42" } ?? "\(selections.count)/\(NIHSS.items.count)",
                    totalColor: severityColor, caption: payload.total.map(NIHSS.severity), compact: true) {
            VStack(alignment: .leading, spacing: 16) {
                if let t = payload.total {
                    TotalBadge(value: "\(t)", caption: "NIHSS / 42", color: severityColor)
                    Text(NIHSS.severity(t)).font(.headline)
                    Text("Severity bands from the Italian form (secondary source); use the item profile, not only the total.")
                        .font(.caption).foregroundStyle(.secondary)
                } else {
                    TotalBadge(value: "\(selections.count)/\(NIHSS.items.count)", caption: "items scored", color: .gray)
                }
                Label("Score what the patient does on the first attempt, not what you think they can do. Record as you go; do not go back to change scores.",
                      systemImage: "lightbulb")
                    .font(.caption).foregroundStyle(.secondary)
                TextField("Notes (reason for any UN)", text: $notes, axis: .vertical).textFieldStyle(.roundedBorder)
                ExaminerInline()
                PrimaryButton(title: "Save", systemImage: "square.and.arrow.down.fill") {
                    LocalStore.save(payload, module: .nihss, summary: payload.summary,
                                    examiner: examiner, patient: patient, context: context)
                    dismiss()
                }
                .disabled(payload.total == nil)
                ReferenceLine(ids: ["brott1989", "nihssItalian"])
            }
        }
        .navigationTitle("NIHSS")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ICHScoreView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""
    @State private var payload = ICHScorePayload()
    @State private var a = 0.0
    @State private var b = 0.0
    @State private var c = 0.0

    var body: some View {
        Form {
            Section {
                Stepper("GCS: \(payload.input.gcs)  (+\(payload.input.gcsPoints))", value: $payload.input.gcs, in: 3...15)
                Text("3–4 = 2 points · 5–12 = 1 point · 13–15 = 0").font(.caption).foregroundStyle(.secondary)
            } header: { Text("Glasgow Coma Scale (on presentation or after resuscitation)") }
            Section {
                HStack {
                    Text("Volume (mL)")
                    Spacer()
                    TextField("mL", value: $payload.input.volumeML, format: .number)
                        .keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 80)
                }
                DisclosureGroup("Estimate with ABC/2") {
                    numberRow("A – largest diameter (cm)", $a)
                    numberRow("B – perpendicular diameter (cm)", $b)
                    numberRow("C – slices with bleed × thickness (cm)", $c)
                    Button("Use ABC/2 = \(ICHScoreInput.abc2(a: a, b: b, c: c), specifier: "%.1f") mL") {
                        payload.input.volumeML = ICHScoreInput.abc2(a: a, b: b, c: c)
                    }
                    ReferenceLine(ids: ["kothari1996"])
                }
            } header: { Text("ICH volume (≥ 30 mL = +1)") }
            Section("CT and patient") {
                Toggle("Intraventricular haemorrhage (+1)", isOn: $payload.input.intraventricular)
                Toggle("Infratentorial origin (+1)", isOn: $payload.input.infratentorial)
                Stepper("Age: \(payload.input.age)  (≥ 80 = +1)", value: $payload.input.age, in: 18...110)
            }
            ExaminerField()
            Section {
                Text("ICH score \(payload.input.score) / 6").font(.largeTitle.bold())
                if let m = ICHScoreInput.derivationMortality[payload.input.score] {
                    Text("30-day mortality in the derivation cohort (n = 152): \(m)%")
                } else {
                    Text("Score 6: no mortality figure reported in the derivation cohort.")
                }
                Text("A grading and communication tool, not a decision rule. Do not use it alone to limit or withdraw care: early care limitations can make poor prognosis self-fulfilling (AHA/ASA 2022).")
                    .font(.caption).foregroundStyle(.secondary)
                ReferenceLine(ids: ["hemphill2001", "greenberg2022"])
            } header: { Text("Result") }
        }
        .navigationTitle("ICH score")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    LocalStore.save(payload, module: .ichScore, summary: payload.summary,
                                    examiner: examiner, patient: patient, context: context)
                    dismiss()
                }
            }
        }
    }

    private func numberRow(_ label: LocalizedStringKey, _ value: Binding<Double>) -> some View {
        HStack {
            Text(label).font(.callout)
            Spacer()
            TextField("0", value: value, format: .number)
                .keyboardType(.decimalPad).multilineTextAlignment(.trailing).frame(width: 70)
        }
    }
}
