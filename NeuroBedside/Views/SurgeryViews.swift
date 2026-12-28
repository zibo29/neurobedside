import SwiftUI
import SwiftData
import NeuroCore

/// Anticoagulants and antiplatelets before neurosurgery: choose urgent or elective, tap the drugs, read the steps.
struct AntithromboticsView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage("lastExaminer") private var examiner = ""
    @State private var payload = AntithromboticsPayload()
    @State private var showRestart = false
    private enum Field { case weight, inr, heparin, lmwh }
    @FocusState private var focus: Field?

    private var urgent: Bool { payload.setting == .urgent }

    var body: some View {
        VStack(spacing: 0) {
            strip
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if urgent {
                        Label("Reverse while the theatre is being prepared.", systemImage: "clock.badge.exclamationmark.fill")
                            .font(.callout.weight(.semibold)).foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    ForEach(Antithrombotics.Group.allCases) { group($0) }
                    if !payload.shown.isEmpty { patientCard }
                    if urgent {
                        ForEach(Antithrombotics.urgentCards(payload)) { urgentCard($0) }
                    } else {
                        ForEach(payload.shown) { electiveCard($0) }
                    }
                    if urgent { restartCard }
                    TextField("Notes", text: $payload.notes, axis: .vertical).textFieldStyle(.roundedBorder)
                    ExaminerInline()
                    PrimaryButton(title: "Save", systemImage: "square.and.arrow.down.fill", action: save).disabled(payload.shown.isEmpty)
                    ReferenceLine(ids: urgent ? ["nicuCoagulation2025", "greenberg2022", "rossaint2023", "frontera2016", "vallejo2026", "godier2019", "prabhakaran2026", "barra2020"] : ["nicuCoagulation2025", "iaquaniello2026", "douketis2022", "vivas2026"])
                }
                .padding()
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .oledBackground()
        .animation(.snappy, value: payload.drugs)
        .animation(.snappy, value: payload.setting)
        .sensoryFeedback(.selection, trigger: payload.drugs)
        .navigationTitle("Surgery")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                InfoButton(title: String(localized: "Surgery"), guide: Antithrombotics.guide, howTitle: "How to use it", howIcon: "hand.tap",
                           criteriaTitle: "Definitions", label: "How to use it")
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focus = nil }
            }
        }
    }

    private func save() {
        LocalStore.save(payload, module: .antithrombotics, summary: payload.summary, examiner: examiner, patient: patient, context: context)
        dismiss()
    }

    private var strip: some View {
        Picker("Type of surgery", selection: $payload.setting) {
            ForEach(Antithrombotics.Setting.allCases) { Text(verbatim: $0.title).tag($0) }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal).padding(.vertical, 10)
        .background(BarSurface())
    }

    // MARK: Drugs

    @ViewBuilder private func group(_ g: Antithrombotics.Group) -> some View {
        let drugs = payload.available.filter { $0.group == g }
        if !drugs.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: g.title).font(.headline)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: typeSize.isAccessibilitySize ? 1 : 2), spacing: 8) {
                    ForEach(drugs) { drugTile($0) }
                }
            }
        }
    }

    private func drugTile(_ d: Antithrombotics.Drug) -> some View {
        let on = payload.drugs.contains(d)
        return Button { focus = nil; payload.toggle(d) } label: {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: d.title).font(.callout.weight(.semibold))
                    if let e = d.examples { Text(verbatim: e).font(.caption2) }
                }
                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: on ? "checkmark.circle.fill" : "circle")
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 56, maxHeight: .infinity)
            .foregroundStyle(OnFill(on ? .orange : nil))
            .background(on ? Color.orange : Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: Bedside.corner))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    // MARK: Patient data

    @ViewBuilder private var patientCard: some View {
        let shown = payload.shown
        if urgent {
            VStack(alignment: .leading, spacing: 10) {
                NumberBoxRow(label: "Weight", unit: "kg", value: $payload.weight, field: Field.weight, focus: $focus)
                if focus != .weight && payload.weightIsImplausible { warning("Doses for adults of 40–250 kg only.") }
                if shown.contains(.vka) {
                    NumberBoxRow(label: "INR", unit: "", value: $payload.inr, field: Field.inr, focus: $focus)
                }
                if shown.contains(.heparin) {
                    NumberBoxRow(label: "Heparin in the last 2–3 h", unit: "IU", value: $payload.heparinUnits, field: Field.heparin, focus: $focus, wholeNumber: true)
                    if focus != .heparin && payload.heparinIsImplausible { warning("Check the values: they are outside the plausible range.") }
                }
                if shown.contains(.lmwh) {
                    NumberBoxRow(label: "Last LMWH dose", unit: "IU", value: $payload.lmwhUnits, field: Field.lmwh, focus: $focus, wholeNumber: true)
                    if focus != .lmwh && payload.lmwhIsImplausible { warning("Check the values: they are outside the plausible range.") }
                    Picker("Time since the last dose", selection: $payload.lmwhTime) {
                        ForEach(Antithrombotics.LMWHTime.allCases) { Text(verbatim: $0.title).tag(Optional($0)) }
                    }
                    .pickerStyle(.segmented)
                }
            }
            .bedsideCard()
        } else if shown.contains(.dabigatran) || shown.contains(.xaInhibitor) {
            QuestionCard(title: "Creatinine clearance below 50 mL/min?", systemImage: "drop.triangle.fill", value: $payload.reducedRenalFunction, yesIsGood: false)
        }
    }

    private func warning(_ t: LocalizedStringKey) -> some View {
        Label(t, systemImage: "exclamationmark.triangle.fill").font(.callout).foregroundStyle(.orange)
    }

    // MARK: Cards

    private func urgentCard(_ card: Antithrombotics.UrgentCard) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: card.title).font(.title3.bold())
                if let s = card.subtitle { Text(verbatim: s).font(.callout).foregroundStyle(.secondary) }
            }
            ForEach(card.steps) { step($0) }
        }
        .bedsideCard(tint: .orange)
    }

    private func step(_ s: Antithrombotics.Step) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: s.kind.systemImage).font(.title3).foregroundStyle(s.kind.tint).frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: s.title).font(.callout.weight(.semibold))
                if let a = s.amount {
                    Text(verbatim: a).font(s.kind == .give ? .title2.bold() : .headline).monospacedDigit()
                        .foregroundStyle(s.kind == .give ? Color.accentColor : Color.primary)
                }
                if let detail = s.detail { Text(verbatim: detail).font(.caption).foregroundStyle(.secondary) }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private func electiveCard(_ d: Antithrombotics.Drug) -> some View {
        if let i = Antithrombotics.elective(d, reducedRenalFunction: payload.reducedRenalFunction) {
            VStack(alignment: .leading, spacing: 12) {
                Text(verbatim: d.title).font(.title3.bold())
                interval("Stop", i.stop, "stop.circle.fill", .red)
                interval("Restart", i.restart, "play.circle.fill", .green)
                ForEach(i.notes, id: \.self) { Text(verbatim: $0).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
            }
            .bedsideCard(tint: .orange)
        }
    }

    private func interval(_ title: LocalizedStringKey, _ text: String, _ icon: String, _ tint: Color) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).font(.title3).foregroundStyle(tint).frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.caption).foregroundStyle(.secondary)
                Text(verbatim: text).font(.headline)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }

    private var restartCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button { withAnimation(.snappy) { showRestart.toggle() } } label: {
                HStack(spacing: 12) {
                    IconBadge(systemImage: "arrow.counterclockwise")
                    Text("Restarting the drugs after a haemorrhage").font(.callout.weight(.semibold)).multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down").rotationEffect(.degrees(showRestart ? 180 : 0)).foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(showRestart ? Text("Open") : Text("Closed"))
            if showRestart {
                ForEach(Antithrombotics.restartAfterHaemorrhage, id: \.title) { r in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: r.title).font(.caption).foregroundStyle(.secondary)
                        Text(verbatim: r.interval).font(.headline)
                    }
                }
                Text("Always agree on it with the neurosurgeon.").font(.caption).foregroundStyle(.secondary)
                ReferenceLine(ids: ["nicuCoagulation2025"])
            }
        }
        .bedsideCard()
    }
}

extension Antithrombotics.Step.Kind {
    var systemImage: String {
        switch self {
        case .give: return "syringe.fill"
        case .check: return "testtube.2"
        case .avoid: return "nosign"
        case .note: return "info.circle.fill"
        }
    }
    var tint: Color {
        switch self {
        case .give: return .accentColor
        case .check: return .purple
        case .avoid: return .red
        case .note: return .secondary
        }
    }
}
