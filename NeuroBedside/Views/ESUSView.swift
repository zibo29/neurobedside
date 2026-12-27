import SwiftUI
import SwiftData
import NeuroCore

/// ESUS criteria first, then the RoPE score and, with a foramen ovale, the PASCAL category. One page, two results in the strip.
struct ESUSView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""
    @State private var payload = ESUSPayload()
    private enum Field { case age }
    @FocusState private var focus: Field?

    var body: some View {
        VStack(spacing: 0) {
            strip
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    SectionHeader(title: "ESUS criteria", systemImage: "magnifyingglass")
                    Text("What did the tests show?").font(.callout).foregroundStyle(.secondary)
                    ForEach(ESUS.Finding.allCases) { findingCard($0) }
                    if payload.verdict == .esus {
                        Label("No reason for anticoagulants on its own: keep looking for atrial fibrillation.", systemImage: "waveform.path.ecg")
                            .font(.callout.weight(.semibold)).fixedSize(horizontal: false, vertical: true).bedsideCard(tint: .green)
                    }
                    SectionHeader(title: "RoPE score", systemImage: "heart.fill")
                    if case .otherCause? = payload.verdict {
                        Label("Another cause was found: RoPE does not apply.", systemImage: "exclamationmark.triangle.fill")
                            .font(.callout.weight(.semibold)).foregroundStyle(.orange)
                    }
                    NumberBoxRow(label: "Age", unit: "years", value: $payload.age, field: Field.age, focus: $focus, wholeNumber: true)
                        .bedsideCard()
                    if focus == nil, let age = payload.age, ESUS.agePoints(age) == nil {
                        Label("RoPE is for adults, 18 years or older.", systemImage: "exclamationmark.triangle.fill").font(.callout).foregroundStyle(.orange)
                    }
                    question("Hypertension", "heart.text.square.fill", $payload.hypertension, pointWhen: false)
                    question("Diabetes", "drop.fill", $payload.diabetes, pointWhen: false)
                    question("Previous stroke or TIA", "clock.arrow.circlepath", $payload.previousStroke, pointWhen: false)
                    question("Smoker", "smoke.fill", $payload.smoker, pointWhen: false)
                    question("Cortical infarct on CT or MRI", "brain", $payload.corticalInfarct, pointWhen: true)
                    if let r = payload.rope { ropeCard(r) }
                    SectionHeader(title: "Patent foramen ovale", systemImage: "circle.lefthalf.filled")
                    question("Foramen ovale found", "heart.circle.fill", $payload.foramenOvale)
                    if payload.foramenOvale == true {
                        question("Large shunt (> 20 bubbles)", "circle.hexagongrid.fill", $payload.largeShunt)
                        question("Atrial septal aneurysm (≥ 10 mm)", "arrow.left.and.right", $payload.septalAneurysm)
                    }
                    if let p = payload.pascal { pascalCard(p) }
                    TextField("Notes", text: $payload.notes, axis: .vertical).textFieldStyle(.roundedBorder)
                    ExaminerInline()
                    PrimaryButton(title: "Save", systemImage: "square.and.arrow.down.fill", action: save)
                        .disabled(payload.verdict == nil && payload.rope == nil)
                    ReferenceLine(ids: ["hart2014", "nouh2016", "kent2013", "kent2021", "caso2024"])
                }
                .padding()
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .oledBackground()
        .animation(.snappy, value: payload)
        .onChange(of: payload.foramenOvale) { _, new in
            if new != true { payload.largeShunt = nil; payload.septalAneurysm = nil }
        }
        .navigationTitle("ESUS and RoPE score")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                InfoButton(title: String(localized: "ESUS and RoPE score"), guide: ESUS.guide, howTitle: "Minimum tests", howIcon: "list.clipboard",
                           criteriaTitle: "Definitions", label: "How to use it")
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focus = nil }
            }
        }
    }

    private func save() {
        LocalStore.save(payload, module: .esus, summary: payload.summary, examiner: examiner, patient: patient, context: context)
        dismiss()
    }

    // MARK: Strip

    private var strip: some View {
        HStack(spacing: 8) {
            resultTile("ESUS", verdictText, verdictTint)
            resultTile("RoPE", payload.rope.map { "\($0)/10" } ?? "–", payload.rope.map { $0 >= 7 ? .orange : .teal })
        }
        .padding(.horizontal).padding(.vertical, 8)
        .background(BarSurface())
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
    private var verdictText: String {
        switch payload.verdict {
        case .esus?: return String(localized: "Criteria met")
        case .otherCause?: return String(localized: "Excluded")
        case nil: return "\(payload.findings.count)/\(ESUS.Finding.allCases.count)"
        }
    }
    private var verdictTint: Color? {
        switch payload.verdict {
        case .esus?: return .green
        case .otherCause?: return .red
        case nil: return nil
        }
    }
    private func resultTile(_ title: String, _ value: String, _ tint: Color?) -> some View {
        VStack(spacing: 0) {
            Text(verbatim: title).font(.caption.weight(.semibold))
            Text(verbatim: value).font(.title3.bold()).monospacedDigit().contentTransition(.numericText())
        }
        .lineLimit(1).minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity, minHeight: 52)
        .foregroundStyle(OnFill(tint))
        .background(tint ?? Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: Bedside.corner))
        .accessibilityElement(children: .combine)
    }

    // MARK: Cards

    private func findingCard(_ f: ESUS.Finding) -> some View {
        let value = Binding(get: { payload.findings[f.rawValue] }, set: { payload.findings[f.rawValue] = $0 })
        let tint: Color? = value.wrappedValue.map { $0 ? .red : .green }
        return VStack(alignment: .leading, spacing: 10) {
            CardHeader(title: f.title, systemImage: f.systemImage, subtitle: f.detail, tint: tint ?? .accentColor)
            YesNoButtons(value: value, yes: "Present", no: "Absent", yesIsGood: false)
        }
        .bedsideCard(tint: tint)
    }

    /// `pointWhen`: the answer that gives one RoPE point.
    private func question(_ title: LocalizedStringKey, _ icon: String, _ value: Binding<Bool?>, pointWhen: Bool? = nil) -> some View {
        let answered = value.wrappedValue != nil
        return HStack(spacing: 10) {
            IconBadge(systemImage: icon, tint: answered ? .teal : .accentColor)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(title).font(.callout.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    if let pointWhen, let v = value.wrappedValue {
                        Text(verbatim: v == pointWhen ? "+1" : "0").font(.headline).monospacedDigit().foregroundStyle(.secondary)
                    }
                }
                HStack(spacing: 8) {
                    answer("Yes", true, value)
                    answer("No", false, value)
                }
            }
        }
        .bedsideCard(tint: answered ? .teal : nil)
    }
    /// Neutral colours: here yes and no are neither good nor bad.
    private func answer(_ title: LocalizedStringKey, _ v: Bool, _ value: Binding<Bool?>) -> some View {
        let on = value.wrappedValue == v
        return Button { value.wrappedValue = on ? nil : v } label: {
            Text(title).font(.callout.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(OnFill(on ? .teal : nil))
                .background(on ? Color.teal : Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func ropeCard(_ r: Int) -> some View {
        let a = ESUS.attributable(r)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(verbatim: "\(a.value)%").font(.system(.largeTitle, design: .rounded).bold()).monospacedDigit().contentTransition(.numericText())
                Text(verbatim: "(95% CI \(a.ci.lowerBound)–\(a.ci.upperBound))").font(.callout).foregroundStyle(.secondary)
            }
            ProgressView(value: Double(a.value), total: 100).tint(r >= 7 ? .orange : .teal)
            Text("Probability that a foramen ovale, if present, is the cause of the stroke.").font(.callout).fixedSize(horizontal: false, vertical: true)
        }
        .bedsideCard(tint: r >= 7 ? .orange : .teal)
    }

    private func pascalCard(_ p: ESUS.PASCAL) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            CardHeader(title: p.title, systemImage: "heart.circle.fill", subtitle: String(localized: "PASCAL classification"), tint: p.tint)
            Text(verbatim: p.closure).font(.callout).fixedSize(horizontal: false, vertical: true)
            if let age = payload.age, age > 60 {
                Label("Over 60 years there is not enough evidence on closure.", systemImage: "exclamationmark.triangle.fill")
                    .font(.callout.weight(.semibold)).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
            } else {
                Text("Data from patients aged 18–60. Decide with the stroke team and the cardiologist.").font(.caption).foregroundStyle(.secondary)
            }
        }
        .bedsideCard(tint: p.tint)
    }
}

extension ESUS.Finding {
    var systemImage: String {
        switch self {
        case .lacunar: return "smallcircle.filled.circle"
        case .stenosis: return "arrow.right.and.line.vertical.and.arrow.left"
        case .cardiac: return "heart.fill"
        case .other: return "ellipsis.circle.fill"
        }
    }
}

extension ESUS.PASCAL {
    var tint: Color {
        switch self {
        case .unlikely: return .teal
        case .possible: return .orange
        case .probable: return .red
        }
    }
}
