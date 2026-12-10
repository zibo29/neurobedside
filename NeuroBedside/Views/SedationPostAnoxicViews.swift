import SwiftUI
import SwiftData
import NeuroCore

struct SedationDeliriumView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""
    @State private var payload = SedationDeliriumPayload()
    @State private var rassOption: ScoreOption?

    var body: some View {
        Form {
            OrdinalItemSection(item: RASS.item, selection: Binding(
                get: { rassOption },
                set: { rassOption = $0; payload.cam.rass = $0?.score }))
            Section("Sedatives / analgesics running") {
                TextField("Drug, dose, time of last change", text: $payload.sedatives, axis: .vertical)
            }
            if payload.cam.result == .unableToAssess {
                Section { Text("RASS −4 or −5: CAM-ICU cannot be assessed. Reassess later.") }
            } else if payload.cam.rass != nil {
                camSections
            }
            ExaminerField()
            Section("Result") {
                Text(payload.summary).font(.headline)
                ReferenceLine(ids: ["sessler2002", "ely2001"])
            }
        }
        .navigationTitle("RASS + CAM-ICU")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    LocalStore.save(payload, module: .sedationDelirium, summary: payload.summary,
                                    examiner: examiner, patient: patient, context: context)
                    dismiss()
                }.disabled(payload.cam.rass == nil)
            }
        }
    }

    @ViewBuilder private var camSections: some View {
        Section {
            Picker("Acute change or fluctuation", selection: $payload.cam.acuteChangeOrFluctuation) {
                Text("–").tag(Bool?.none); Text("Yes").tag(Bool?.some(true)); Text("No").tag(Bool?.some(false))
            }
            .pickerStyle(.segmented)
            HelpDisclosure(guide: CAMICU.feature1Guide)
        } header: { Text("Feature 1 – Acute onset or fluctuating course") }

        if payload.cam.acuteChangeOrFluctuation == true {
            Section {
                Stepper("Errors: \(payload.cam.attentionErrors.map(String.init) ?? "–")",
                        value: Binding(get: { payload.cam.attentionErrors ?? 0 }, set: { payload.cam.attentionErrors = $0 }), in: 0...10)
                HelpDisclosure(guide: CAMICU.feature2Guide)
            } header: { Text("Feature 2 – Inattention (> 2 errors)") }
        }
        if payload.cam.feature2 == true {
            Section("Feature 3 – Altered level of consciousness") {
                if payload.cam.feature3 == true { Text("Present (RASS ≠ 0)") } else { Text("Absent (RASS 0) – test Feature 4") }
            }
            if payload.cam.feature3 == false {
                Section {
                    Stepper("Errors: \(payload.cam.thinkingErrors.map(String.init) ?? "–")",
                            value: Binding(get: { payload.cam.thinkingErrors ?? 0 }, set: { payload.cam.thinkingErrors = $0 }), in: 0...5)
                    HelpDisclosure(guide: CAMICU.feature4Guide)
                } header: { Text("Feature 4 – Disorganised thinking (> 1 error)") }
            }
        }
    }
}

private struct HelpDisclosure: View {
    let guide: HelpGuide
    var body: some View {
        DisclosureGroup("How to test") { HelpGuideBody(guide: guide) }.font(.callout)
    }
}

struct PostAnoxicView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""
    @State private var payload = PostAnoxicPayload()

    var body: some View {
        Form {
            Section {
                Text("Checklist reproducing the ERC-ESICM 2025 algorithm for patients comatose after cardiac arrest. It predicts neurological outcome only and does not account for extracerebral factors. It is not a decision rule for withdrawal of treatment.")
                    .font(.callout)
            }
            Section("Entry criteria") {
                Stepper("Hours since ROSC: \(payload.hoursSinceROSC)", value: $payload.hoursSinceROSC, in: 0...336, step: 12)
                Toggle("Unconscious", isOn: $payload.unconscious)
                Stepper("GCS motor: \(payload.gcsMotor)", value: $payload.gcsMotor, in: 1...6)
                Toggle("Major confounders excluded", isOn: $payload.confoundersExcluded)
                Text(PostAnoxic.confounders.joined(separator: " · ")).font(.caption).foregroundStyle(.secondary)
            }
            Section {
                ForEach(PostAnoxic.Unfavourable.allCases) { sign in
                    Toggle(isOn: Binding(
                        get: { payload.unfavourable.contains(sign) },
                        set: { if $0 { payload.unfavourable.insert(sign) } else { payload.unfavourable.remove(sign) } })) {
                        VStack(alignment: .leading) {
                            Text(sign.label)
                            Text(sign.detail).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            } header: { Text("Unfavourable signs (≥ 2 → poor outcome very likely)") }
            Section {
                ForEach(PostAnoxic.Favourable.allCases) { sign in
                    Toggle(sign.label, isOn: Binding(
                        get: { payload.favourable.contains(sign) },
                        set: { if $0 { payload.favourable.insert(sign) } else { payload.favourable.remove(sign) } }))
                }
            } header: { Text("Favourable signs (any → good outcome likely)") }
            Section("Result") {
                Text(payload.outcome.title).font(.title3.bold())
                ForEach(payload.advisories, id: \.self) { Label($0, systemImage: "exclamationmark.triangle").font(.callout) }
                ReferenceLine(ids: ["nolan2025"])
            }
            Section("Notes") { TextField("Notes", text: $payload.notes, axis: .vertical) }
            ExaminerField()
        }
        .navigationTitle("Post-anoxic coma")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    LocalStore.save(payload, module: .postAnoxic, summary: payload.summary,
                                    examiner: examiner, patient: patient, context: context)
                    dismiss()
                }
            }
        }
    }
}
