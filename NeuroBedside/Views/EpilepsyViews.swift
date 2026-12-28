import SwiftUI
import SwiftData
import NeuroCore

// MARK: - Shared pieces

/// Pictogram, title and an optional line underneath, at the top of a card.
struct CardHeader: View {
    let title: String
    let systemImage: String
    var subtitle: String? = nil
    var tint: Color = .accentColor
    var body: some View {
        HStack(spacing: 12) {
            IconBadge(systemImage: systemImage, tint: tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title).font(.callout.weight(.semibold))
                if let subtitle { Text(verbatim: subtitle).font(.caption).foregroundStyle(.secondary) }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}

/// "Go back" and "Next" at the bottom, as on the other guided sections.
private struct StepBar: View {
    let isLast: Bool
    let nextTitle: Text
    var canFinish = true
    let back: (() -> Void)?
    let next: () -> Void
    var body: some View {
        HStack(spacing: 8) {
            if let back {
                Button(action: back) {
                    Label("Go back", systemImage: "chevron.left").font(.headline)
                        .frame(minWidth: 110, minHeight: 48)
                        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: Bedside.corner))
                }
                .buttonStyle(.plain)
            }
            Button(action: next) {
                Label { nextTitle } icon: { Image(systemName: isLast ? "checkmark.circle.fill" : "arrow.right.circle.fill") }
                    .font(.headline).lineLimit(1).minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .foregroundStyle(OnFill(isLast ? .green : .accentColor))
                    .background(isLast ? Color.green : Color.accentColor, in: RoundedRectangle(cornerRadius: Bedside.corner))
            }
            .buttonStyle(.plain)
            .disabled(isLast && !canFinish).opacity(isLast && !canFinish ? 0.4 : 1)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .padding(.horizontal).padding(.vertical, 4)
        .background(BarSurface())
    }
}

private func neighbour<T: Equatable>(_ item: T, in all: [T], _ offset: Int) -> T? {
    guard let i = all.firstIndex(of: item), all.indices.contains(i + offset) else { return nil }
    return all[i + offset]
}

// MARK: - Seizure and status epilepticus

/// Clock from the start of the seizure, the step for that time, and the doses for the weight of the patient.
struct SeizureView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""
    @State private var payload = SeizurePayload()
    @State private var page = Seizure.Phase.checks
    @State private var showAlternatives = false
    @FocusState private var focus: Field?
    private enum Field { case weight }

