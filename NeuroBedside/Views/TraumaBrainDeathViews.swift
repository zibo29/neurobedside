import SwiftUI
import SwiftData
import NeuroCore

// MARK: - Shared controls

/// Two big buttons for a yes/no answer that starts empty. `yesIsGood` colours the answer that satisfies the criterion green.
private struct YesNoButtons: View {
    @Binding var value: Bool?
    var yes: LocalizedStringKey = "Yes"
    var no: LocalizedStringKey = "No"
    var yesIsGood = true
    var body: some View {
        HStack(spacing: 8) {
            button(yes, true)
            button(no, false)
        }
    }
    private func button(_ title: LocalizedStringKey, _ v: Bool) -> some View {
        let tint: Color = (v == yesIsGood) ? .green : .red
        let on = value == v
        return Button { value = on ? nil : v } label: {
            Text(title).font(.callout.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 40)
                .foregroundStyle(on ? AnyShapeStyle(OnFill(tint)) : AnyShapeStyle(.primary))
                .background(on ? tint : Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.borderless)
    }
}

/// One criterion: icon, short title, details behind (i), and two answer buttons.
private struct CheckRow: View {
    let check: BrainDeath.Check
    let yes: LocalizedStringKey
    let no: LocalizedStringKey
    @Binding var value: Bool?
    /// Reflexes only: "Not testable" (nil = option not offered).
    var notTestable: Binding<Bool>? = nil
    @State private var showDetail = false
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                Image(systemName: check.systemImage).foregroundStyle(Color.accentColor).frame(width: 26)
                Text(check.title).font(.callout.weight(.semibold))
                Spacer()
                Button { showDetail.toggle() } label: { Image(systemName: "info.circle") }
                    .buttonStyle(.borderless).accessibilityLabel(Text("Details"))
            }
            if showDetail { Text(check.detail).font(.caption).foregroundStyle(.secondary) }
            if let notTestable, notTestable.wrappedValue {
                Button { notTestable.wrappedValue = false } label: {
                    Label("Not testable → instrumental test required", systemImage: "questionmark.circle.fill")
                        .font(.callout.weight(.semibold)).padding(.vertical, 6).frame(maxWidth: .infinity, minHeight: 40)
                        .foregroundStyle(OnFill(.orange)).background(Color.orange, in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.borderless)
            } else {
                YesNoButtons(value: $value, yes: yes, no: no)
                if let notTestable {
                    Button { notTestable.wrappedValue = true; value = nil } label: {
                        Label("Not testable", systemImage: "questionmark.circle").font(.caption)
                    }
                    .buttonStyle(.borderless)
                }
            }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Modified Fisher

struct ModifiedFisherView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""
    @State private var payload = ModifiedFisherPayload()
    @State private var showTable = false

    private func color(_ g: Int) -> Color {
        switch g {
        case 0, 1: return .green
        case 2, 3: return .orange
        default: return .red
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Label("Subarachnoid blood on the first CT", systemImage: "1.circle.fill").font(.headline)
                ForEach(ModifiedFisher.SAH.allCases) { s in
                    VStack(alignment: .leading, spacing: 2) {
                        ChoiceTile(title: s.label, selected: payload.sah == s) { payload.sah = s }
                        Text(s.detail).font(.caption).foregroundStyle(.secondary).padding(.leading, 4)
                    }
                }
                Label("Blood in both lateral ventricles (IVH)?", systemImage: "2.circle.fill").font(.headline)
                YesNoButtons(value: $payload.ivh, yesIsGood: false)

                if let g = payload.grade {
                    HStack(spacing: 16) {
                        TotalBadge(value: "\(g)", caption: "mFisher", color: color(g)).frame(width: 120)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(ModifiedFisher.description(g)).font(.headline)
                            if let or = ModifiedFisher.crudeOddsRatio[g] {
                                Text("Symptomatic vasospasm: crude OR \(or, specifier: "%.1f") vs grades 0–1").font(.callout)
                            } else {
                                Text("Lowest risk group (grades 0–1)").font(.callout)
                            }
                        }
                    }
                } else if payload.sah == ModifiedFisher.SAH.none && payload.ivh == true {
                    Label("IVH without SAH is not covered by the modified Fisher scale.", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                } else {
                    Label("Answer both questions to see the grade.", systemImage: "hand.tap").foregroundStyle(.secondary)
                }
                Text("Risk of vasospasm and delayed cerebral ischaemia rises with grade; use it with clinical monitoring and TCD, not alone.")
                    .font(.caption).foregroundStyle(.secondary)
                TextField("Notes", text: $payload.notes, axis: .vertical).textFieldStyle(.roundedBorder)
                ExaminerInline()
                PrimaryButton(title: "Save", systemImage: "square.and.arrow.down.fill") {
                    LocalStore.save(payload, module: .modifiedFisher, summary: payload.summary,
                                    examiner: examiner, patient: patient, context: context)
                    dismiss()
                }
                .disabled(payload.grade == nil)
                ReferenceLine(ids: ["frontera2006"])
            }
            .padding()
        }
        .oledBackground()
        .navigationTitle("Modified Fisher")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showTable = true } label: { Image(systemName: "info.circle") }
                    .accessibilityLabel(Text("Grades"))
            }
        }
        .sheet(isPresented: $showTable) {
            NavigationStack {
                List {
                    ForEach(0...4, id: \.self) { g in
                        HStack {
                            Text(verbatim: "\(g)").font(.title3.bold()).frame(width: 30)
                            Text(ModifiedFisher.description(g))
                        }
                    }
                    Section {
                        Text("Thick = completely filling at least one cistern or fissure. IVH = blood in both lateral ventricles.")
                        ReferenceLine(ids: ["frontera2006"])
                    }
                }
                .navigationTitle("Modified Fisher grades")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showTable = false } } }
            }
            .presentationDetents([.medium, .large])
        }
    }
}

