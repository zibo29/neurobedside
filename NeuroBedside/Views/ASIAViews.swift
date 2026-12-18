import SwiftUI
import SwiftData
import NeuroCore

// MARK: - ISNCSCI / ASIA

/// Three pages: body map (start here), full table, result. The strip on top always shows the live classification.
struct ISNCSCIView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""
    @State private var payload = ISNCSCIPayload()
    @State private var undo: [ISNCSCIPayload] = []
    @State private var page = Page.body
    @State private var level = "C5"
    @State private var sides = ISNCSCI.Side.allCases
    @State private var showBack = false
    @State private var showTips = false

    enum Page: Hashable { case body, table, result }

    /// Every change goes through here, so that it can be undone.
    private func edit(_ change: (inout ISNCSCIPayload) -> Void) {
        var new = payload
        change(&new)
        guard new != payload else { return }
        undo.append(payload)
        if undo.count > 50 { undo.removeFirst() }
        payload = new
    }
    private func bind<V>(_ path: WritableKeyPath<ISNCSCIPayload, V>) -> Binding<V> {
        Binding(get: { payload[keyPath: path] }, set: { v in edit { $0[keyPath: path] = v } })
    }

    var body: some View {
        VStack(spacing: 0) {
            ASIAStrip(payload: payload) { withAnimation { page = .result } }
            Picker("View", selection: $page) {
                Label("Body", systemImage: "figure.stand").tag(Page.body)
                Text("Table").tag(Page.table)
                Text("Result").tag(Page.result)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal).padding(.vertical, 4)
            switch page {
            case .body: bodyPage
            case .table: ASIATable(payload: Binding(get: { payload }, set: { new in edit { $0 = new } }))
            case .result: resultPage
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { stepBar }
        .oledBackground()
        .navigationTitle("ASIA / ISNCSCI")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { if let last = undo.popLast() { payload = last } } label: { Image(systemName: "arrow.uturn.backward") }
                    .disabled(undo.isEmpty).accessibilityLabel(Text("Undo"))
                Button { showTips = true } label: { Image(systemName: "lightbulb") }
                    .accessibilityLabel(Text("Tips"))
            }
            ToolbarItem(placement: .confirmationAction) { Button("Save", action: save) }
        }
        .sheet(isPresented: $showTips) { ASIATipsSheet(start: ASIATipsSheet.Topic(level: level)) }
    }

    private func save() {
        LocalStore.save(payload, module: .isncsci, summary: payload.summary,
                        examiner: examiner, patient: patient, context: context)
        dismiss()
    }

    // MARK: Next step

    /// The exam in order: body → sacral exam (VAC, DAP) → result → save.
    private var isSacral: Bool { page == .body && level == "S4-5" }
    private var missingText: Text? {
        let missing = ISNCSCIPayload.totalCount - payload.enteredCount
        guard page == .result, missing > 0 else { return nil }
        if payload.vac == nil || payload.dap == nil { return Text("Sacral exam not complete · \(missing) values not tested") }
        return Text("\(missing) values not tested (NT)")
    }

    private var stepBar: some View {
        VStack(spacing: 4) {
            if let missingText {
                Label { missingText } icon: { Image(systemName: "exclamationmark.circle.fill") }
                    .font(.caption.weight(.semibold)).foregroundStyle(.orange)
            }
            HStack(spacing: 8) {
                if page == .result || isSacral {
                    Button(action: back) {
                        Label("Go back", systemImage: "chevron.left").font(.headline)
                            .frame(minWidth: 110, minHeight: 48)
                            .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: Bedside.corner))
                    }
                    .buttonStyle(.plain)
                }
                Button(action: next) {
                    Label(nextTitle, systemImage: page == .result ? "checkmark.circle.fill" : "arrow.right.circle.fill")
                        .font(.headline).lineLimit(1).minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .foregroundStyle(OnFill(page == .result ? .green : .accentColor))
                        .background(page == .result ? Color.green : Color.accentColor, in: RoundedRectangle(cornerRadius: Bedside.corner))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal).padding(.vertical, 4)
        .background(BarSurface())
        .sensoryFeedback(.selection, trigger: page)
    }
    private var nextTitle: LocalizedStringKey {
        if page == .result { return "Save and finish" }
        return page == .table || isSacral ? "Next: result" : "Next: sacral exam"
    }
    private func next() {
        if page == .result { save(); return }
        withAnimation {
            if page == .table || isSacral { page = .result } else { sides = ISNCSCI.Side.allCases; level = "S4-5" }
        }
    }
    private func back() {
        withAnimation {
            if page == .result { page = .body; level = "S4-5" } else { level = "S3" }
        }
    }

    // MARK: Body page

    private var bodyPage: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(spacing: 8) {
                    BodyMapView(payload: payload, level: $level, sides: $sides, showBack: $showBack)
                        .frame(minHeight: 226, maxHeight: .infinity)
                        .overlay(alignment: .topLeading) { mapCorner }
                        .overlay(alignment: .topTrailing) { faceSwitch }
                        .overlay(alignment: .bottom) { sideLetters }
                    LevelPanel(payload: payload, level: $level, sides: $sides, edit: edit)
                }
                .padding(.horizontal).padding(.bottom, 8)
                .frame(minHeight: geo.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .onChange(of: level) { _, new in
            let back = BodyMapLayout.isBack(new)
            if back != showBack { withAnimation { showBack = back } }
        }
    }

    private var mapCorner: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label("Sensation", systemImage: "circle.fill")
            Label("Strength", systemImage: "circle")
        }
        .font(.caption2).foregroundStyle(.secondary)
    }

    private var faceSwitch: some View {
        Button {
            showBack.toggle()
            if BodyMapLayout.isBack(level) != showBack { level = showBack ? "S4-5" : "C5" }
        } label: {
            VStack(spacing: 2) {
                Image(systemName: "arrow.trianglehead.2.clockwise.rotate.90").font(.title3)
                Text(showBack ? "Back" : "Front").font(.caption.weight(.semibold))
            }
            .frame(width: 60, height: 52)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: Bedside.corner))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Turn the body"))
    }

    private var sideLetters: some View {
        HStack {
            Text(showBack ? "L" : "R")
            Spacer()
            Text(showBack ? "R" : "L")
        }
        .font(.title2.bold()).foregroundStyle(.secondary)
        .padding(.horizontal, 30)
        .allowsHitTesting(false)
    }

    // MARK: Result page

    @ViewBuilder private func nonKeyLabel(_ value: String?) -> some View {
        switch value {
        case .none: Text("Not assessed")
        case .some("none"): Text("None")
        case .some(let l): Text(verbatim: l)
        }
    }

    private var resultPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ResultGrid(result: payload.result)
                    .bedsideCard()
                if !payload.taggedScores.isEmpty { StarList(payload: payload) }
                SectionHeader(title: "Lowest non-key muscle with motor function", systemImage: "questionmark.circle.fill")
                ForEach(ISNCSCI.Side.allCases) { s in
                    HStack {
                        Text(s.title).font(.callout.weight(.semibold))
                        Spacer()
                        Menu {
                            Button { edit { $0.nonKeyLevel[s.rawValue] = nil } } label: { Text("Not assessed") }
                            Button { edit { $0.nonKeyLevel[s.rawValue] = "none" } } label: { Text("None") }
                            ForEach(ISNCSCI.nonKeyLevels, id: \.self) { l in
                                Button { edit { $0.nonKeyLevel[s.rawValue] = l } } label: { Text(verbatim: l) }
                            }
                        } label: {
                            nonKeyLabel(payload.nonKeyLevel[s.rawValue])
                                .font(.headline).frame(minWidth: 110, minHeight: 40)
                                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
                        }
                    }
                    .bedsideCard()
                }
                Text("Only if AIS looks like B: non-key muscle function more than 3 levels below the motor level changes AIS B into C, and that level then becomes the motor ZPP (ISNCSCI 2019).").font(.caption).foregroundStyle(.secondary)
                TextField("Notes (e.g. reason for NT or *, central cord or Brown-Séquard pattern)", text: $payload.notes, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                ExaminerInline()
                Text("Neurogenic shock (bradycardia, hypotension) is different from spinal shock (loss of reflexes below the lesion). MAP targets after acute SCI are debated: guideline ranges go from 75–80 up to 90–95 mmHg for several days; IBCC considers about 75–85 mmHg reasonable.")
                    .font(.caption).foregroundStyle(.secondary)
                ReferenceLine(ids: ["rupp2021", "isncsciItalian", "ibccSCI"])
            }
            .padding()
        }
        .sensoryFeedback(.selection, trigger: payload.nonKeyLevel)
    }
}