    var body: some View {
        VStack(spacing: 0) {
            strip
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if payload.stoppedAt != nil { stoppedCard }
                    if page == .checks { startCard }
                    weightCard
                    adviceCard
                    if page == .checks { checksCard } else { drugCards }
                    if page == .third { infusionCard }
                    if !payload.given.isEmpty { logCard }
                    if page == .third { ExaminerInline() }
                    ReferenceLine(ids: Seizure.guide.referenceIDs)
                }
                .padding()
            }
            .id(page)       // each page starts from the top
            .scrollDismissesKeyboard(.interactively)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if focus == nil {
                StepBar(isLast: page == .third, nextTitle: nextTitle, canFinish: canSave,
                        back: neighbour(page, in: Seizure.Phase.allCases, -1).map { p in { go(p) } },
                        next: { if let p = neighbour(page, in: Seizure.Phase.allCases, 1) { go(p) } else { save() } })
            }
        }
        .oledBackground()
        .onAppear {
            // Leaving the page or the app during a seizure must not lose the clock. Read here and not in init: the
            // menu creates this view before the draft exists.
            guard payload.isEmpty, let draft = LocalStore.draft(for: patient.id) else { return }
            payload = draft
            if let phase = draft.phase(at: .now), draft.stoppedAt == nil { page = phase }
        }
        .onChange(of: payload) { _, new in LocalStore.setDraft(new.isEmpty ? nil : new, for: patient.id) }
        .navigationTitle("Seizure")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                InfoButton(title: String(localized: "Seizure and status epilepticus"), guide: Seizure.guide, howTitle: "How to use it",
                           howIcon: "hand.tap", criteriaTitle: "Definitions", label: "How to use it")
            }
            ToolbarItem(placement: .confirmationAction) { Button("Save", action: save).disabled(!canSave) }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focus = nil }
            }
        }
    }

    private var canSave: Bool { payload.startedAt != nil || !payload.given.isEmpty }
    private var nextTitle: Text {
        guard let p = neighbour(page, in: Seizure.Phase.allCases, 1) else { return Text("Save and finish") }
        return Text("Next: \(p.title)")
    }
    private func go(_ p: Seizure.Phase) {
        focus = nil
        showAlternatives = false
        withAnimation(.snappy) { page = p }
    }
    private func save() {
        LocalStore.save(payload, module: .seizure, summary: payload.summary, examiner: examiner, patient: patient, context: context)
        payload = SeizurePayload()
        LocalStore.setDraft(nil, for: patient.id)
        dismiss()
    }

    // MARK: Clock and steps

    private var strip: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            let now = timeline.date
            let phase = payload.phase(at: now)
            VStack(spacing: 8) {
                HStack(spacing: 12) {
                    Image(systemName: payload.stoppedAt == nil ? "timer" : "checkmark.circle.fill").font(.title2)
                    Text(verbatim: clock(at: now)).font(.system(.title, design: .rounded).bold()).monospacedDigit()
                        .accessibilityLabel(Text("Time from the start"))
                        .accessibilityValue(Text(verbatim: clock(at: now)))
                    Spacer(minLength: 0)
                    clockButton
                }
                .foregroundStyle(payload.stoppedAt == nil ? (phase?.tint ?? .secondary) : .green)
                HStack(spacing: 6) {
                    ForEach(Seizure.Phase.allCases) { chip($0, isNow: payload.stoppedAt == nil && phase == $0) }
                }
            }
            .sensoryFeedback(.warning, trigger: phase)
        }
        .padding(.horizontal).padding(.vertical, 8)
        .background(BarSurface())
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private func clock(at now: Date) -> String {
        guard let m = payload.minutes(at: now) else { return "--:--" }
        let s = Int(m * 60)
        return s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s % 3600 / 60, s % 60) : String(format: "%02d:%02d", s / 60, s % 60)
    }

    @ViewBuilder private var clockButton: some View {
        if payload.startedAt == nil {
            stripButton("Start", "play.fill", .red) { payload.startedAt = .now }
        } else if payload.stoppedAt == nil {
            stripButton("Seizure stopped", "stop.fill", .green) { payload.stoppedAt = .now }
        } else {
            stripButton("Started again", "arrow.counterclockwise", .orange) { payload.stoppedAt = nil }
        }
    }
    private func stripButton(_ title: LocalizedStringKey, _ icon: String, _ tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon).font(.headline).lineLimit(1).minimumScaleFactor(0.7)
                .padding(.horizontal, 14).frame(minHeight: 44)
                .foregroundStyle(OnFill(tint)).background(tint, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    /// Coloured = the step for the time elapsed. Outlined = the page shown.
    private func chip(_ p: Seizure.Phase, isNow: Bool) -> some View {
        let done = p == .checks ? payload.checks.count == Seizure.Check.allCases.count : payload.hasGiven(p)
        return Button { go(p) } label: {
            VStack(spacing: 2) {
                Text(verbatim: p.window).font(.caption2.weight(.semibold)).monospacedDigit()
                HStack(spacing: 3) {
                    Image(systemName: p.systemImage).font(.callout.weight(.semibold))
                    if done {
                        Image(systemName: "checkmark").font(.caption.bold())
                    }
                }
            }
            .lineLimit(1).minimumScaleFactor(0.6)
            .padding(.horizontal, 3)
            .frame(maxWidth: .infinity, minHeight: 50)
            .foregroundStyle(OnFill(isNow ? p.tint : nil, otherwise: page == p ? .primary : .secondary))
            .background(isNow ? p.tint : Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.accentColor, lineWidth: page == p ? 3 : 0))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: "\(p.title), \(p.window)"))
        .accessibilityAddTraits(page == p ? .isSelected : [])
        .accessibilityRemoveTraits(page == p ? [] : .isSelected)
    }

    // MARK: Cards

    private var startCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            CardHeader(title: String(localized: "When did it start?"), systemImage: "clock.fill")
            HStack(spacing: 6) {
                ForEach([0, 5, 10, 20, 30], id: \.self) { m in
                    Button {
                        payload.startedAt = Date.now.addingTimeInterval(-Double(m) * 60)
                        payload.stoppedAt = nil
                    } label: {
                        VStack(spacing: 0) {
                            if m == 0 { Text("Now").font(.callout.weight(.semibold)) } else {
                                Text(verbatim: "−\(m)").font(.title3.bold()).monospacedDigit()
                                Text(verbatim: "min").font(.caption2)
                            }
                        }
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(Color.accentColor.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(m == 0 ? Text("Now") : Text("\(m) minutes ago"))
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)      // five buttons in one row
            if let start = payload.startedAt {
                DatePicker("Started at", selection: Binding(get: { start }, set: { payload.startedAt = $0 }), in: ...(payload.stoppedAt ?? .now))
                    .font(.callout)
            }
        }
        .bedsideCard()
    }

    private var weightCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            NumberBoxRow(label: "Weight", unit: "kg", value: $payload.weight, field: Field.weight, focus: $focus)
            if focus == nil && payload.isWeightUnusable {
                Label("Doses for adults of 40–250 kg only.", systemImage: "exclamationmark.triangle.fill")
                    .font(.callout).foregroundStyle(.orange)
            }
        }
        .bedsideCard()
    }

    private var adviceCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            CardHeader(title: page.title, systemImage: page.systemImage, subtitle: page.window, tint: page.tint)
            Text(verbatim: page.advice).font(.callout).fixedSize(horizontal: false, vertical: true)
            if page == .third && payload.isRefractory {
                Label("Two drugs given: refractory status if the seizure continues.", systemImage: "exclamationmark.triangle.fill")
                    .font(.callout.weight(.semibold)).foregroundStyle(.red)
            }
        }
        .bedsideCard(tint: page.tint)
    }

    private var stoppedCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            CardHeader(title: String(localized: "Seizure stopped"), systemImage: "checkmark.circle.fill", tint: .green)
            Text(verbatim: Seizure.afterStop).font(.callout).fixedSize(horizontal: false, vertical: true)
        }
        .bedsideCard(tint: .green)
    }

    private var checksCard: some View {
        VStack(spacing: 8) {
            ForEach(Seizure.Check.allCases) { c in
                let on = payload.checks.contains(c)
                Button { if on { payload.checks.remove(c) } else { payload.checks.insert(c) } } label: {
                    HStack(spacing: 12) {
                        IconBadge(systemImage: c.systemImage, tint: on ? .green : .accentColor)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: c.title).font(.callout.weight(.semibold))
                            Text(verbatim: c.detail).font(.caption).foregroundStyle(.secondary)
                        }
                        .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                        Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.title2)
                            .foregroundStyle(on ? Color.green : Color.secondary)
                    }
                    .contentShape(Rectangle())
                    .bedsideCard(tint: on ? .green : nil)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: payload.checks)
    }

    @ViewBuilder private var drugCards: some View {
        let drugs = Seizure.drugs(page)
        ForEach(drugs.filter { !$0.isAlternative }) { drugCard($0) }
        let others = drugs.filter(\.isAlternative)
        if !others.isEmpty {
            Button { withAnimation(.snappy) { showAlternatives.toggle() } } label: {
                HStack(spacing: 12) {
                    IconBadge(systemImage: "ellipsis")
                    Text("Alternatives").font(.headline)
                    Spacer(minLength: 0)
                    Text(verbatim: "\(others.count)").font(.headline).monospacedDigit().foregroundStyle(.secondary)
                    Image(systemName: "chevron.down").rotationEffect(.degrees(showAlternatives ? 180 : 0)).foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(showAlternatives ? Text("Open") : Text("Closed"))
            .bedsideCard()
            if showAlternatives { ForEach(others) { drugCard($0) } }
        }
    }

    private func drugCard(_ d: Seizure.Drug) -> some View {
        let given = payload.doses(d.id)
        let amount = d.amountText(weight: payload.weight)
        return VStack(alignment: .leading, spacing: 10) {
            CardHeader(title: d.name, systemImage: d.phase == .third ? "ivfluid.bag.fill" : "syringe.fill", subtitle: d.route, tint: given.isEmpty ? .accentColor : .green)
            Text(verbatim: amount ?? d.rule).font(amount == nil ? .title3.bold() : .system(.largeTitle, design: .rounded).bold())
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.6).contentTransition(.numericText())
            Text(verbatim: amount == nil ? d.rate : "\(d.rule) · \(d.rate)").font(.callout).fixedSize(horizontal: false, vertical: true)
            if let rule = d.infusionRule {
                Divider()
                Label("Infusion", systemImage: "drop.fill").font(.callout.weight(.semibold))
                if let perHour = d.infusionText(weight: payload.weight) {
                    Text(verbatim: perHour).font(.title2.bold()).monospacedDigit()
                    Text(verbatim: rule).font(.callout)
                } else {
                    Text(verbatim: rule).font(.title3.bold()).monospacedDigit()
                }
            }
            ForEach(d.cautions, id: \.self) { c in
                Label(c, systemImage: "exclamationmark.triangle.fill").font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if payload.canRecord(d) {
                Button { payload.given.append(.init(drug: d.id, at: .now, amount: amount ?? d.rule)) } label: {
                    Label { given.isEmpty ? Text("Given now") : Text("Second dose now") } icon: { Image(systemName: "checkmark") }
                        .font(.headline).frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(OnFill(.accentColor)).background(Color.accentColor, in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            }
            ForEach(given) { g in
                Label { Text("Given at \(g.at.formatted(date: .omitted, time: .shortened))") } icon: { Image(systemName: "checkmark.circle.fill") }
                    .font(.callout.weight(.semibold)).foregroundStyle(.green)
            }
        }
        .bedsideCard(tint: given.isEmpty ? nil : .green)
        .sensoryFeedback(.success, trigger: given.count)
    }

    private var infusionCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            CardHeader(title: String(localized: "During the infusion"), systemImage: "waveform.path.ecg")
            ForEach(Array(Seizure.infusionSteps.enumerated()), id: \.offset) { i, s in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(verbatim: "\(i + 1).").font(.callout.bold()).monospacedDigit().foregroundStyle(.secondary)
                    Text(verbatim: s).font(.callout).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .bedsideCard()
    }

    private var logCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            CardHeader(title: String(localized: "Drugs given"), systemImage: "list.clipboard.fill")
            ForEach(payload.given) { g in
                HStack {
                    Text(verbatim: g.at.formatted(date: .omitted, time: .shortened)).monospacedDigit().foregroundStyle(.secondary)
                    Text(verbatim: [Seizure.drug(g.drug)?.name, Seizure.drug(g.drug)?.route, g.amount].compactMap { $0 }.joined(separator: " ")).fontWeight(.semibold)
                    Spacer(minLength: 0)
                    Button { payload.given.removeAll { $0.id == g.id } } label: {
                        Image(systemName: "xmark.circle.fill").font(.title3).foregroundStyle(.secondary).frame(width: 44, height: 36)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Remove"))
                }
                .font(.callout)
            }
        }
        .bedsideCard()
    }
}

extension Seizure.Phase {
    var tint: Color {
        switch self {
        case .checks: return .teal
        case .first: return .orange
        case .second: return .red
        case .third: return .purple
        }
    }
    var systemImage: String {
        switch self {
        case .checks: return "checklist"
        case .first: return "1.circle.fill"
        case .second: return "2.circle.fill"
        case .third: return "3.circle.fill"
        }
    }
}

extension Seizure.Check {
    var systemImage: String {
        switch self {
        case .airway: return "lungs.fill"
        case .monitor: return "waveform.path.ecg"
        case .glucose: return "drop.fill"
        case .access: return "syringe.fill"
        case .bloods: return "testtube.2"
        case .cause: return "magnifyingglass"
        }
    }
}

// MARK: - 2HELPS2B

struct TwoHelps2BView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""
    @State private var payload = TwoHelps2BPayload()

    var body: some View {
        VStack(spacing: 0) {
            result
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text("What does the first hour of EEG show?").font(.headline)
                    ForEach(TwoHelps2B.Item.allCases) { tile($0) }
                    noneTile
                    riskChart
                    ExaminerInline()
                    PrimaryButton(title: "Save", systemImage: "square.and.arrow.down.fill", action: save).disabled(payload.score == nil)
                    ReferenceLine(ids: TwoHelps2B.guide.referenceIDs)
                }
                .padding()
            }
        }
        .oledBackground()
        .animation(.snappy, value: payload)
        .sensoryFeedback(.selection, trigger: payload)
        .navigationTitle(Text(verbatim: "2HELPS2B"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                InfoButton(title: "2HELPS2B", guide: TwoHelps2B.guide, howTitle: "How to use it", howIcon: "hand.tap", label: "How to use it")
            }
        }
    }

    private func save() {
        LocalStore.save(payload, module: .twoHelps2b, summary: payload.summary, examiner: examiner, patient: patient, context: context)
        dismiss()
    }

    private var result: some View {
        HStack(spacing: 14) {
            if let s = payload.score {
                let risk = TwoHelps2B.risk(s)
                Text(verbatim: "\(s)").font(.system(size: 44, weight: .bold, design: .rounded)).monospacedDigit().contentTransition(.numericText())
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: "\(risk.title) · \(TwoHelps2B.percentText(s))").font(.title3.bold())
                    Label(risk.monitoring, systemImage: "clock.fill").font(.callout.weight(.semibold))
                }
                Spacer(minLength: 0)
            } else {
                Label("Tap what is present on the EEG", systemImage: "hand.tap.fill").font(.callout.weight(.semibold))
                Spacer(minLength: 0)
            }
        }
        .lineLimit(2).minimumScaleFactor(0.7)
        .padding(.horizontal, 14).frame(minHeight: 64)
        .foregroundStyle(OnFill(payload.score.map { TwoHelps2B.risk($0).tint }))
        .background(payload.score.map { TwoHelps2B.risk($0).tint } ?? Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: Bedside.corner))
        .padding(.horizontal).padding(.vertical, 8)
        .background(BarSurface())
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .combine)
    }

    private func tile(_ item: TwoHelps2B.Item) -> some View {
        let on = payload.items.contains(item)
        let available = payload.isAvailable(item)
        return Button { payload.toggle(item) } label: {
            HStack(spacing: 12) {
                Text(verbatim: item.letter).font(.title3.bold())
                    .frame(width: 48, height: 48)
                    .foregroundStyle(OnFill(on ? .orange : .accentColor))
                    .background(on ? Color.orange : Color.accentColor, in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: item.title).font(.callout.weight(.semibold))
                    Text(verbatim: item.detail).font(.caption).foregroundStyle(.secondary)
                    if !available { Text("Only with LPD, BIPD or LRDA").font(.caption.weight(.semibold)) }
                }
                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Text(verbatim: "+\(item.points)").font(.headline).monospacedDigit().foregroundStyle(.secondary)
                Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.title2).foregroundStyle(on ? Color.orange : Color.secondary)
            }
            .contentShape(Rectangle())
            .bedsideCard(tint: on ? .orange : nil)
        }
        .buttonStyle(.plain)
        .disabled(!available).opacity(available ? 1 : 0.45)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)      // larger text would break inside the words
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private var noneTile: some View {
        let on = payload.noneConfirmed
        return Button { payload.toggleNone() } label: {
            HStack(spacing: 12) {
                Text(verbatim: "0").font(.title3.bold()).frame(width: 48, height: 48)
                    .foregroundStyle(OnFill(on ? .green : .accentColor))
                    .background(on ? Color.green : Color.accentColor, in: RoundedRectangle(cornerRadius: 12))
                Text("None of these").font(.callout.weight(.semibold))
                Spacer(minLength: 0)
                Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.title2).foregroundStyle(on ? Color.green : Color.secondary)
            }
            .contentShape(Rectangle())
            .bedsideCard(tint: on ? .green : nil)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    /// Risk of seizures for each score; the current one is filled.
    private var riskChart: some View {
        VStack(alignment: .leading, spacing: 10) {
            CardHeader(title: String(localized: "Risk of seizures by score"), systemImage: "chart.bar.fill")
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(0..<7, id: \.self) { s in
                    let on = payload.score.map { min($0, 6) } == s
                    VStack(spacing: 4) {
                        Text(verbatim: TwoHelps2B.percentText(s)).font(.system(size: 11, weight: on ? .bold : .regular)).monospacedDigit()
                            .lineLimit(1).minimumScaleFactor(0.6)
                        RoundedRectangle(cornerRadius: 4).fill(TwoHelps2B.risk(s).tint.opacity(on ? 1 : 0.35))
                            .frame(height: CGFloat(TwoHelps2B.percent(s)) * 0.9)
                        Text(verbatim: s == 6 ? "6–7" : "\(s)").font(.callout.weight(on ? .bold : .regular)).monospacedDigit()
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .combine)
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.large)
        }
        .bedsideCard()
    }
}

