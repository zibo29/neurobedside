import SwiftUI
import SwiftData
import NeuroCore

// MARK: - Shared controls

/// Two big buttons for a yes/no answer that starts empty. `yesIsGood` colours the answer that satisfies the criterion green.
struct YesNoButtons: View {
    @Binding var value: Bool?
    var yes: LocalizedStringKey = "Yes"
    var no: LocalizedStringKey = "No"
    var yesIsGood = true
    var body: some View {
        HStack(spacing: 8) {
            button(yes, true)
            button(no, false)
        }
        .sensoryFeedback(.selection, trigger: value)
    }
    private func button(_ title: LocalizedStringKey, _ v: Bool) -> some View {
        let good = v == yesIsGood
        let tint: Color = good ? .green : .red
        let on = value == v
        return Button { value = on ? nil : v } label: {
            HStack(spacing: 6) {
                if on { Image(systemName: good ? "checkmark.circle.fill" : "exclamationmark.circle.fill") }
                Text(title)
            }
            .font(.callout.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(OnFill(on ? tint : nil))
            .background(on ? tint : Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

extension View {
    /// Rounded card used on the new sections, like the post-anoxic page. A tint marks an answered card.
    func bedsideCard(tint: Color? = nil) -> some View {
        padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(tint?.opacity(0.12) ?? Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: Bedside.corner))
            .overlay(RoundedRectangle(cornerRadius: Bedside.corner).stroke(tint?.opacity(0.6) ?? .clear, lineWidth: 1.5))
    }
}

/// Coloured square with a pictogram, as on the guided scales.
struct IconBadge: View {
    let systemImage: String
    var tint: Color = .accentColor
    var body: some View {
        Image(systemName: systemImage).font(.title3)
            .foregroundStyle(OnFill(tint))
            .frame(width: 44, height: 44)
            .background(tint, in: RoundedRectangle(cornerRadius: 12))
            .accessibilityHidden(true)       // decorative: the text beside it says the same
    }
}

/// On/off row as a tappable tile.
private struct FlagTile: View {
    let title: LocalizedStringKey
    let systemImage: String
    @Binding var on: Bool
    var body: some View {
        Button { on.toggle() } label: {
            HStack(spacing: 12) {
                Image(systemName: systemImage).font(.title3).frame(width: 30)
                Text(title).font(.callout.weight(.semibold)).multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.title3)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: Bedside.tapHeight)
            .foregroundStyle(OnFill(on ? .orange : nil))
            .background(on ? Color.orange : Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: Bedside.corner))
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: on)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// A question with yes/no buttons on a card that takes the colour of the answer.
struct QuestionCard: View {
    let title: LocalizedStringKey
    let systemImage: String
    @Binding var value: Bool?
    var yesIsGood = true
    /// Optional "i" button at the end of the title row.
    var info: InfoButton? = nil
    var body: some View {
        let tint: Color? = value.map { $0 == yesIsGood ? .green : .red }
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                IconBadge(systemImage: systemImage, tint: tint ?? .accentColor)
                Text(title).font(.callout.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                if let info { Spacer(minLength: 0); info.frame(minWidth: 44, minHeight: 44) }
            }
            YesNoButtons(value: $value, yesIsGood: yesIsGood)
        }
        .bedsideCard(tint: tint)
    }
}

/// One criterion: pictogram, short title, details behind (i), two answer buttons. The card takes the colour of the answer.
private struct CheckCard: View {
    let check: BrainDeath.Check
    let yes: LocalizedStringKey
    let no: LocalizedStringKey
    @Binding var value: Bool?
    /// Reflexes only: "Not testable" (nil = option not offered).
    var notTestable: Binding<Bool>? = nil
    @State private var showDetail = false
    private var tint: Color? {
        if notTestable?.wrappedValue == true { return .orange }
        return value.map { $0 ? .green : .red }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                IconBadge(systemImage: check.systemImage, tint: tint ?? .accentColor)
                Text(check.title).font(.callout.weight(.semibold)).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Button { withAnimation { showDetail.toggle() } } label: {
                    Image(systemName: showDetail ? "info.circle.fill" : "info.circle").font(.title3).frame(width: 36, height: 36)
                }
                .accessibilityLabel(Text("Details"))
            }
            if showDetail { Text(check.detail).font(.caption).foregroundStyle(.secondary) }
            if let notTestable, notTestable.wrappedValue {
                Button { notTestable.wrappedValue = false } label: {
                    Label("Not testable → instrumental test required", systemImage: "questionmark.circle.fill")
                        .font(.callout.weight(.semibold)).padding(.vertical, 6).frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(OnFill(.orange)).background(Color.orange, in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            } else {
                YesNoButtons(value: $value, yes: yes, no: no)
                if let notTestable {
                    Button { notTestable.wrappedValue = true; value = nil } label: {
                        Label("Not testable", systemImage: "questionmark.circle").font(.caption.weight(.semibold)).frame(minHeight: 28)
                    }
                }
            }
        }
        .bedsideCard(tint: tint)
    }
}

// MARK: - Modified Fisher

/// Our own schematic axial CT slice (not a real scan), blood in red.
/// `.cisterns`: suprasellar star, Sylvian and interhemispheric fissures. `.ventricles`: both lateral ventricles, with blood in one of them (any ventricle counts).
private struct CTSlice: View {
    enum Level { case cisterns(ModifiedFisher.SAH), ventricles(blood: Bool) }
    let level: Level
    var body: some View {
        Canvas { ctx, size in
            let s = min(size.width, size.height) / 60
            ctx.translateBy(x: (size.width - 60 * s) / 2, y: (size.height - 60 * s) / 2)
            ctx.scaleBy(x: s, y: s)
            let brain = Path(ellipseIn: CGRect(x: 8, y: 3, width: 44, height: 54))
            ctx.fill(brain, with: .color(Color(white: 0.5)))
            var inside = ctx
            inside.clip(to: brain)
            switch level {
            case .cisterns(let sah): drawCisterns(inside, sah)
            case .ventricles(let blood): drawVentricles(inside, blood)
            }
            ctx.stroke(brain, with: .color(.white), lineWidth: 3)
        }
        .background(Color.black, in: RoundedRectangle(cornerRadius: 12))
        .accessibilityHidden(true)
    }

    private func drawCisterns(_ ctx: GraphicsContext, _ sah: ModifiedFisher.SAH) {
        // Centre of the star, and the fissures leaving its five points.
        let star = [CGPoint(x: 30, y: 23), CGPoint(x: 37, y: 28), CGPoint(x: 34.5, y: 36), CGPoint(x: 25.5, y: 36), CGPoint(x: 23, y: 28)]
        let ends = [CGPoint(x: 30, y: 4), CGPoint(x: 51, y: 20), CGPoint(x: 40, y: 45), CGPoint(x: 20, y: 45), CGPoint(x: 9, y: 20)]
        let centre = Path { p in p.addLines(star); p.closeSubpath() }
        let fissures = Path { p in for (a, b) in zip(star, ends) { p.move(to: a); p.addLine(to: b) } }
        let color: Color = sah == .none ? .black : .red
        ctx.stroke(fissures, with: .color(color), style: StrokeStyle(lineWidth: sah == .thick ? 5.5 : 1.6, lineCap: .round))
        ctx.fill(centre, with: .color(sah == .thick ? .red : .black))
        ctx.stroke(centre, with: .color(color), style: StrokeStyle(lineWidth: sah == .thick ? 5 : 1.6, lineJoin: .round))
    }

    private func drawVentricles(_ ctx: GraphicsContext, _ blood: Bool) {
        let falx = Path { p in
            p.move(to: CGPoint(x: 30, y: 4)); p.addLine(to: CGPoint(x: 30, y: 17))
            p.move(to: CGPoint(x: 30, y: 42)); p.addLine(to: CGPoint(x: 30, y: 56))
        }
        ctx.stroke(falx, with: .color(Color(white: 0.75)), lineWidth: 1)
        for m in [CGFloat(-1), 1] {
            let v = Path { p in
                p.move(to: CGPoint(x: 30 + m * 8, y: 16))
                p.addQuadCurve(to: CGPoint(x: 30 + m * 4, y: 29), control: CGPoint(x: 30 + m * 3, y: 21))
                p.addQuadCurve(to: CGPoint(x: 30 + m * 12, y: 43), control: CGPoint(x: 30 + m * 5, y: 38))
            }
            ctx.stroke(v, with: .color(blood && m < 0 ? .red : .black), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        }
    }
}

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
    private func color(_ s: ModifiedFisher.SAH) -> Color {
        switch s {
        case .none: return .green
        case .thin: return .orange
        case .thick: return .red
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SectionHeader(title: "Subarachnoid blood on the first CT", systemImage: "1.circle.fill")
                VStack(spacing: 10) { ForEach(ModifiedFisher.SAH.allCases) { sahTile($0) } }
                SectionHeader(title: "Blood in any ventricle (IVH)?", systemImage: "2.circle.fill")
                HStack(spacing: 10) {
                    ivhTile(false, "No", .green)
                    ivhTile(true, "Yes", .red)
                }
                result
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
                ReferenceLine(ids: ["frontera2006", "melinosky2021", "claassen2001", "fisher1980"])
            }
            .padding()
        }
        .oledBackground()
        .sensoryFeedback(.selection, trigger: payload)
        .animation(.snappy, value: payload)
        .navigationTitle("Modified Fisher")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showTable = true } label: { Image(systemName: "info.circle") }
                    .accessibilityLabel(Text("Grades"))
            }
        }
        .sheet(isPresented: $showTable) { table }
    }

    private func sahTile(_ s: ModifiedFisher.SAH) -> some View {
        let on = payload.sah == s
        return Button { payload.sah = on ? nil : s } label: {
            HStack(spacing: 12) {
                CTSlice(level: .cisterns(s)).frame(width: 64, height: 64)
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.label).font(.body.weight(.semibold))
                    Text(s.detail).font(.caption).opacity(0.85)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.title2)
            }
            .padding(10)
            .frame(maxWidth: .infinity)
            .foregroundStyle(OnFill(on ? color(s) : nil))
            .background(on ? color(s) : Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: Bedside.corner))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func ivhTile(_ v: Bool, _ title: LocalizedStringKey, _ tint: Color) -> some View {
        let on = payload.ivh == v
        return Button { payload.ivh = on ? nil : v } label: {
            VStack(spacing: 8) {
                CTSlice(level: .ventricles(blood: v)).frame(width: 64, height: 64)
                HStack(spacing: 6) {
                    if on { Image(systemName: "checkmark.circle.fill") }
                    Text(title)
                }
                .font(.body.weight(.semibold))
            }
            .padding(10)
            .frame(maxWidth: .infinity)
            .foregroundStyle(OnFill(on ? tint : nil))
            .background(on ? tint : Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: Bedside.corner))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    @ViewBuilder private var result: some View {
        if let g = payload.grade {
            VStack(alignment: .leading, spacing: 12) {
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
                HStack(spacing: 6) {
                    ForEach(0...4, id: \.self) { i in
                        Text(verbatim: "\(i)").font(.headline).monospacedDigit()
                            .frame(maxWidth: .infinity, minHeight: 34)
                            .foregroundStyle(OnFill(i == g ? color(i) : nil, otherwise: .secondary))
                            .background(color(i).opacity(i == g ? 1 : 0.18), in: RoundedRectangle(cornerRadius: 8))
                    }
                }
                .accessibilityHidden(true)
            }
            .bedsideCard()
        } else if payload.sah == ModifiedFisher.SAH.none && payload.ivh == true {
            Label("IVH without SAH is not covered by the modified Fisher scale.", systemImage: "exclamationmark.triangle.fill")
                .font(.callout.weight(.semibold)).bedsideCard(tint: .orange)
        } else {
            Label("Answer both questions to see the grade.", systemImage: "hand.tap")
                .font(.callout).foregroundStyle(.secondary).bedsideCard()
        }
    }

    private var table: some View {
        NavigationStack {
            List {
                ForEach(0...4, id: \.self) { g in
                    HStack(spacing: 12) {
                        Text(verbatim: "\(g)").font(.headline).frame(width: 36, height: 36)
                            .foregroundStyle(OnFill(color(g))).background(color(g), in: RoundedRectangle(cornerRadius: 8))
                        Text(ModifiedFisher.description(g))
                    }
                }
                Section {
                    Text("Frontera 2006 gives no measurement for thin and thick SAH. The 1 mm limit comes from the original Fisher scale (1980); Claassen 2001 calls SAH thick when it completely fills a cistern or fissure. IVH = blood in any ventricle, even only one.")
                    Text("The CT pictures are simplified drawings, not real scans.").font(.caption).foregroundStyle(.secondary)
                    ReferenceLine(ids: ["frontera2006", "melinosky2021", "claassen2001", "fisher1980"])
                }
            }
            .navigationTitle("Modified Fisher grades")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { showTable = false } } }
        }
        .oledBackground()
        .presentationDetents([.medium, .large])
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
    @State private var showECMOSteps = false

    private enum Field { case base, paco2, ph, postPaco2, postPh, hours }
    @FocusState private var focus: Field?

    private enum Part: Hashable { case prerequisites, reflexes, apnea, tests, result }

    private var region: BrainDeath.Region { payload.protocolChoice }

    private func answer(_ id: String) -> Binding<Bool?> {
        Binding(get: { payload.answers[id] }, set: { payload.answers[id] = $0 })
    }

    var body: some View {
        ScrollViewReader { proxy in
            VStack(spacing: 0) {
                strip { part in withAnimation { proxy.scrollTo(part, anchor: .top) } }
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        protocolCard
                        prerequisites.id(Part.prerequisites)
                        reflexes.id(Part.reflexes)
                        apnea.id(Part.apnea)
                        Group { if region == .italy { italy } else { international } }.id(Part.tests)
                        flowStudy
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Result", systemImage: "flag.checkered")
                            StatusCard(status: payload.status)
                        }
                        .id(Part.result)
                        TextField("Notes", text: $payload.notes, axis: .vertical).textFieldStyle(.roundedBorder)
                        ExaminerInline()
                        PrimaryButton(title: "Save", systemImage: "square.and.arrow.down.fill", action: save)
                        ReferenceLine(ids: region == .italy ? ["dm2008", "law578"] : ["greer2023", "greer2020", "ibccBrainDeath"])
                    }
                    .padding()
                }
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .oledBackground()
        .navigationTitle("Brain death")
        .navigationBarTitleDisplayMode(.inline)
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
            ToolbarItem(placement: .confirmationAction) { Button("Save", action: save) }
        }
    }

    private func save() {
        LocalStore.save(payload, module: .brainDeath, summary: payload.summary,
                        examiner: examiner, patient: patient, context: context)
        dismiss()
    }

    // MARK: Progress strip

    /// done = answered, ok = every answer so far satisfies the criterion.
    private struct Progress {
        var done = 0, total = 0, ok = true
        mutating func add(_ value: Bool?, good: Bool = true) {
            total += 1
            if let value { done += 1; if value != good { ok = false } }
        }
    }
    private var prerequisitesProgress: Progress {
        var p = Progress()
        for c in BrainDeath.prerequisites(region) { p.add(payload.answers[c.id]) }
        return p
    }
    private var reflexesProgress: Progress {
        var p = Progress()
        for c in BrainDeath.reflexes(region) {
            if c.canBeNotTestable && payload.notTestable.contains(c.id) { p.total += 1; p.done += 1 } else { p.add(payload.answers[c.id]) }
        }
        return p
    }
    private var apneaProgress: Progress {
        if payload.apneaNotPossible { return Progress(done: 1, total: 1, ok: true) }
        var p = Progress()
        p.add(payload.apneaTestValid)
        if region == .international && payload.chronicHypercapnia { p.add(payload.usualPaCO2Known) }
        p.add(payload.breathingObserved, good: false)
        return p
    }
    private var testsProgress: Progress {
        var p = Progress()
        if region == .italy {
            if !payload.eegNotUsable { p.add(payload.eegSilenceStart); p.add(payload.eegSilenceEnd) }
            p.add(payload.observationHours.map { $0 >= 6 })
        }
        if !payload.instrumentalReasons.isEmpty || payload.flowStudyAbsent != nil { p.add(payload.flowStudyAbsent) }
        return p
    }

    private func strip(jump: @escaping (Part) -> Void) -> some View {
        HStack(spacing: 6) {
            chip("checklist", "Prereq.", prerequisitesProgress) { jump(.prerequisites) }
            chip("eye.fill", "Reflexes", reflexesProgress) { jump(.reflexes) }
            chip("lungs.fill", "Apnea", apneaProgress) { jump(.apnea) }
            chip("waveform.path.ecg", "Tests", testsProgress) { jump(.tests) }
            Button { jump(.result) } label: {
                Image(systemName: payload.status.icon).font(.title2)
                    .frame(width: 50, height: 50)
                    .foregroundStyle(OnFill(payload.status.tint))
                    .background(payload.status.tint, in: RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Result")).accessibilityValue(Text(payload.status.title))
        }
        .padding(.horizontal).padding(.vertical, 8)
        .background(BarSurface())
        .animation(.snappy, value: payload)
    }

    private func chip(_ icon: String, _ title: LocalizedStringKey, _ p: Progress, action: @escaping () -> Void) -> some View {
        let tint: Color? = !p.ok ? .red : (p.total > 0 && p.done == p.total ? .green : (p.done > 0 ? .orange : nil))
        return Button(action: action) {
            VStack(spacing: 1) {
                HStack(spacing: 3) {
                    Image(systemName: icon)
                    Text(title)
                }
                .font(.caption2.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.6)
                Text(verbatim: p.total == 0 ? "–" : "\(p.done)/\(p.total)").font(.headline).monospacedDigit()
                    .contentTransition(.numericText())
            }
            .padding(.horizontal, 3)
            .frame(maxWidth: .infinity, minHeight: 50)
            .foregroundStyle(OnFill(tint, otherwise: .secondary))
            .background(tint ?? Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }

    // MARK: Sections

    private func header(_ title: LocalizedStringKey, _ icon: String, _ p: Progress? = nil) -> some View {
        HStack {
            SectionHeader(title: title, systemImage: icon)
            Spacer()
            if let p, p.total > 0 {
                let tint: Color? = !p.ok ? .red : (p.done == p.total ? .green : nil)   // grey until complete
                Text(verbatim: "\(p.done)/\(p.total)").font(.headline).monospacedDigit()
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .foregroundStyle(OnFill(tint, otherwise: .secondary))
                    .background(tint ?? Color(.tertiarySystemFill), in: Capsule())
            }
        }
    }

    private var protocolCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker("Protocol", selection: $payload.protocolChoice) {
                ForEach(BrainDeath.Region.allCases) { r in Text(r.title).tag(r) }
            }
            .pickerStyle(.segmented)
            Text(region.source).font(.caption).foregroundStyle(.secondary)
            Label("Adults. A checklist to support the protocol: it does not determine or certify death.", systemImage: "exclamationmark.shield.fill")
                .font(.caption.weight(.semibold)).foregroundStyle(.orange)
        }
        .bedsideCard()
    }

    private var prerequisites: some View {
        VStack(alignment: .leading, spacing: 10) {
            header("1. Prerequisites", "checklist", prerequisitesProgress)
            ForEach(BrainDeath.prerequisites(region)) { c in
                CheckCard(check: c, yes: c.mustBeAbsent ? "Absent" : "Met", no: c.mustBeAbsent ? "Present" : "Not met", value: answer(c.id))
            }
        }
    }

    private var reflexes: some View {
        VStack(alignment: .leading, spacing: 10) {
            header("2. Coma and brainstem reflexes", "eye.fill", reflexesProgress)
            ForEach(BrainDeath.reflexes(region)) { c in
                // Coma is a finding, not a reflex: "Absent / Present" would be ambiguous.
                CheckCard(check: c, yes: c.id == "rx.coma" ? "Yes" : "Absent", no: c.id == "rx.coma" ? "No" : "Present", value: answer(c.id),
                          notTestable: !c.canBeNotTestable ? nil : Binding(
                            get: { payload.notTestable.contains(c.id) },
                            set: { if $0 { payload.notTestable.insert(c.id) } else { payload.notTestable.remove(c.id) } }))
            }
        }
    }

    private var apnea: some View {
        VStack(alignment: .leading, spacing: 10) {
            header("3. Apnea test", "lungs.fill", apneaProgress)
            DisclosureGroup {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(BrainDeath.apneaPrerequisites, id: \.self) { line in
                        Label(line, systemImage: "checkmark").font(.callout)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8)
            } label: {
                Label("Before and during the test", systemImage: "list.bullet.clipboard").font(.callout.weight(.semibold))
            }
            .bedsideCard()
            FlagTile(title: "Apnea test not possible or aborted", systemImage: "nosign", on: $payload.apneaNotPossible)
            if !payload.apneaNotPossible {
                ecmoCard
                if region == .international {
                    FlagTile(title: "Chronic hypercapnia (COPD, OHS)", systemImage: "carbon.dioxide.cloud.fill", on: $payload.chronicHypercapnia)
                    if payload.chronicHypercapnia {
                        QuestionCard(title: "Usual PaCO2 known?", systemImage: "clock.arrow.circlepath", value: $payload.usualPaCO2Known)
                    }
                }
                VStack(alignment: .leading, spacing: 10) {
                    NumberBoxRow(label: "Baseline PaCO2", unit: "mmHg", value: $payload.baselinePaCO2, field: .base, focus: $focus)
                    NumberBoxRow(label: "Final PaCO2", unit: "mmHg", value: $payload.finalPaCO2, field: .paco2, focus: $focus)
                    NumberBoxRow(label: "Final pH", unit: "", value: $payload.finalPH, field: .ph, focus: $focus)
                    if payload.ecmo?.needsPostOxygenatorSample == true {
                        Divider()
                        Label("Second sample: post-oxygenator", systemImage: "arrow.triangle.branch").font(.callout.weight(.semibold))
                        NumberBoxRow(label: "Post-oxygenator PaCO2", unit: "mmHg", value: $payload.postOxyPaCO2, field: .postPaco2, focus: $focus)
                        NumberBoxRow(label: "Post-oxygenator pH", unit: "", value: $payload.postOxyPH, field: .postPh, focus: $focus)
                    }
                    if [payload.finalPH, payload.ecmo?.needsPostOxygenatorSample == true ? payload.postOxyPH : nil].contains(where: { $0.map { $0 < 6.5 || $0 > 8 } ?? false }) {
                        Label("Check the pH value (expected 6.8–7.6).", systemImage: "exclamationmark.triangle.fill").font(.callout).foregroundStyle(.orange)
                    }
                    if let ok = payload.apneaTestValid {
                        Label(ok ? "Valid test" : "Test not valid yet", systemImage: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .font(.callout.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundStyle(OnFill(ok ? .green : .orange))
                            .background(ok ? Color.green : Color.orange, in: RoundedRectangle(cornerRadius: 10))
                    }
                }
                .bedsideCard(tint: payload.apneaTestValid.map { $0 ? .green : .orange })
                QuestionCard(title: "Any breathing effort during the test?", systemImage: "wind", value: $payload.breathingObserved, yesIsGood: false)
            }
            Group {
                if region == .italy {
                    Text("Valid test in Italy: PaCO2 ≥ 60 mmHg and pH ≤ 7.40 off the ventilator (DM 2008, art. 3).")
                } else {
                    Text("Valid test, international: PaCO2 ≥ 60 mmHg and ≥ 20 mmHg above baseline, pH < 7.30 (AAN 2023). In chronic hypercapnia the baseline is the usual PaCO2; if it is not known, an ancillary test is also required.")
                }
            }
            .font(.caption).foregroundStyle(.secondary)
        }
    }

    /// Small section for patients on ECMO: choose the type, then short steps.
    private var ecmoCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Patient on ECMO?", systemImage: "arrow.triangle.2.circlepath").font(.callout.weight(.semibold))
            Picker("Patient on ECMO?", selection: $payload.ecmo) {
                Text("No").tag(BrainDeath.ECMO?.none)
                ForEach(BrainDeath.ECMO.allCases) { m in Text(verbatim: m.title).tag(BrainDeath.ECMO?.some(m)) }
            }
            .pickerStyle(.segmented)
            if let mode = payload.ecmo {
                DisclosureGroup(isExpanded: $showECMOSteps) {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(Array(BrainDeath.ecmoApneaSteps(mode).enumerated()), id: \.offset) { i, line in
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text(verbatim: "\(i + 1).").bold().monospacedDigit()
                                Text(line).fixedSize(horizontal: false, vertical: true)
                            }
                            .font(.callout)
                        }
                        if region == .italy {
                            Text("DM 2008 does not mention ECMO: these steps come from AAN 2023 and small studies. The PaCO2 and pH limits stay those of the decree.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Label("Evidence: one guideline, a review and small case series. Follow your ECMO centre's protocol.", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption).foregroundStyle(.orange)
                        ReferenceLine(ids: ["greer2023", "ihle2020", "sady2020", "saritasNakip2022"])
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8)
                } label: {
                    Text("Apnea test on ECMO: steps").font(.callout.weight(.semibold))
                }
            }
        }
        .bedsideCard()
        .animation(.snappy, value: payload.ecmo)
    }

    private var international: some View {
        VStack(alignment: .leading, spacing: 10) {
            header("Ancillary test", "waveform.path.ecg", testsProgress)
            FlagTile(title: "Part of the exam cannot be done, or a confounder cannot be removed", systemImage: "exclamationmark.triangle.fill", on: $payload.examIncomplete)
            Text("Ancillary tests: radionuclide perfusion scan or 4-vessel angiography; transcranial Doppler in adults only (AAN 2023).")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private var italy: some View {
        VStack(alignment: .leading, spacing: 10) {
            header("4. EEG and observation (Italy)", "waveform.path.ecg", testsProgress)
            QuestionCard(title: "EEG silence at the start of observation", systemImage: "waveform.path", value: $payload.eegSilenceStart)
            QuestionCard(title: "EEG silence at the end of observation", systemImage: "waveform.path", value: $payload.eegSilenceEnd)
            FlagTile(title: "EEG not usable (artefacts) or reflexes not testable", systemImage: "waveform.slash", on: $payload.eegNotUsable)
            NumberBoxRow(label: "Observation period", unit: "h", value: $payload.observationHours, field: .hours, focus: $focus)
                .bedsideCard(tint: payload.observationHours.map { $0 >= 6 ? .green : .orange })
            FlagTile(title: "Child under 1 year", systemImage: "figure.child", on: $payload.ageUnderOneYear)
            Text("Observation ≥ 6 h, adults and children. The collegio medico checks all criteria at least twice, at the start and at the end. Neonates: only if born after 38 weeks and after 1 week of life. A CNS-depressant drug or an uncertain aetiology requires a flow study.")
                .font(.caption).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 10) {
                Label("Collegio medico (L. 578/1993)", systemImage: "person.3.fill").font(.headline)
                Label("Medico legale (or direzione sanitaria / anatomopatologo)", systemImage: "1.circle")
                Label("Anestesista-rianimatore", systemImage: "2.circle")
                Label("Neurofisiopatologo (or neurologo / neurochirurgo esperto in EEG)", systemImage: "3.circle")
                Text("Composition from L. 578/1993 art. 2: partially verified.").font(.caption).foregroundStyle(.secondary)
            }
            .font(.callout)
            .bedsideCard()
        }
    }

    /// An answer already given stays visible, so it can still be changed.
    @ViewBuilder private var flowStudy: some View {
        if !payload.instrumentalReasons.isEmpty || payload.flowStudyAbsent != nil {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: payload.instrumentalReasons.isEmpty ? "Cerebral blood flow study"
                                : (region == .italy ? "Cerebral blood flow study required" : "Ancillary test required"),
                              systemImage: "drop.triangle.fill", tint: .orange)
                ForEach(payload.instrumentalReasons, id: \.self) {
                    Label($0, systemImage: "arrow.right.circle.fill").font(.callout)
                }
                QuestionCard(title: "Absent cerebral blood flow documented?", systemImage: "drop.fill", value: $payload.flowStudyAbsent,
                             info: InfoButton(title: tr("Absent flow"), guide: BrainDeath.flowStudyGuide(region),
                                              howTitle: "Accepted tests", howIcon: "waveform.path.ecg", numbered: false,
                                              criteriaTitle: "Findings of absent flow", label: "Details"))
            }
        }
    }
}

