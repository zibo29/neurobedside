import SwiftUI
import SwiftData
import NeuroCore

/// Blood pressure limits in acute ischaemic stroke: two or three taps, one target.
struct StrokeBPView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""
    @State private var payload = StrokeBPPayload()
    @State private var showInfo = false

    private enum Field { case sbp, dbp }
    @FocusState private var focus: Field?

    private let threeColumns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ChoiceRow(title: "Thrombolysis", systemImage: "syringe.fill",
                          options: StrokeBP.Thrombolysis.allCases, label: \.title, selection: $payload.thrombolysis, columns: 3)
                ChoiceRow(title: "Thrombectomy", systemImage: "scribble.variable",
                          options: StrokeBP.Thrombectomy.allCases, label: \.title, selection: $payload.thrombectomy, columns: 3)
                if payload.thrombectomy == .done { ticiPicker }
                target
                if payload.scenario != nil { measured }
                TextField("Notes", text: $payload.notes, axis: .vertical).textFieldStyle(.roundedBorder)
                ExaminerInline()
                PrimaryButton(title: "Save", systemImage: "square.and.arrow.down.fill") {
                    LocalStore.save(payload, module: .strokeBP, summary: payload.summary,
                                    examiner: examiner, patient: patient, context: context)
                    dismiss()
                }
                .disabled(payload.scenario == nil)
                ReferenceLine(ids: ["sandset2026", "prabhakaran2026"])
            }
            .padding()
        }
        .scrollDismissesKeyboard(.interactively)
        .oledBackground()
        .sensoryFeedback(.selection, trigger: payload)
        .animation(.snappy, value: payload)
        .onChange(of: payload.thrombectomy) { _, new in if new != .done { payload.tici = nil } }
        .navigationTitle("Stroke: blood pressure")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showInfo = true } label: { Image(systemName: "info.circle") }.accessibilityLabel(Text("All targets"))
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focus = nil }
            }
        }
        .sheet(isPresented: $showInfo) { info }
    }

    private var ticiPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Final TICI grade", systemImage: "arrow.triangle.branch").font(.headline)
            LazyVGrid(columns: threeColumns, spacing: 8) {
                ForEach(StrokeBP.TICI.allCases) { t in
                    let on = payload.tici == t
                    let tint: Color = t.isSuccessful ? .green : .orange
                    Button { payload.tici = on ? nil : t } label: {
                        Text(verbatim: t.rawValue).font(.title3.bold())
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .foregroundStyle(OnFill(on ? tint : nil))
                            .background(on ? tint : tint.opacity(0.18), in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(verbatim: "TICI \(t.rawValue)"))
                    .accessibilityHint(Text(t.detail))
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            if let t = payload.tici { Text(t.detail).font(.caption).foregroundStyle(.secondary) }
        }
    }

    @ViewBuilder private var target: some View {
        if let s = payload.scenario {
            VStack(alignment: .leading, spacing: 10) {
                Text(s.title).font(.headline)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(verbatim: "< \(s.limit.sbp)/\(s.limit.dbp)").font(.system(.largeTitle, design: .rounded).bold()).monospacedDigit()
                        .contentTransition(.numericText())
                    Text("mmHg").font(.title3).foregroundStyle(.secondary)
                }
                Label(s.period, systemImage: "clock").font(.callout.weight(.semibold))
                if let floor = s.doNotLowerBelow {
                    Label("Do not lower the systolic pressure below \(floor) mmHg", systemImage: "arrow.down.to.line")
                        .font(.callout.weight(.semibold)).foregroundStyle(.orange)
                }
                ForEach(s.notes, id: \.self) { Text($0).font(.caption).foregroundStyle(.secondary) }
            }
            .bedsideCard(tint: .accentColor)
        } else {
            Label("Answer the questions above to see the target.", systemImage: "hand.tap")
                .font(.callout).foregroundStyle(.secondary).bedsideCard()
        }
    }

    private var measured: some View {
        VStack(alignment: .leading, spacing: 10) {
            NumberBoxRow(label: "Systolic now", unit: "mmHg", value: $payload.sbp, field: Field.sbp, focus: $focus, wholeNumber: true)
            NumberBoxRow(label: "Diastolic now", unit: "mmHg", value: $payload.dbp, field: Field.dbp, focus: $focus, wholeNumber: true)
            if focus == nil && payload.isImplausible {
                Label("Check the values: they are outside the plausible range.", systemImage: "exclamationmark.triangle.fill")
                    .font(.callout).foregroundStyle(.orange)
            } else if let sbp = payload.sbp, let dbp = payload.dbp, sbp <= dbp {
                Label("Check the values: systolic must be higher than diastolic.", systemImage: "exclamationmark.triangle.fill")
                    .font(.callout).foregroundStyle(.orange)
            }
            if let map = payload.meanPressure {
                Text("Mean pressure \(Int(map.rounded())) mmHg").font(.callout).foregroundStyle(.secondary)
            }
            switch payload.verdict {
            case .aboveLimit?: verdict("Above the limit", "arrow.up.circle.fill", .red)
            case .withinLimit?: verdict("Within the limit", "checkmark.circle.fill", .green)
            case .lowSystolic?: verdict("Systolic below 140: do not lower further", "arrow.down.circle.fill", .orange)
            case .lowForThrombectomy?: verdict("Below 140: raise it for the procedure", "arrow.down.circle.fill", .orange)
            case .low?: verdict("Low for an acute stroke: look for the cause", "arrow.down.circle.fill", .orange)
            case .hypotension?: verdict("Hypotension: correct it now", "exclamationmark.triangle.fill", .red)
            case nil: EmptyView()
            }
            if payload.verdict?.needsCorrection == true, let s = payload.scenario {
                ForEach(Array(StrokeBP.lowPressureSteps(s).enumerated()), id: \.offset) { i, step in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(verbatim: "\(i + 1)").font(.callout.bold()).monospacedDigit().foregroundStyle(.secondary)
                        Text(verbatim: step).font(.callout).fixedSize(horizontal: false, vertical: true)
                    }
                }
                ReferenceLine(ids: ["powers2019", "sandset2021", "talke2014"])
            }
        }
        .bedsideCard()
    }

    private func verdict(_ title: LocalizedStringKey, _ icon: String, _ tint: Color) -> some View {
        Label(title, systemImage: icon).font(.callout.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(OnFill(tint)).background(tint, in: RoundedRectangle(cornerRadius: 10))
    }

    private var info: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(StrokeBP.Scenario.allCases, id: \.self) { s in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(s.title).font(.callout)
                            Text(verbatim: "< \(s.limit.sbp)/\(s.limit.dbp) mmHg").font(.headline).monospacedDigit()
                            Text(s.period).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                } header: { Text("All targets") }
                Section {
                    Text("Hypotension must be corrected to protect the brain and the other organs. The guidelines give no number: the app warns below 90 systolic or 65 mean, and suggests looking for a cause below 120. During thrombectomy it warns below 140.")
                        .font(.callout)
                    ReferenceLine(ids: ["powers2019", "sandset2021", "leonardibee2002", "talke2014"])
                } header: { Text("Low pressure") }
                Section {
                    ForEach(StrokeBP.TICI.allCases) { t in
                        HStack(alignment: .firstTextBaseline) {
                            Text(verbatim: t.rawValue).font(.headline).frame(width: 36, alignment: .leading)
                            Text(t.detail).font(.callout)
                        }
                    }
                } header: { Text("TICI grades") }
                Section {
                    Text("Some reviews suggest a systolic pressure of 120–160 mmHg after TICI 2b–3 and 120–180 mmHg after TICI 2a or lower. The app follows the 2026 guidelines, which advise against lowering it below 140 mmHg after successful reperfusion.")
                        .font(.callout)
                    ReferenceLine(ids: ["sandset2026", "prabhakaran2026", "qaryouti2023"])
                }
            }
            .navigationTitle("Stroke: blood pressure")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showInfo = false } } }
        }
        .oledBackground()
        .presentationDetents([.medium, .large])
    }
}