extension TwoHelps2B.Risk {
    var tint: Color {
        switch self {
        case .low: return .green
        case .medium: return .orange
        case .high: return .red
        }
    }
}

// MARK: - Continuous EEG

/// Where to put the electrodes: one measured line at a time on a simplified head.
struct CEEGView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""
    @State private var payload = CEEGPayload()
    @State private var step = CEEG.Step.midline
    @State private var selected: CEEG.Electrode?
    @FocusState private var focus: CEEG.Step?

    private var steps: [CEEG.Step] { payload.montage.steps }

    var body: some View {
        VStack(spacing: 0) {
            strip
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Picker("Electrodes", selection: $payload.montage) {
                        ForEach(CEEG.Montage.allCases) { Text(verbatim: "\($0.title) · \($0.electrodes.count)").tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Text(verbatim: payload.montage.note).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    ElectrodeMap(montage: payload.montage, step: step, selected: $selected)
                        .frame(maxWidth: 440).frame(maxWidth: .infinity)
                    if let selected { electrodeCard(selected) }
                    stepCard
                    if step == .finish { finishCards }
                    ReferenceLine(ids: CEEG.guide.referenceIDs)
                }
                .padding()
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if focus == nil {
                StepBar(isLast: step == .finish, nextTitle: nextTitle,
                        back: neighbour(step, in: steps, -1).map { s in { go(s) } },
                        next: { if let s = neighbour(step, in: steps, 1) { go(s) } else { save() } })
            }
        }
        .oledBackground()
        .sensoryFeedback(.selection, trigger: selected)
        .onChange(of: payload.montage) { _, new in
            if !new.steps.contains(step) { step = .circumference }
            if let s = selected, !new.electrodes.contains(s) { selected = nil }
        }
        .navigationTitle("Continuous EEG")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                InfoButton(title: String(localized: "Continuous EEG"), guide: CEEG.guide, howTitle: "How to place the electrodes",
                           howIcon: "hand.point.up.left", numbered: false, criteriaTitle: "When and for how long", label: "How to place the electrodes")
            }
            ToolbarItem(placement: .confirmationAction) { Button("Save", action: save) }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focus = nil }
            }
        }
    }

    private var nextTitle: Text {
        guard let s = neighbour(step, in: steps, 1) else { return Text("Save and finish") }
        return Text("Next: \(s.title)")
    }
    private func go(_ s: CEEG.Step) {
        focus = nil
        selected = nil
        withAnimation(.snappy) { step = s }
    }
    private func save() {
        LocalStore.save(payload, module: .ceeg, summary: payload.summary, examiner: examiner, patient: patient, context: context)
        dismiss()
    }

    private var strip: some View {
        HStack(spacing: 6) {
            ForEach(Array(steps.enumerated()), id: \.element) { i, s in
                Button { go(s) } label: {
                    VStack(spacing: 2) {
                        Text(verbatim: s.title).font(.caption2.weight(.semibold))
                        HStack(spacing: 4) {
                            Image(systemName: s.systemImage).font(.callout.weight(.semibold))
                            Text(verbatim: "\(i + 1)").font(.headline).monospacedDigit()
                        }
                    }
                    .lineLimit(1).minimumScaleFactor(0.55)
                    .padding(.horizontal, 3)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .foregroundStyle(OnFill(step == s ? .accentColor : nil, otherwise: .secondary))
                    .background(step == s ? Color.accentColor : Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(step == s ? .isSelected : [])
                .accessibilityRemoveTraits(step == s ? [] : .isSelected)
            }
        }
        .padding(.horizontal).padding(.vertical, 8)
        .background(BarSurface())
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .sensoryFeedback(.selection, trigger: step)
    }

    private func electrodeCard(_ e: CEEG.Electrode) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                Text(verbatim: e.rawValue).font(.headline).frame(width: 48, height: 44)
                    .foregroundStyle(OnFill(.orange)).background(Color.orange, in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: [e.region, e.side?.title ?? String(localized: "Midline")].joined(separator: " · ")).font(.callout.weight(.semibold))
                    if let old = e.oldName { Text("Old name: \(old)").font(.caption).foregroundStyle(.secondary) }
                }
            }
            Text(verbatim: e.place).font(.callout).fixedSize(horizontal: false, vertical: true)
        }
        .bedsideCard(tint: .orange)
    }

    private var stepCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            CardHeader(title: step.title, systemImage: step.systemImage)
            Text(verbatim: step.instruction).font(.callout).fixedSize(horizontal: false, vertical: true)
            if step.plausible != nil {
                NumberBoxRow(label: "Total length", unit: "cm", value: $payload[step], field: step, focus: $focus)
                    .id(step)       // each line has its own box
                if focus == nil && payload.isImplausible(step) {
                    Label("Check the values: they are outside the plausible range.", systemImage: "exclamationmark.triangle.fill")
                        .font(.callout).foregroundStyle(.orange)
                }
                markTable
            }
        }
        .bedsideCard()
    }

    /// Where each point falls along the tape: percent, and cm once the length is typed.
    private var markTable: some View {
        VStack(spacing: 6) {
            ForEach(CEEG.marks(step)) { m in
                HStack {
                    Text(verbatim: m.name).font(.callout.weight(.semibold))
                    Spacer(minLength: 8)
                    Text(verbatim: "\(m.percent)%").font(.callout).monospacedDigit().foregroundStyle(.secondary)
                    Group {
                        if let d = payload.distance(m, step) {
                            Text(verbatim: "\(d.formatted(.number.precision(.fractionLength(1)))) cm").fontWeight(.bold)
                        } else {
                            Text(verbatim: "– cm").foregroundStyle(.secondary)
                        }
                    }
                    .font(.callout).monospacedDigit().frame(minWidth: 76, alignment: .trailing)
                }
                .padding(.horizontal, 10).frame(minHeight: 32)
                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 8))
                .accessibilityElement(children: .combine)
            }
            if step == .circumference {
                Text("From Fpz, the same distance on both sides.").font(.caption).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else if step == .midline {
                Text("From the nasion. Fpz and Oz are only marks on the skin.").font(.caption).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Text("From the left ear.").font(.caption).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var finishCards: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                CardHeader(title: String(localized: "Before recording"), systemImage: "checklist")
                ForEach(CEEG.checks, id: \.self) { c in
                    Label(c, systemImage: "checkmark.circle").font(.callout).fixedSize(horizontal: false, vertical: true)
                }
            }
            .bedsideCard()
            TextField("Moved electrodes, skull defects, notes", text: $payload.notes, axis: .vertical).textFieldStyle(.roundedBorder)
            ExaminerInline()
        }
    }
}