// MARK: - Brain death

struct BrainDeathView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""
    @AppStorage("brainDeathRegion") private var regionRaw = BrainDeath.Region.international.rawValue
    @State private var payload = BrainDeathPayload()
    @State private var loaded = false

    private enum Field { case base, paco2, ph, hours }
    @FocusState private var focus: Field?

    private var region: BrainDeath.Region { payload.protocolChoice }

    private func answer(_ id: String) -> Binding<Bool?> {
        Binding(get: { payload.answers[id] }, set: { payload.answers[id] = $0 })
    }

    var body: some View {
        Form {
            Section {
                Picker("Protocol", selection: $payload.protocolChoice) {
                    ForEach(BrainDeath.Region.allCases) { r in Text(r.title).tag(r) }
                }
                .pickerStyle(.segmented)
                Text(region.source).font(.caption).foregroundStyle(.secondary)
                Label("Adults. A checklist to support the protocol: it does not determine or certify death.", systemImage: "exclamationmark.shield.fill")
                    .font(.caption).foregroundStyle(.orange)
            }

            Section {
                ForEach(BrainDeath.prerequisites(region)) { c in
                    CheckRow(check: c, yes: "Met", no: "Not met", value: answer(c.id))
                }
            } header: { Text("1. Prerequisites") }

            Section {
                ForEach(BrainDeath.reflexes(region)) { c in
                    // Coma is a finding, not a reflex: "Absent / Present" would be ambiguous.
                    CheckRow(check: c, yes: c.id == "rx.coma" ? "Yes" : "Absent", no: c.id == "rx.coma" ? "No" : "Present", value: answer(c.id),
                             notTestable: !c.canBeNotTestable ? nil : Binding(get: { payload.notTestable.contains(c.id) },
                                                  set: { if $0 { payload.notTestable.insert(c.id) } else { payload.notTestable.remove(c.id) } }))
                }
            } header: { Text("2. Coma and brainstem reflexes") }

            apneaSection

            if region == .italy { italySection } else {
                Section {
                    Toggle("Part of the exam cannot be done, or a confounder cannot be removed", isOn: $payload.examIncomplete)
                } header: { Text("Ancillary test") } footer: {
                    Text("Ancillary tests: radionuclide perfusion scan or 4-vessel angiography preferred; TCD alone is not sufficient (IBCC).")
                }
            }

            // An answer already given stays visible, so it can still be changed.
            if !payload.instrumentalReasons.isEmpty || payload.flowStudyAbsent != nil {
                Section {
                    ForEach(payload.instrumentalReasons, id: \.self) { Label($0, systemImage: "arrow.right.circle") }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Absent cerebral blood flow documented?").font(.callout.weight(.semibold))
                        YesNoButtons(value: $payload.flowStudyAbsent)
                    }
                } header: {
                    if payload.instrumentalReasons.isEmpty { Text("Cerebral blood flow study") } else if region == .italy { Text("Cerebral blood flow study required") } else { Text("Ancillary test required") }
                }
            }

            Section {
                StatusCard(status: payload.status)
                TextField("Notes", text: $payload.notes, axis: .vertical)
            } header: { Text("Result") }
            ExaminerField()
            Section {
                ReferenceLine(ids: region == .italy ? ["dm2008", "law578"] : ["greer2023", "greer2020", "ibccBrainDeath"])
            }
        }
        .oledBackground()
        .navigationTitle("Brain death")
        .navigationBarTitleDisplayMode(.inline)
        .scrollDismissesKeyboard(.interactively)
        .onAppear {
            guard !loaded else { return }
            loaded = true
            payload.protocolChoice = BrainDeath.Region(rawValue: regionRaw) ?? .international
        }
        .onChange(of: payload.protocolChoice) { _, new in regionRaw = new.rawValue }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focus = nil }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    LocalStore.save(payload, module: .brainDeath, summary: payload.summary,
                                    examiner: examiner, patient: patient, context: context)
                    dismiss()
                }
            }
        }
    }

    private var apneaSection: some View {
        Section {
            DisclosureGroup("Before and during the test") {
                ForEach(BrainDeath.apneaPrerequisites, id: \.self) { Text($0).font(.callout) }
            }
            Toggle("Apnea test not possible or aborted", isOn: $payload.apneaNotPossible)
            if !payload.apneaNotPossible {
                if region == .international {
                    Toggle("Chronic hypercapnia (COPD, OHS)", isOn: $payload.chronicHypercapnia)
                }
                NumberBoxRow(label: "Baseline PaCO2", unit: "mmHg", value: $payload.baselinePaCO2, field: .base, focus: $focus)
                NumberBoxRow(label: "Final PaCO2", unit: "mmHg", value: $payload.finalPaCO2, field: .paco2, focus: $focus)
                NumberBoxRow(label: "Final pH", unit: "", value: $payload.finalPH, field: .ph, focus: $focus)
                if let ph = payload.finalPH, ph < 6.5 || ph > 8 {
                    Text("Check the pH value (expected 6.8–7.6).").font(.callout).foregroundStyle(.orange)
                }
                if let ok = payload.apneaTargetReached {
                    if ok {
                        Label("Target reached", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                    } else {
                        Label("Target not reached", systemImage: "xmark.circle.fill").foregroundStyle(.orange)
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("Any breathing effort during the test?").font(.callout.weight(.semibold))
                    YesNoButtons(value: $payload.breathingObserved, yesIsGood: false)
                }
            }
        } header: { Text("3. Apnea test") } footer: {
            if region == .italy {
                Text("Italy: PaCO2 ≥ 60 mmHg and pH ≤ 7.40 off the ventilator (DM 2008, art. 3).")
            } else {
                Text("International: PaCO2 ≥ 60 mmHg and pH ≤ 7.30; with chronic hypercapnia also ≥ 20 mmHg above baseline.")
            }
        }
    }

    private var italySection: some View {
        Group {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text("EEG silence at the start of observation").font(.callout.weight(.semibold))
                    YesNoButtons(value: $payload.eegSilenceStart)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("EEG silence at the end of observation").font(.callout.weight(.semibold))
                    YesNoButtons(value: $payload.eegSilenceEnd)
                }
                Toggle("EEG not usable (artefacts) or reflexes not testable", isOn: $payload.eegNotUsable)
                NumberBoxRow(label: "Observation period", unit: "h", value: $payload.observationHours, field: .hours, focus: $focus)
                Toggle("Child under 1 year", isOn: $payload.ageUnderOneYear)
            } header: { Text("4. EEG and observation (Italy)") } footer: {
                Text("Observation ≥ 6 h, adults and children. The collegio medico checks all criteria at least twice, at the start and at the end. Neonates: only if born after 38 weeks and after 1 week of life. CNS-depressant drugs or uncertain aetiology (prerequisites answered 'Not met') require a flow study.")
            }
            Section {
                Text("Medico legale (or direzione sanitaria / anatomopatologo)")
                Text("Anestesista-rianimatore")
                Text("Neurofisiopatologo (or neurologo / neurochirurgo esperto in EEG)")
            } header: { Text("Collegio medico (L. 578/1993)") } footer: {
                Text("Composition from L. 578/1993 art. 2: partially verified.")
            }
        }
    }
}