private extension BrainDeath.Status {
    var title: LocalizedStringKey {
        switch self {
        case .incomplete: return "Incomplete"
        case .notReady: return "Prerequisites not met: correct or wait"
        case .notMet: return "Criteria NOT met"
        case .needsInstrumental: return "Clinical criteria met: instrumental test required"
        case .criteriaMet: return "All criteria entered are met for this protocol"
        }
    }
    var icon: String {
        switch self {
        case .incomplete: return "hourglass"
        case .notReady: return "pause.circle.fill"
        case .notMet: return "xmark.octagon.fill"
        case .needsInstrumental: return "waveform.path.ecg"
        case .criteriaMet: return "checkmark.seal.fill"
        }
    }
    var tint: Color {
        switch self {
        case .incomplete: return .gray
        case .notReady, .needsInstrumental: return .orange
        case .notMet: return .blue
        case .criteriaMet: return .indigo
        }
    }
    var items: [String] {
        switch self {
        case .incomplete(let m), .notReady(let m), .notMet(let m), .needsInstrumental(let m): return m
        case .criteriaMet: return []
        }
    }
}

private struct StatusCard: View {
    let status: BrainDeath.Status
    @State private var showAll = false
    var body: some View {
        let items = status.items
        VStack(alignment: .leading, spacing: 10) {
            Label(status.title, systemImage: status.icon).font(.title3.bold())
                .foregroundStyle(OnFill(status.tint))
                .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(status.tint, in: RoundedRectangle(cornerRadius: Bedside.corner))
            if case .incomplete = status, items.count > 4, !showAll {
                Button { withAnimation { showAll = true } } label: {
                    Label("Still to answer: \(items.count)", systemImage: "chevron.down").font(.callout.weight(.semibold)).frame(minHeight: 36)
                }
            } else {
                ForEach(items, id: \.self) { Label($0, systemImage: "circle.fill").labelStyle(BulletStyle()).font(.callout) }
            }
            if case .criteriaMet = status {
                Text("Determination and certification remain with the responsible physicians (in Italy, the collegio medico), following local law and protocol.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

private struct BulletStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            configuration.icon.font(.system(size: 6))
            configuration.title
        }
    }
}