extension CEEG.Step {
    var systemImage: String {
        switch self {
        case .midline: return "arrow.up.and.down"
        case .earToEar: return "arrow.left.and.right"
        case .circumference: return "circle.dashed"
        case .between: return "plus.circle"
        case .finish: return "checkmark.seal"
        }
    }
}

/// Head seen from above, nose at the top and the patient's left on the left, as on every EEG diagram.
struct ElectrodeMap: View {
    let montage: CEEG.Montage
    let step: CEEG.Step
    @Binding var selected: CEEG.Electrode?

    private static let size = CGSize(width: 100, height: 116)
    private static let radius = CGSize(width: 41, height: 48)

    private func point(_ x: Double, _ y: Double, _ k: CGFloat) -> CGPoint {
        CGPoint(x: (50 + x * Self.radius.width) * k, y: (59 - y * Self.radius.height) * k)
    }

    var body: some View {
        GeometryReader { geo in
            let k = geo.size.width / Self.size.width
            ZStack {
                head(k)
                line(k)
                landmarks(k)
                ForEach(montage.electrodes) { dot($0, k) }
                if step == .finish { reference(k) }
            }
        }
        .aspectRatio(Self.size.width / Self.size.height, contentMode: .fit)
        .animation(.snappy, value: step)
        .animation(.snappy, value: montage)
        .dynamicTypeSize(...DynamicTypeSize.large)       // the drawing does not grow with the text; the cards below do
    }

