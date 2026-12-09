import SwiftUI
import Combine
import SwiftData
import NeuroCore

/// Step-by-step CRSR-FAST: pre-check → 1-min baseline → core items in order (stop rule) →
/// optional supplementary items → result. Follows the CRSR-FAST record form (Bodien 2023, Fig. 1).
struct CRSRFastView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""

    enum Step: Hashable { case precheck, baseline, item(Int), supplementary, result }

    @State private var payload = CRSRFastPayload()
    @State private var step: Step = .precheck
    @State private var showArousalHelp = false

    var body: some View {
        VStack(spacing: 0) {
            ProgressHeader(step: step)
            switch step {
            case .precheck: precheck
            case .baseline: BaselineStep(payload: $payload) { step = .item(0) }
            case .item(let i): itemStep(index: i)
            case .supplementary: supplementary
            case .result: result
            }
        }
        .navigationTitle("CRS-R FAST")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showArousalHelp = true
                } label: { Label("Arousal facilitation", systemImage: "hand.raised") }
            }
        }
        .sheet(isPresented: $showArousalHelp) {
            NavigationStack {
                HelpGuideContent(guide: CRSRFast.arousalFacilitation)
                    .navigationTitle("Arousal facilitation")
                    .safeAreaInset(edge: .bottom) {
                        Button("Applied – count it (\(payload.arousalFacilitationCount))") {
                            payload.arousalFacilitationCount += 1
                            showArousalHelp = false
                        }
                        .buttonStyle(.borderedProminent).padding()
                    }
            }
        }
    }

    // MARK: Steps

    private var precheck: some View {
        Form {
            Section {
                Text("Use when the patient is not consistently following commands. Validated in adults with acute TBI in the ICU; use in non-traumatic DoC is still being studied. When possible, examine after sedation has been lifted.")
                    .font(.callout)
            }
            Section("Confounders – CRSR-FAST record form") {
                ForEach(Confounder.allCases.filter(\.isOnFastRecordForm)) { confounderToggle($0) }
            }
            Section("Other confounders") {
                ForEach(Confounder.allCases.filter { !$0.isOnFastRecordForm }) { confounderToggle($0) }
            }
            Section {
                Picker("RASS", selection: $payload.rass) {
                    Text("Not recorded").tag(Int?.none)
                    ForEach(RASS.item.options, id: \.id) { o in Text(o.label).tag(o.score) }
                }
            } header: { Text("Sedation level") }
              footer: { Text("RASS helps decide whether sedation may be masking responses (full RASS + CAM-ICU in its own module).") }
            Section("Psychoactive medications / paralytics") {
                TextField("Name, dose, time given, time lifted", text: $payload.medications, axis: .vertical)
            }
            Section {
                ForEach(["RUE", "LUE", "RLE", "LLE"], id: \.self) { limb in
                    TextField(limb, text: Binding(
                        get: { payload.restingPosture[limb] ?? "" },
                        set: { payload.restingPosture[limb] = $0 }))
                }
            } header: { Text("Resting posture") }
              footer: { Text("Record posture of each limb (e.g. flexed, extended, contracture): it can limit motor responses.") }
            Section {
                Button("Start 1-minute baseline observation") { step = .baseline }
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private func confounderToggle(_ c: Confounder) -> some View {
        Toggle(c.label, isOn: Binding(
            get: { payload.confounders.contains(c) },
            set: { if $0 { payload.confounders.insert(c) } else { payload.confounders.remove(c) } }))
    }

    private func itemStep(index: Int) -> some View {
        let item = CRSRFast.coreItems[index]
        return FastItemStep(item: item, position: "Core item \(index + 1) of \(CRSRFast.coreItems.count)",
                            result: resultBinding(item)) {
            // Manual rule 11: stop at the first sign of consciousness. Command following (item 1) is
            // always administered first, which satisfies the manual's exception (rule 9).
            if payload.session.result(for: item) == .present || index == CRSRFast.coreItems.count - 1 {
                step = .result
            } else {
                step = .item(index + 1)
            }
        }
    }

    private var supplementary: some View {
        Form {
            Section {
                Text("Supplementary items: functional object use and accurate communication detect emergence from MCS (eMCS); intentional communication is an MCS+ sign.")
                    .font(.callout)
            }
            ForEach(CRSRFast.supplementaryItems) { item in
                Section(item.title) {
                    ResultPicker(result: resultBinding(item))
                    NavigationLink("How to test") { HelpGuideContent(guide: item.guide).navigationTitle(item.title) }
                }
            }
            Section { Button("Done") { step = .result }.frame(maxWidth: .infinity) }
        }
    }

    private var result: some View {
        let c = payload.classification
        return Form {
            Section("CRSR-FAST rating") {
                Text(c.fastConscious.map { $0 ? "Conscious" : "Not conscious" } ?? "Incomplete")
                    .font(.largeTitle.bold())
                    .foregroundStyle(c.fastConscious == true ? .green : (c.fastConscious == false ? .orange : .secondary))
            }
            Section {
                Text(c.category.title).font(.title2)
                Text(c.category.definition).font(.callout)
                ReferenceLine(ids: c.category.referenceIDs)
            } header: { Text("Suggested category") }
              footer: { Text("MCS−/MCS+/eMCS follow the item markings on the CRSR-FAST form, but the validated CRSR-FAST output is only conscious / not conscious. Confirm with repeated assessments and the full CRS-R.") }

            if !c.advisories.isEmpty {
                Section("Before you conclude") {
                    ForEach(c.advisories, id: \.self) { Label($0, systemImage: "exclamationmark.triangle") }
                }
            }
            Section("Items") {
                ForEach(CRSRFast.allItems) { item in
                    HStack {
                        Text(item.title)
                        Spacer()
                        Text(payload.session.result(for: item).shortLabel).foregroundStyle(.secondary)
                    }
                    .onTapGesture { if item.kind == .core { step = .item(item.order - 1) } }
                }
                if payload.session.stopRuleReached || payload.session.allCoreAdministered {
                    Button("Continue with remaining / supplementary items") {
                        if let next = payload.session.nextCoreItem { step = .item(next.order - 1) } else { step = .supplementary }
                    }
                }
            }
            Section("Eye opening during the exam") {
                Picker("Eye opening", selection: $payload.session.arousal) {
                    ForEach(ArousalObservation.allCases, id: \.self) { Text($0.label).tag($0) }
                }
                .pickerStyle(.inline).labelsHidden()
            }
            Section("Cognitive-motor dissociation") {
                Picker("fMRI/EEG result", selection: $payload.cmd) {
                    ForEach(CMDStatus.allCases, id: \.self) { Text($0.label).tag($0) }
                }
                Text("CMD can only be detected with task-based fMRI or EEG; enter a result obtained elsewhere.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Completion code") {
                Picker("Code", selection: $payload.completionCode) {
                    Text("Not set").tag(CompletionCode?.none)
                    ForEach(CompletionCode.allCases) { Text($0.label).tag(Optional($0)) }
                }
                Stepper("Arousal facilitation: \(payload.arousalFacilitationCount)", value: $payload.arousalFacilitationCount, in: 0...20)
            }
            Section("Notes") { TextField("Observations that may influence scoring", text: $payload.notes, axis: .vertical) }
            ExaminerField()
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    let c = payload.classification
                    let rating = c.fastConscious.map { $0 ? "Conscious" : "Not conscious" } ?? "Incomplete"
                    LocalStore.save(payload, module: .crsrFast, summary: "CRS-R FAST: \(rating) · \(c.category.title)",
                                    examiner: examiner, patient: patient, context: context)
                    dismiss()
                }
            }
        }
    }

    private func resultBinding(_ item: FastItem) -> Binding<FastItemResult> {
        Binding(get: { payload.session.result(for: item) },
                set: { payload.session.results[item.id] = $0 })
    }
}

// MARK: - Components

private struct ProgressHeader: View {
    let step: CRSRFastView.Step
    var body: some View {
        let value: Double = switch step {
        case .precheck: 0
        case .baseline: 1
        case .item(let i): Double(i + 2)
        case .supplementary: 7
        case .result: 8
        }
        ProgressView(value: value, total: 8).padding(.horizontal)
    }
}

private struct BaselineStep: View {
    @Binding var payload: CRSRFastPayload
    let done: () -> Void
    @State private var remaining = CRSRFast.baselineObservationSeconds
    @State private var running = false
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Form {
            Section {
                Text("Observe without stimulating for 1 minute. Note eye opening, visual tracking and active movements. Keep watching for automatic motor behaviours and spontaneous words during the whole exam: they are scored when they meet the criteria. If the eyes close for ≥ 3 s or there is no response, give the Arousal Facilitation Protocol (hand icon).")
                    .font(.callout)
                HStack {
                    Text("\(remaining) s").font(.system(size: 44, weight: .bold, design: .rounded).monospacedDigit())
                    Spacer()
                    Button(running ? "Pause" : "Start") { running.toggle() }.buttonStyle(.bordered)
                }
            }
            Section("Spontaneous behaviours") {
                ForEach(["Eye opening", "Visual tracking", "Active movements"], id: \.self) { key in
                    TextField(key, text: Binding(get: { payload.spontaneousBehaviours[key] ?? "" },
                                                 set: { payload.spontaneousBehaviours[key] = $0 }))
                }
            }
            Section {
                Button("Continue to core items") {
                    payload.session.baselineCompleted = true
                    done()
                }.frame(maxWidth: .infinity)
            }
        }
        .onReceive(timer) { _ in
            guard running, remaining > 0 else { return }
            remaining -= 1
            if remaining == 0 { running = false }
        }
    }
}