// MARK: - Live strip

private struct ASIAStrip: View {
    let payload: ISNCSCIPayload
    let open: () -> Void
    var body: some View {
        let r = payload.result
        Button(action: open) {
            VStack(spacing: 6) {
                HStack(spacing: 6) {
                    chip("AIS", r.text(.ais), tint: r.ais.map(\.color))
                    chip("NLI", r.text(.nli), tint: r.nli == nil ? nil : .accentColor)
                    chip("Sensory", "\(r.text(.sensoryLevel(.right))) · \(r.text(.sensoryLevel(.left)))", tint: nil)
                    chip("Motor", "\(r.text(.motorLevel(.right))) · \(r.text(.motorLevel(.left)))", tint: nil)
                }
                ProgressView(value: Double(payload.enteredCount), total: Double(ISNCSCIPayload.totalCount))
                    .tint(payload.enteredCount == ISNCSCIPayload.totalCount ? .green : .accentColor)
                    .accessibilityLabel(Text("Values entered"))
            }
            .padding(.horizontal).padding(.vertical, 8)
            .background(BarSurface())
        }
        .buttonStyle(.plain)
        .animation(.snappy, value: payload)
    }
    private func chip(_ title: LocalizedStringKey, _ value: String, tint: Color?) -> some View {
        VStack(spacing: 0) {
            Text(title).font(.caption2.weight(.semibold))
            Text(verbatim: value).font(.headline).monospacedDigit().contentTransition(.numericText())
        }
        .lineLimit(1).minimumScaleFactor(0.6)
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, minHeight: 42)
        .foregroundStyle(OnFill(tint))
        .background(tint ?? Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
    }
}