    private func head(_ k: CGFloat) -> some View {
        ZStack {
            Path { p in
                p.move(to: CGPoint(x: 44 * k, y: 12.5 * k))
                p.addQuadCurve(to: CGPoint(x: 56 * k, y: 12.5 * k), control: CGPoint(x: 50 * k, y: 1 * k))
            }
            .fill(Color(.secondarySystemBackground))
            .stroke(Color.secondary.opacity(0.5), lineWidth: 2)
            ForEach([-1.0, 1.0], id: \.self) { x in
                Ellipse().fill(Color(.secondarySystemBackground)).stroke(Color.secondary.opacity(0.5), lineWidth: 2)
                    .frame(width: 7 * k, height: 15 * k).position(x: (50 + x * 42.5) * k, y: 60 * k)
            }
            Ellipse().fill(Color(.secondarySystemBackground)).stroke(Color.secondary.opacity(0.5), lineWidth: 2)
                .frame(width: 2 * Self.radius.width * k, height: 2 * Self.radius.height * k).position(point(0, 0, k))
            Text("L").position(x: 6 * k, y: 12 * k)
            Text("R").position(x: 94 * k, y: 12 * k)
        }
        .font(.headline).foregroundStyle(.secondary)
        .accessibilityHidden(true)
    }

    /// The line measured in this step.
    private func line(_ k: CGFloat) -> some View {
        Path { p in
            switch step {
            case .midline:
                p.move(to: point(0, 1, k)); p.addLine(to: point(0, -1, k))
            case .earToEar:
                p.move(to: point(-1, 0, k)); p.addLine(to: point(1, 0, k))
            case .circumference:
                let a = point(-0.8, 0.8, k), b = point(0.8, -0.8, k)
                p.addEllipse(in: CGRect(x: a.x, y: a.y, width: b.x - a.x, height: b.y - a.y))
            case .between:
                for (from, to) in [(CEEG.Electrode.fp1, CEEG.Electrode.c3), (.c3, .o1), (.fp2, .c4), (.c4, .o2)] {
                    p.move(to: point(from.position.x, from.position.y, k)); p.addLine(to: point(to.position.x, to.position.y, k))
                }
            case .finish: break
            }
        }
        .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 1.2 * k, lineCap: .round, dash: [3 * k, 2.4 * k]))
        .accessibilityHidden(true)
    }

    /// Start and end of the tape, and the two skin marks without an electrode.
    @ViewBuilder private func landmarks(_ k: CGFloat) -> some View {
        ZStack {
            if step == .midline || step == .circumference {
                ForEach([0.8, -0.8], id: \.self) { y in
                    Circle().fill(Color.accentColor).frame(width: 3 * k, height: 3 * k).position(point(0, y, k))
                    Text(verbatim: y > 0 ? "Fpz" : "Oz")
                        .padding(.horizontal, 0.6 * k).background(Color(.secondarySystemBackground))      // hides the line behind the name
                        .position(x: 50 * k, y: point(0, y, k).y + (y > 0 ? 4 : -4) * k)
                }
            }
            if step == .midline {
                end(point(0, 1, k), k); end(point(0, -1, k), k)
                Text("Nasion").position(x: 66 * k, y: 7 * k)
                Text("Inion").position(x: 50 * k, y: 112.5 * k)
            }
            if step == .earToEar { end(point(-1, 0, k), k); end(point(1, 0, k), k) }
        }
        .font(.system(size: 3.5 * k, weight: .bold)).foregroundStyle(Color.accentColor)
        .accessibilityHidden(true)
    }
    private func end(_ at: CGPoint, _ k: CGFloat) -> some View {
        Circle().fill(Color.accentColor).overlay(Circle().stroke(.white, lineWidth: 1.5)).frame(width: 4.5 * k, height: 4.5 * k).position(at)
    }

    private func reference(_ k: CGFloat) -> some View {
        ZStack {
            Circle().fill(Color.purple).frame(width: 6.4 * k, height: 6.4 * k)
            Text(verbatim: "Ref").font(.system(size: 2.8 * k, weight: .bold)).foregroundStyle(.white)
        }
        .position(point(0, -0.2, k))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Reference, between Cz and Pz"))
    }

    /// Blue = placed in this step, green = already placed, grey = later.
    private func dot(_ e: CEEG.Electrode, _ k: CGFloat) -> some View {
        let order = CEEG.Step.allCases
        let mine = order.firstIndex(of: e.step) ?? 0, now = order.firstIndex(of: step) ?? 0
        let isSelected = selected == e
        let fill: Color? = isSelected ? .orange : mine == now ? .accentColor : mine < now ? .green : nil
        return Button { selected = isSelected ? nil : e } label: {
            Text(verbatim: e.rawValue).font(.system(size: 3.9 * k, weight: .bold)).fixedSize()
                .frame(width: 10.6 * k, height: 10.6 * k)
                .foregroundStyle(OnFill(fill, otherwise: .secondary))
                .background(fill ?? Color(.tertiarySystemBackground), in: Circle())
                .overlay(Circle().stroke(fill == nil ? Color.secondary.opacity(0.5) : .white, lineWidth: 1.5))
                .contentShape(Circle().inset(by: -1 * k))
        }
        .buttonStyle(.plain)
        .position(point(e.position.x, e.position.y, k))
        .accessibilityLabel(Text(verbatim: "\(e.rawValue), \(e.region)"))
        .accessibilityHint(Text(verbatim: e.place))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