private struct StatusCard: View {
    let status: BrainDeath.Status
    private var info: (title: LocalizedStringKey, icon: String, tint: Color, items: [String]) {
        switch status {
        case .incomplete(let m): return ("Incomplete", "hourglass", .gray, m)
        case .notReady(let m): return ("Prerequisites not met: correct or wait", "pause.circle.fill", .orange, m)
        case .notMet(let m): return ("Criteria NOT met", "xmark.octagon.fill", .blue, m)
        case .needsInstrumental(let m): return ("Clinical criteria met: instrumental test required", "waveform.path.ecg", .orange, m)
        case .criteriaMet: return ("All criteria entered are met for this protocol", "checkmark.seal.fill", .indigo, [])
        }
    }
    var body: some View {
        let i = info
        VStack(alignment: .leading, spacing: 6) {
            Label(i.title, systemImage: i.icon).font(.headline).foregroundStyle(i.tint)
            ForEach(i.items, id: \.self) { Text("• \($0)").font(.callout) }
            if case .criteriaMet = status {
                Text("Determination and certification remain with the responsible physicians (in Italy, the collegio medico), following local law and protocol.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - ISNCSCI / ASIA

struct ISNCSCIView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""
    @State private var payload = ISNCSCIPayload()
    @State private var side: ISNCSCI.Side = .right
    @State private var showLegend = false
    @State private var landmark: String?

    private let regions: [(title: LocalizedStringKey, levels: [String])] = [
        ("Cervical", ["C2", "C3", "C4", "C5", "C6", "C7", "C8"]),
        ("Thoracic", ["T1", "T2", "T3", "T4", "T5", "T6", "T7", "T8", "T9", "T10", "T11", "T12"]),
        ("Lumbar", ["L1", "L2", "L3", "L4", "L5"]),
        ("Sacral", ["S1", "S2", "S3", "S4-5"])
    ]

    private func binding(_ dict: WritableKeyPath<ISNCSCIPayload, [String: Int]>, _ level: String) -> Binding<Int?> {
        let k = ISNCSCIPayload.key(side, level)
        return Binding(get: { payload[keyPath: dict][k] }, set: { payload[keyPath: dict][k] = $0 })
    }

    var body: some View {
        Form {
            Section {
                ResultGrid(result: payload.result)
            } header: { Text("Classification") }

            Section {
                Menu {
                    ForEach(ISNCSCI.dermatomes.reversed(), id: \.self) { l in
                        Button(l) { payload.fillNormal(through: l) }
                    }
                } label: { Label("Normal down to…", systemImage: "arrow.down.to.line") }
                Menu {
                    ForEach(ISNCSCI.levels.dropLast().reversed(), id: \.self) { l in
                        Button(l) { payload.fillAbsent(below: l) }
                    }
                } label: { Label("Empty boxes below… = 0", systemImage: "0.circle") }
                Button(role: .destructive) { payload = ISNCSCIPayload() } label: { Label("Clear all", systemImage: "trash") }
            } header: { Text("Quick fill (both sides)") } footer: {
                Text("Then correct single values. Empty = not tested (NT).")
            }

            Section {
                Picker("Side", selection: $side) {
                    ForEach(ISNCSCI.Side.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                HStack {
                    Text("Level").frame(maxWidth: .infinity, alignment: .leading)
                    Text("Motor").frame(width: 52)
                    Text("LT").frame(width: 46)
                    Text("PP").frame(width: 46)
                }
                .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            }

            ForEach(regions, id: \.levels) { region in
                Section(region.title) {
                    ForEach(region.levels, id: \.self) { level in
                        HStack(spacing: 6) {
                            Button { landmark = level } label: {
                                VStack(alignment: .leading, spacing: 0) {
                                    Text(verbatim: level).font(.headline).monospacedDigit()
                                    let muscle = ISNCSCI.muscleName(level)
                                    if !muscle.isEmpty { Text(muscle).font(.caption2).foregroundStyle(.secondary).lineLimit(1) }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(.borderless).tint(.primary)
                            if ISNCSCI.keyMuscles.contains(level) {
                                GradeCell(value: binding(\.motor, level), maxValue: 5).frame(width: 52)
                            } else {
                                Color.clear.frame(width: 52, height: 1)
                            }
                            GradeCell(value: binding(\.lightTouch, level), maxValue: 2).frame(width: 46)
                            GradeCell(value: binding(\.pinPrick, level), maxValue: 2).frame(width: 46)
                        }
                    }
                }
            }

            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Voluntary anal contraction (VAC)").font(.callout.weight(.semibold))
                    YesNoButtons(value: $payload.vac)
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("Deep anal pressure (DAP)").font(.callout.weight(.semibold))
                    YesNoButtons(value: $payload.dap)
                }
            } header: { Text("Sacral function (both sides)") }

            Section {
                ForEach(ISNCSCI.Side.allCases) { s in
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(s.title): non-key muscle function more than 3 levels below the motor level?").font(.callout)
                        YesNoButtons(value: Binding(get: { payload.nonKeyBelow[s.rawValue] },
                                                    set: { payload.nonKeyBelow[s.rawValue] = $0 }))
                    }
                }
            } header: { Text("Only if AIS looks like B") } footer: {
                Text("Non-key muscles can change AIS B into C (ISNCSCI 2019).")
            }

            Section {
                TextField("Notes (e.g. reason for NT, central cord or Brown-Séquard pattern)", text: $payload.notes, axis: .vertical)
            }
            ExaminerField()
            Section {
                Text("Neurogenic shock (bradycardia, hypotension) is different from spinal shock (loss of reflexes below the lesion). MAP targets after acute SCI are debated: guideline ranges go from 75–80 up to 90–95 mmHg for several days; IBCC considers about 75–85 mmHg reasonable.")
                    .font(.caption).foregroundStyle(.secondary)
                ReferenceLine(ids: ["rupp2021", "isncsciItalian", "ibccSCI"])
            }
        }
        .oledBackground()
        .navigationTitle("ASIA / ISNCSCI")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showLegend = true } label: { Image(systemName: "info.circle") }
                    .accessibilityLabel(Text("Grades"))
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    LocalStore.save(payload, module: .isncsci, summary: payload.summary,
                                    examiner: examiner, patient: patient, context: context)
                    dismiss()
                }
            }
        }
        .alert(Text(verbatim: landmark ?? ""), isPresented: Binding(get: { landmark != nil }, set: { if !$0 { landmark = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            if let l = landmark {
                let muscle = ISNCSCI.muscleName(l)
                Text(muscle.isEmpty ? ISNCSCI.landmark(l) : ISNCSCI.landmark(l) + "\n" + muscle)
            }
        }
        .sheet(isPresented: $showLegend) {
            NavigationStack {
                List {
                    Section {
                        Text("0 = total paralysis")
                        Text("1 = palpable or visible contraction")
                        Text("2 = active movement, gravity eliminated")
                        Text("3 = active movement against gravity")
                        Text("4 = against gravity and some resistance")
                        Text("5 = normal")
                    } header: { Text("Motor") }
                    Section {
                        Text("0 = absent")
                        Text("1 = altered (decreased, impaired or increased)")
                        Text("2 = normal")
                    } header: { Text("Sensory: light touch (LT) and pin prick (PP)") }
                    Section {
                        ForEach(ISNCSCI.AIS.allCases, id: \.self) { a in
                            Text(verbatim: "\(a.rawValue) – \(a.meaning)")
                        }
                    } header: { Text("ASIA Impairment Scale") }
                    Section {
                        Text("Tap a level to see its key sensory point.")
                        ReferenceLine(ids: ["rupp2021", "isncsciItalian"])
                    }
                }
                .navigationTitle("ISNCSCI grades")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showLegend = false } } }
            }
        }
    }
}

/// A tappable box showing a grade; tap opens a menu with the grades and NT.
private struct GradeCell: View {
    @Binding var value: Int?
    let maxValue: Int
    private var tint: Color {
        guard let value else { return Color(.tertiarySystemFill) }
        if value == maxValue { return .green }
        return value == 0 ? .red : .orange
    }
    var body: some View {
        Menu {
            ForEach((0...maxValue).reversed(), id: \.self) { v in
                Button { value = v } label: { Text(verbatim: "\(v)") }
            }
            Button { value = nil } label: { Text("NT") }
        } label: {
            Text(verbatim: value.map(String.init) ?? "–")
                .font(.headline).monospacedDigit()
                .frame(maxWidth: .infinity, minHeight: 38)
                .foregroundStyle(value == nil ? AnyShapeStyle(.secondary) : AnyShapeStyle(OnFill(tint)))
                .background(tint, in: RoundedRectangle(cornerRadius: 8))
        }
    }
}

private struct ResultGrid: View {
    let result: ISNCSCI.Result
    private func v(_ s: String?) -> String { s ?? "ND" }
    private func n(_ i: Int?) -> String { i.map(String.init) ?? "–" }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 16) {
                TotalBadge(value: result.ais?.rawValue ?? "ND", caption: "AIS", color: aisColor).frame(width: 120)
                VStack(alignment: .leading, spacing: 4) {
                    Text("NLI: \(v(result.nli))").font(.title3.bold())
                    if let c = result.complete {
                        if c { Text("Complete").font(.callout) } else { Text("Incomplete").font(.callout) }
                    } else {
                        Text("Complete / incomplete: ND").font(.callout).foregroundStyle(.secondary)
                    }
                }
            }
            Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 4) {
                GridRow {
                    Text(verbatim: "")
                    Text("R").bold()
                    Text("L").bold()
                }
                GridRow { Text("Sensory level"); Text(verbatim: v(result.sensoryLevel[.right])); Text(verbatim: v(result.sensoryLevel[.left])) }
                GridRow { Text("Motor level"); Text(verbatim: v(result.motorLevel[.right])); Text(verbatim: v(result.motorLevel[.left])) }
                if !result.sensoryZPP.isEmpty || !result.motorZPP.isEmpty {
                    GridRow { Text("Sensory ZPP"); Text(verbatim: result.sensoryZPP[.right] ?? "NA"); Text(verbatim: result.sensoryZPP[.left] ?? "NA") }
                    GridRow { Text("Motor ZPP"); Text(verbatim: result.motorZPP[.right] ?? "NA"); Text(verbatim: result.motorZPP[.left] ?? "NA") }
                }
                GridRow { Text("UEMS (25)"); Text(verbatim: n(result.uems[.right])); Text(verbatim: n(result.uems[.left])) }
                GridRow { Text("LEMS (25)"); Text(verbatim: n(result.lems[.right])); Text(verbatim: n(result.lems[.left])) }
                GridRow { Text("LT (56)"); Text(verbatim: n(result.lightTouch[.right])); Text(verbatim: n(result.lightTouch[.left])) }
                GridRow { Text("PP (56)"); Text(verbatim: n(result.pinPrick[.right])); Text(verbatim: n(result.pinPrick[.left])) }
            }
            .font(.callout).monospacedDigit()
            if let a = result.ais { Text(a.meaning).font(.caption).foregroundStyle(.secondary) }
        }
    }
    private var aisColor: Color {
        switch result.ais {
        case .a: return .red
        case .b: return .orange
        case .c: return .yellow
        case .d: return .teal
        case .e: return .green
        case .none: return .gray
        }
    }
}