extension ISNCSCI.AIS {
    var color: Color {
        switch self {
        case .a: return .red
        case .b: return .orange
        case .c: return .yellow
        case .d: return .teal
        case .e: return .green
        }
    }
}

// MARK: - Level panel

/// Everything about the selected level: where to touch, what to score, one tip, and the two quick fills.
private struct LevelPanel: View {
    let payload: ISNCSCIPayload
    @Binding var level: String
    @Binding var sides: [ISNCSCI.Side]
    let edit: ((inout ISNCSCIPayload) -> Void) -> Void

    private var index: Int { ISNCSCI.dermatomes.firstIndex(of: level) ?? 0 }
    private var isKey: Bool { ISNCSCI.keyMuscles.contains(level) }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 8) {
                step(-1, "chevron.left", "Previous level")
                VStack(spacing: 0) {
                    Text(verbatim: level).font(.title2.bold()).monospacedDigit().contentTransition(.numericText())
                    Text(ISNCSCI.landmark(level)).font(.caption).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity)
                step(1, "chevron.right", "Next level")
            }
            Picker("Side", selection: $sides) {
                Text(ISNCSCI.Side.right.title).tag([ISNCSCI.Side.right])
                Text("Both").tag(ISNCSCI.Side.allCases)
                Text(ISNCSCI.Side.left.title).tag([ISNCSCI.Side.left])
            }
            .pickerStyle(.segmented)
            row("Light touch", "hand.point.up.left.fill", .lightTouch)
            row("Pin prick", "pin.fill", .pinPrick)
            if isKey {
                row(LocalizedStringKey(ISNCSCI.muscleName(level)), "figure.strengthtraining.traditional", .motor)
            } else if level == "S4-5" {
                VStack(alignment: .leading, spacing: 6) {
                    sacral("Voluntary anal contraction (VAC)", \.vac)
                    sacral("Deep anal pressure (DAP)", \.dap)
                }
            } else {
                Label("No key muscle at this level", systemImage: "minus.circle").font(.caption).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            }
            Label { Text(ISNCSCITips.tip(for: level)).lineLimit(3).minimumScaleFactor(0.85) } icon: { Image(systemName: "lightbulb.fill").foregroundStyle(.yellow) }
                .font(.caption)
            HStack(spacing: 8) {
                fillButton("Normal down to \(level)", "arrow.down.to.line", .green) { $0.fillNormal(through: level, sides: sides) }
                if level != "S4-5" {
                    fillButton("Empty below \(level) = 0", "arrow.down", .red) { $0.fillAbsent(below: level, sides: sides) }
                }
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: Bedside.corner))
        .sensoryFeedback(.selection, trigger: payload)
        .animation(.snappy, value: level)
    }

    private func step(_ d: Int, _ icon: String, _ label: LocalizedStringKey) -> some View {
        let target = index + d
        let ok = ISNCSCI.dermatomes.indices.contains(target)
        return Button { if ok { level = ISNCSCI.dermatomes[target] } } label: {
            Image(systemName: icon).font(.title3.bold()).frame(width: 52, height: 44)
                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain).disabled(!ok).opacity(ok ? 1 : 0.35)
        .accessibilityLabel(Text(label))
    }

    private func row(_ title: LocalizedStringKey, _ icon: String, _ score: ISNCSCI.Score) -> some View {
        let max = score.top
        let values = sides.map { payload.value(score, $0, level) }
        let tags = sides.map { payload.tag(score, $0, level) }
        let same = Set(values).count == 1 && Set(tags).count == 1
        let star = tags[0] == nil ? "" : "*"
        let sensory = max == 2
        // Sensory rows: title on the left, big buttons on the right. Strength: title above, seven buttons.
        let layout = sensory ? AnyLayout(HStackLayout(spacing: 8)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 3))
        let head = sensory ? AnyLayout(VStackLayout(alignment: .leading, spacing: 1)) : AnyLayout(HStackLayout())
        return layout {
            head {
                Label(title, systemImage: icon).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                if !sensory { Spacer(minLength: 4) }
                if same {
                    if let tag = tags[0] {
                        Text(tag == .normal ? "* as normal" : "* not normal").fontWeight(.semibold).foregroundStyle(StarMark.color)
                            .lineLimit(1).minimumScaleFactor(0.8)
                    } else if let v = values[0] {
                        Text(max == 2 ? Self.sensoryWord(v) : Self.motorWord(v)).foregroundStyle(.secondary)
                    }
                } else {
                    (Text("R") + Text(verbatim: " \(values[0].map(String.init) ?? "–")\(star) · ") + Text("L") + Text(verbatim: " \(values[1].map(String.init) ?? "–")\(tags[1] == nil ? "" : "*")"))
                        .fontWeight(.bold).foregroundStyle(.orange)
                }
            }
            .font(.caption)
            .frame(width: sensory ? 112 : nil, alignment: .leading)
            HStack(spacing: sensory ? 6 : 4) {
                ForEach(Array(0...max), id: \.self) { v in
                    valueButton(Text(verbatim: same && values[0] == v ? "\(v)\(star)" : "\(v)"), on: same && values[0] == v,
                                tint: max == 2 ? BodyMapView.sensoryColor(v) : BodyMapView.motorColor(v)) { set(score, v) }
                }
                valueButton(Text("NT") + Text(verbatim: same && values[0] == nil ? star : ""), on: same && values[0] == nil, tint: Color(.systemGray4)) { set(score, nil) }
                Menu {
                    StarMenu(tag: Set(tags).count == 1 ? tags[0] : nil, marked: tags.contains { $0 != nil }) { tag in
                        edit { p in for s in sides { p.setTag(tag, score, s, level) } }
                    }
                } label: {
                    Image(systemName: "asterisk").font(.headline).frame(width: 34, height: 38)
                        .foregroundStyle(tags.contains { $0 != nil } ? Color.white : StarMark.color)
                        .background(tags.contains { $0 != nil } ? StarMark.color : StarMark.color.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))
                }
                .disabled(values.allSatisfy { $0 == max })
                .opacity(values.allSatisfy { $0 == max } ? 0.35 : 1)
                .accessibilityLabel(Text("Not due to the spinal cord injury (*)"))
            }
        }
    }

    private func set(_ score: ISNCSCI.Score, _ v: Int?) {
        edit { p in for s in sides { p.set(v, score, s, level) } }
    }

    private func valueButton(_ label: Text, on: Bool, tint: Color?, action: @escaping () -> Void) -> some View {
        let tint = tint ?? .gray
        return Button(action: action) {
            label.font(.headline).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, minHeight: 38)
                .foregroundStyle(on && tint != Color(.systemGray4) ? OnFill(tint) : OnFill(nil))
                .background(on ? tint : tint.opacity(0.18), in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func sacral(_ title: LocalizedStringKey, _ path: WritableKeyPath<ISNCSCIPayload, Bool?>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption.weight(.semibold))
            YesNoButtons(value: Binding(get: { payload[keyPath: path] }, set: { v in edit { $0[keyPath: path] = v } }))
        }
    }

    private func fillButton(_ title: LocalizedStringKey, _ icon: String, _ tint: Color, _ change: @escaping (inout ISNCSCIPayload) -> Void) -> some View {
        Button { edit(change) } label: {
            Label(title, systemImage: icon).font(.caption.weight(.bold)).lineLimit(2).minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, minHeight: 38).padding(.horizontal, 4)
                .background(tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(tint.opacity(0.7), lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }

    static func sensoryWord(_ v: Int) -> LocalizedStringKey { [0: "absent", 1: "altered"][v] ?? "normal" }
    static func motorWord(_ v: Int) -> LocalizedStringKey {
        [0: "total paralysis", 1: "contraction only", 2: "gravity eliminated", 3: "against gravity", 4: "some resistance"][v] ?? "normal"
    }
}

// MARK: - Table page

private struct ASIATable: View {
    @Binding var payload: ISNCSCIPayload
    @State private var side: ISNCSCI.Side = .right
    @State private var landmark: String?

    private let regions: [(title: LocalizedStringKey, levels: [String])] = [
        ("Cervical", ["C2", "C3", "C4", "C5", "C6", "C7", "C8"]),
        ("Thoracic", ["T1", "T2", "T3", "T4", "T5", "T6", "T7", "T8", "T9", "T10", "T11", "T12"]),
        ("Lumbar", ["L1", "L2", "L3", "L4", "L5"]),
        ("Sacral", ["S1", "S2", "S3", "S4-5"])
    ]

    private func cell(_ score: ISNCSCI.Score, _ level: String) -> GradeCell {
        GradeCell(value: Binding(get: { payload.value(score, side, level) }, set: { payload.set($0, score, side, level) }),
                  tag: Binding(get: { payload.tag(score, side, level) }, set: { payload.setTag($0, score, side, level) }),
                  maxValue: score.top)
    }

    var body: some View {
        Form {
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
                Button(role: .destructive) {
                    var empty = ISNCSCIPayload()
                    empty.notes = payload.notes
                    payload = empty
                } label: { Label("Clear all", systemImage: "trash") }
            } header: { Text("Quick fill (both sides)") } footer: {
                Text("Then correct single values. Empty = not tested (NT).") + Text(verbatim: " ") + Text("* = not due to the spinal cord injury.")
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
                                cell(.motor, level).frame(width: 52)
                            } else {
                                Color.clear.frame(width: 52, height: 1)
                            }
                            cell(.lightTouch, level).frame(width: 46)
                            cell(.pinPrick, level).frame(width: 46)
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
        }
        .sensoryFeedback(.selection, trigger: payload)
        .alert(Text(verbatim: landmark ?? ""), isPresented: Binding(get: { landmark != nil }, set: { if !$0 { landmark = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            if let l = landmark {
                Text(verbatim: [ISNCSCI.landmark(l), ISNCSCI.muscleName(l), ISNCSCITips.tip(for: l)]
                    .filter { !$0.isEmpty }.joined(separator: "\n\n"))
            }
        }
    }
}

/// A tappable box showing a grade; tap opens a menu with the grades and NT. Same colours as the body map.
private struct GradeCell: View {
    @Binding var value: Int?
    @Binding var tag: ISNCSCI.NonSCI?
    let maxValue: Int
    private var tint: Color? { maxValue == 2 ? BodyMapView.sensoryColor(value) : BodyMapView.motorColor(value) }
    var body: some View {
        Menu {
            ForEach((0...maxValue).reversed(), id: \.self) { v in
                Button { value = v } label: { Text(verbatim: "\(v)") }
            }
            Button { value = nil } label: { Text("NT") }
            if value != maxValue { StarMenu(tag: tag, marked: tag != nil) { tag = $0 } }
        } label: {
            Text(verbatim: (value.map(String.init) ?? (tag == nil ? "–" : tr("NT"))) + (tag == nil ? "" : "*"))
                .font(.headline).monospacedDigit()
                .frame(maxWidth: .infinity, minHeight: 38)
                .foregroundStyle(OnFill(tint, otherwise: .secondary))
                .background(tint ?? Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 8))
                .overlay { if tag != nil { RoundedRectangle(cornerRadius: 8).stroke(StarMark.color, lineWidth: 2.5) } }
        }
    }
}

// MARK: - "*" mark

enum StarMark { static let color = Color.indigo }

/// The examiner must say how a "*" score is classified (ISNCSCI 2019).
private struct StarMenu: View {
    let tag: ISNCSCI.NonSCI?
    let marked: Bool
    let set: (ISNCSCI.NonSCI?) -> Void
    var body: some View {
        Section("Not due to the spinal cord injury (*)") {
            Button { set(.normal) } label: { option("Count as normal", "Above the injury, or clearly unrelated", on: tag == .normal) }
            Button { set(.notNormal) } label: { option("Count as not normal", "The injury also affects this level", on: tag == .notNormal) }
            if marked { Button(role: .destructive) { set(nil) } label: { Label("Remove *", systemImage: "xmark") } }
        }
    }
    @ViewBuilder private func option(_ title: LocalizedStringKey, _ detail: LocalizedStringKey, on: Bool) -> some View {
        if on { Image(systemName: "checkmark") }
        Text(title)
        Text(detail)
    }
}

/// Result page: every "*" score and how it is counted; asks for the reason, which the standard requires.
private struct StarList: View {
    let payload: ISNCSCIPayload
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Scores marked *", systemImage: "asterisk.circle.fill").font(.headline).foregroundStyle(StarMark.color)
            ForEach(payload.taggedScores) { s in
                HStack {
                    (Text(s.side == .right ? "R" : "L") + Text(verbatim: " \(s.level) ") + name(s.score)).font(.callout)
                    Spacer()
                    Text(verbatim: (s.value.map(String.init) ?? tr("NT")) + "*").font(.callout.bold()).monospacedDigit()
                    Text(s.tag == .normal ? "as normal" : "not normal").font(.callout).foregroundStyle(.secondary)
                        .lineLimit(1).frame(width: 118, alignment: .trailing)
                }
            }
            if payload.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Label("Write the reason for * in the notes below.", systemImage: "exclamationmark.triangle.fill")
                    .font(.callout.weight(.semibold)).foregroundStyle(.orange)
            }
            Text("Results that changed because of * scores also carry a *. Sum scores use the examined values.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bedsideCard()
    }
    private func name(_ s: ISNCSCI.Score) -> Text {
        switch s {
        case .motor: return Text("Motor")
        case .lightTouch: return Text("LT")
        case .pinPrick: return Text("PP")
        }
    }
}

// MARK: - Result

private struct ResultGrid: View {
    let result: ISNCSCI.Result
    private func v(_ f: ISNCSCI.Field) -> String { result.text(f) }
    private func n(_ i: Int?) -> String { i.map(String.init) ?? "–" }
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 16) {
                TotalBadge(value: v(.ais), caption: "AIS", color: result.ais?.color ?? .gray).frame(width: 130)
                VStack(alignment: .leading, spacing: 4) {
                    Text("NLI: \(v(.nli))").font(.title2.bold())
                    if let c = result.complete {
                        if c { Text("Complete").font(.headline) } else { Text("Incomplete").font(.headline) }
                    } else {
                        Text("Complete / incomplete: ND").font(.callout).foregroundStyle(.secondary)
                    }
                }
            }
            HStack(spacing: 6) {
                ForEach(ISNCSCI.AIS.allCases, id: \.self) { a in
                    let on = result.ais == a
                    Text(verbatim: a.rawValue).font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 34)
                        .foregroundStyle(OnFill(on ? a.color : nil, otherwise: .secondary))
                        .background(on ? a.color : a.color.opacity(0.18), in: RoundedRectangle(cornerRadius: 8))
                }
            }
            .accessibilityHidden(true)
            if let a = result.ais { Text(a.meaning).font(.callout) } else {
                Label("ND = cannot be determined yet: some values are missing.", systemImage: "hourglass")
                    .font(.callout).foregroundStyle(.secondary)
            }
            Divider()
            Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 6) {
                GridRow {
                    Text(verbatim: "").frame(maxWidth: .infinity, alignment: .leading)
                    Text("R").bold().frame(width: 56)
                    Text("L").bold().frame(width: 56)
                }
                row("Sensory level", v(.sensoryLevel(.right)), v(.sensoryLevel(.left)))
                row("Motor level", v(.motorLevel(.right)), v(.motorLevel(.left)))
                if !result.sensoryZPP.isEmpty || !result.motorZPP.isEmpty {
                    row("Sensory ZPP", v(.sensoryZPP(.right)), v(.sensoryZPP(.left)))
                    row("Motor ZPP", v(.motorZPP(.right)), v(.motorZPP(.left)))
                }
                row("UEMS (25)", n(result.uems[.right]), n(result.uems[.left]))
                row("LEMS (25)", n(result.lems[.right]), n(result.lems[.left]))
                row("LT (56)", n(result.lightTouch[.right]), n(result.lightTouch[.left]))
                row("PP (56)", n(result.pinPrick[.right]), n(result.pinPrick[.left]))
            }
            .font(.callout).monospacedDigit()
        }
    }
    private func row(_ title: LocalizedStringKey, _ r: String, _ l: String) -> some View {
        GridRow {
            Text(title)
            Text(verbatim: r).fontWeight(.semibold).frame(width: 56)
            Text(verbatim: l).fontWeight(.semibold).frame(width: 56)
        }
    }
}