private struct FastItemStep: View {
    let item: FastItem
    let position: String
    @Binding var result: FastItemResult
    let next: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(position).font(.caption).foregroundStyle(.secondary)
                    Text(item.title).font(.title2.bold())
                    Text(item.sign.marker).font(.caption.bold())
                        .padding(.horizontal, 8).padding(.vertical, 2)
                        .background(.tint.opacity(0.15), in: Capsule())
                    HelpGuideBody(guide: item.guide)
                }
                .padding()
            }
            VStack(spacing: 8) {
                ResultPicker(result: $result)
                Button(result == .present ? "Present – stop rule reached" : "Next") { next() }
                    .buttonStyle(.borderedProminent)
                    .frame(maxWidth: .infinity)
                    .disabled(result == .notTested)
            }
            .padding()
            .background(.bar)
        }
    }
}

struct ResultPicker: View {
    @Binding var result: FastItemResult
    var body: some View {
        Picker("Result", selection: $result) {
            Text("Present").tag(FastItemResult.present)
            Text("Absent").tag(FastItemResult.absent)
            Text("Can't test").tag(FastItemResult.unableToTest)
        }
        .pickerStyle(.segmented)
    }
}

extension FastItemResult {
    var shortLabel: String {
        switch self {
        case .notTested: return "–"
        case .present: return "Present"
        case .absent: return "Absent"
        case .unableToTest: return "Can't test"
        }
    }
}

extension DoCLevelSign {
    var marker: String {
        switch self {
        case .mcsMinus: return "MCS− sign"
        case .mcsPlus: return "MCS+ sign"
        case .emergence: return "eMCS sign"
        }
    }
}
