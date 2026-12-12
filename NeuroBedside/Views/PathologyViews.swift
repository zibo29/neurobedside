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
    // GCS, volume and age start empty: the score is shown and saved only once all three are entered.
    @State private var gcs: Int?
    @State private var volume: Double?
    @State private var age: Double?
    @State private var intraventricular = false
    @State private var infratentorial = false
    @State private var a: Double?
    @State private var b: Double?
    @State private var c: Double?

    @State private var showABC2 = false

    private enum Field { case volume, a, b, c, age }
    @FocusState private var focus: Field?
    private var fields: [Field] { showABC2 ? [.volume, .a, .b, .c, .age] : [.volume, .age] }

    private static let ageRange = 18.0...110.0

    private var payload: ICHScorePayload? {
        guard let gcs, let volume, let age, Self.ageRange.contains(age) else { return nil }
        var p = ICHScorePayload()
        p.input.gcs = gcs
        p.input.volumeML = volume
        p.input.age = Int(age)
        p.input.intraventricular = intraventricular
        p.input.infratentorial = infratentorial
        return p
    }
    private var abc2: Double? {
        guard let a, let b, let c else { return nil }
        return ICHScoreInput.abc2(a: a, b: b, c: c)
    }
    private var gcsPoints: Int? {
        gcs.map { g in
            var i = ICHScoreInput()
            i.gcs = g
            return i.gcsPoints
        }
    }

    private func move(_ step: Int) {
        guard let focus, let i = fields.firstIndex(of: focus), fields.indices.contains(i + step) else { return }
        self.focus = fields[i + step]
    }

    var body: some View {
        ScrollViewReader { proxy in
            form.onChange(of: focus) { _, field in
                guard let field else { return }
                // After the keypad is up: keep the active row clear of the buttons above the keypad.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    withAnimation { proxy.scrollTo(field, anchor: .center) }
                }
            }
        }
    }

    private var form: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    ZStack(alignment: .leading) {   // same height before and after, so the scale stays under the finger
                        Label("Drag along the scale or tap a number", systemImage: "hand.draw.fill")
                            .font(.callout).foregroundStyle(.secondary)
                            .opacity(gcs == nil ? 1 : 0).accessibilityHidden(gcs != nil)
                        if let gcs, let gcsPoints { Text("GCS: \(gcs)  (+\(gcsPoints))").font(.title3.bold()) }
                    }
                    GCSSlider(value: $gcs)
                    Text("3–4 = 2 points · 5–12 = 1 point · 13–15 = 0").font(.caption).foregroundStyle(.secondary)
                }
            } header: { Text("Glasgow Coma Scale (on presentation or after resuscitation)") }
            Section {
                NumberBoxRow(label: "Volume", unit: "mL", value: $volume, field: .volume, focus: $focus).id(Field.volume)
                DisclosureGroup("Estimate with ABC/2", isExpanded: $showABC2) {
                    NumberBoxRow(label: "A – largest diameter", unit: "cm", value: $a, field: .a, focus: $focus).id(Field.a)
                    NumberBoxRow(label: "B – perpendicular diameter", unit: "cm", value: $b, field: .b, focus: $focus).id(Field.b)
                    NumberBoxRow(label: "C – slices with bleed × thickness", unit: "cm", value: $c, field: .c, focus: $focus).id(Field.c)
                    if [a, b, c].contains(where: { ($0 ?? 0) > 15 }) {
                        Label("Check the unit: enter centimetres, not millimetres.", systemImage: "exclamationmark.triangle.fill")
                            .font(.callout).foregroundStyle(.orange)
                    }
                    if let abc2 {
                        Button("Use ABC/2 = \(abc2, specifier: "%.1f") mL") { volume = abc2 }
                    } else {
                        Text("Enter A, B and C to get the volume.").font(.callout).foregroundStyle(.secondary)
                    }
                    ReferenceLine(ids: ["kothari1996"])
                }
            } header: { Text("ICH volume (≥ 30 mL = +1)") }
            Section("CT and patient") {
                Toggle("Intraventricular haemorrhage (+1)", isOn: $intraventricular)
                Toggle("Infratentorial origin (+1)", isOn: $infratentorial)
                NumberBoxRow(label: "Age (≥ 80 = +1)", unit: "years", value: $age, field: .age, focus: $focus, wholeNumber: true).id(Field.age)
                if let age, age > Self.ageRange.upperBound {
                    Text("Enter an age from 18 to 110.").font(.callout).foregroundStyle(.orange)
                }
            }
            ExaminerField()
            Section {
                if let payload {
                    Text("ICH score \(payload.input.score) / 6").font(.largeTitle.bold())
                    if let m = ICHScoreInput.derivationMortality[payload.input.score] {
                        Text("30-day mortality in the derivation cohort (n = 152): \(m)%")
                    } else {
                        Text("Score 6: no mortality figure reported in the derivation cohort.")
                    }
                } else {
                    Label("Enter GCS, volume and age (18–110) to see the score.", systemImage: "square.and.pencil")
                        .foregroundStyle(.secondary)
                }
                Text("A grading and communication tool, not a decision rule. Do not use it alone to limit or withdraw care: early care limitations can make poor prognosis self-fulfilling (AHA/ASA 2022).")
                    .font(.caption).foregroundStyle(.secondary)
                ReferenceLine(ids: ["hemphill2001", "greenberg2022"])
            } header: { Text("Result") }
        }
        .navigationTitle("ICH score")
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Button { move(-1) } label: { Image(systemName: "chevron.up") }
                    .accessibilityLabel(Text("Previous box")).disabled(focus == nil || focus == fields.first)
                Button { move(1) } label: { Image(systemName: "chevron.down") }
                    .accessibilityLabel(Text("Next box")).disabled(focus == nil || focus == fields.last)
                Spacer()
                Button("Done") { focus = nil }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    guard let payload else { return }
                    LocalStore.save(payload, module: .ichScore, summary: payload.summary,
                                    examiner: examiner, patient: patient, context: context)
                    dismiss()
                }
                .disabled(payload == nil)
            }
        }
    }
}