// MARK: - Tips

struct ASIATipsSheet: View {
    enum Topic: String, CaseIterable, Identifiable {
        case sensory, motor, sacral, levels, grades
        var id: String { rawValue }
        init(level: String) {
            self = level == "S4-5" ? .sacral : (ISNCSCI.keyMuscles.contains(level) ? .motor : .sensory)
        }
        var title: LocalizedStringKey {
            switch self {
            case .sensory: return "Sensation"
            case .motor: return "Strength"
            case .sacral: return "Sacral exam"
            case .levels: return "Levels and AIS"
            case .grades: return "Grades"
            }
        }
        var icon: String {
            switch self {
            case .sensory: return "hand.point.up.left.fill"
            case .motor: return "figure.strengthtraining.traditional"
            case .sacral: return "target"
            case .levels: return "list.number"
            case .grades: return "textformat.123"
            }
        }
        var guide: HelpGuide? {
            switch self {
            case .sensory: return ISNCSCITips.sensory
            case .motor: return ISNCSCITips.motor
            case .sacral: return ISNCSCITips.sacral
            case .levels: return ISNCSCITips.levels
            case .grades: return nil
            }
        }
    }

    @State private var topic: Topic
    @Environment(\.dismiss) private var dismiss
    init(start: Topic) { _topic = State(initialValue: start) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 6) {
                        ForEach(Topic.allCases) { t in
                            Button { withAnimation { topic = t } } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: t.icon).font(.title3).frame(height: 24)
                                    Text(t.title).font(.caption2.weight(.semibold)).multilineTextAlignment(.center)
                                        .lineLimit(2, reservesSpace: true).minimumScaleFactor(0.8)
                                }
                                .frame(maxWidth: .infinity, minHeight: 68)
                                .foregroundStyle(OnFill(topic == t ? .accentColor : nil))
                                .background(topic == t ? Color.accentColor : Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(topic == t ? .isSelected : [])
                        }
                    }
                    if let guide = topic.guide {
                        HelpGuideBody(guide: guide, howTitle: topic == .levels ? "How the app classifies" : "How to test")
                    } else {
                        grades
                    }
                }
                .padding()
            }
            .navigationTitle("ASIA tips")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .sensoryFeedback(.selection, trigger: topic)
        }
        .oledBackground()
    }

    private var grades: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Motor").font(.headline)
            grade(5, BodyMapView.motorColor(5), "5 = normal")
            grade(4, BodyMapView.motorColor(4), "4 = against gravity and some resistance")
            grade(3, BodyMapView.motorColor(3), "3 = active movement against gravity")
            grade(2, BodyMapView.motorColor(2), "2 = active movement, gravity eliminated")
            grade(1, BodyMapView.motorColor(1), "1 = palpable or visible contraction")
            grade(0, BodyMapView.motorColor(0), "0 = total paralysis")
            Text("Sensory: light touch (LT) and pin prick (PP)").font(.headline).padding(.top, 8)
            grade(2, BodyMapView.sensoryColor(2), "2 = normal")
            grade(1, BodyMapView.sensoryColor(1), "1 = altered (decreased, impaired or increased)")
            grade(0, BodyMapView.sensoryColor(0), "0 = absent")
            Text("Not due to the spinal cord injury (*)").font(.headline).padding(.top, 8)
            badge("*", StarMark.color, Text("Mark 0*–4*, 0*, 1* or NT* when another problem explains the score, e.g. fracture, nerve palsy, amputation, pain."))
            Text("Above the level of injury count it as normal. At or below it, where the injury also has an effect, count it as not normal: every grade from the examined one to just below normal is then considered. Always write the reason in the notes.")
                .font(.callout)
            Text("ASIA Impairment Scale").font(.headline).padding(.top, 8)
            ForEach(ISNCSCI.AIS.allCases, id: \.self) { a in badge(a.rawValue, a.color, Text(a.meaning)) }
            ReferenceLine(ids: ["rupp2021", "isncsciItalian"])
        }
    }
    private func grade(_ n: Int, _ color: Color?, _ text: LocalizedStringKey) -> some View { badge("\(n)", color ?? .gray, Text(text)) }
    private func badge(_ value: String, _ color: Color, _ text: Text) -> some View {
        HStack(spacing: 12) {
            Text(verbatim: value).font(.headline).frame(width: 36, height: 36)
                .foregroundStyle(OnFill(color)).background(color, in: RoundedRectangle(cornerRadius: 8))
            text.font(.callout)
        }
    }
}
