import SwiftUI
import SwiftData
import NeuroCore

/// Visual, one-step-per-screen CRSR-FAST: pre-check → 1-min baseline → core items in record-form
/// order (tap-to-score trials, stop rule) → optional supplementary items → result.
/// Scoring criteria follow the CRSR-FAST manual (Bodien 2023, suppl.); the long procedure is behind the (i) button.
struct CRSRFastView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""

    enum Step: Hashable { case precheck, baseline, item(Int), supplementary(Int), result }

    @State private var payload = CRSRFastPayload()
    @State private var step: Step = .precheck
    @State private var showArousal = false

    var body: some View {
        VStack(spacing: 0) {
            ProgressHeader(step: step, startedAt: payload.startedAt)
            content
        }
        .navigationTitle("CRS-R FAST")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showArousal = true } label: {
                    Label("Arousal facilitation", systemImage: "hand.raised.fill")
                }
            }
        }
        .sheet(isPresented: $showArousal) { arousalSheet }
        .onAppear { if payload.startedAt == nil { payload.startedAt = Date() } }
        .onChange(of: payload.trials) { payload.applyTrials() }
        .onChange(of: payload.baseline) { payload.applyTrials() }
    }

    @ViewBuilder private var content: some View {
        switch step {
        case .precheck:
            PrecheckStep(payload: $payload) { step = .baseline }
        case .baseline:
            BaselineStep(payload: $payload, showArousal: { showArousal = true }) {
                payload.session.baselineCompleted = true
                step = .item(0)
            }
        case .item(let i):
            FastItemScreen(item: CRSRFast.coreItems[i],
                           position: i + 1, count: CRSRFast.coreItems.count,
                           payload: $payload, showArousal: { showArousal = true }) { afterCore(i) }
                .id(step)
        case .supplementary(let i):
            FastItemScreen(item: CRSRFast.supplementaryItems[i],
                           position: i + 1, count: CRSRFast.supplementaryItems.count,
                           payload: $payload, showArousal: { showArousal = true }) {
                step = i + 1 < CRSRFast.supplementaryItems.count ? .supplementary(i + 1) : .result
            }
            .id(step)
        case .result:
            ResultStep(payload: $payload, go: { step = $0 }, save: save)
        }
    }

    /// Manual rule: stop at the first sign of consciousness. Command following (item 1) is always
    /// administered first, which satisfies the manual's exception.
    private func afterCore(_ i: Int) {
        let item = CRSRFast.coreItems[i]
        if payload.session.result(for: item) == .present || i == CRSRFast.coreItems.count - 1 {
            step = .result
        } else {
            step = .item(i + 1)
        }
    }

    private var arousalSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    AFPSteps()
                    VStack(alignment: .leading, spacing: 8) {
                        CountTile(title: "Did the patient reach for your hand?",
                                  example: "Tap + each time the other hand moves to and touches the spot you are pressing.",
                                  systemImage: "hand.raised.fingers.spread.fill",
                                  count: payload.trials.afpLocalizations, target: 2,
                                  tint: CRSRFast.localization.sign.color,
                                  add: { payload.trials.afpLocalizations += 1 },
                                  remove: { payload.trials.afpLocalizations = max(0, payload.trials.afpLocalizations - 1) })
                        Text("This is the same sign as Item 4 (localisation). Each + is added to the positive trials of Item 4, which needs 2 in total. This way of counting is provisional.")
                            .font(.caption).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(10)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: Bedside.corner))
                    DisclosureGroup("Details") { HelpGuideBody(guide: CRSRFast.arousalFacilitation).padding(.top, 6) }
                        .font(.headline)
                }
                .padding()
            }
                .oledBackground()
                .navigationTitle("Arousal facilitation")
                .navigationBarTitleDisplayMode(.inline)
                .safeAreaInset(edge: .bottom) {
                    PrimaryButton(title: "Applied – count it", systemImage: "plus.circle.fill") {
                        payload.arousalFacilitationCount += 1
                        showArousal = false
                    }
                    .padding()
                }
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { showArousal = false } } }
        }
        .oledBackground()
    }

    private func save() {
        payload.applyTrials()
        if let start = payload.startedAt { payload.durationSeconds = Int(Date().timeIntervalSince(start)) }
        let c = payload.classification
        let rating = ratingText(c.fastConscious)
        LocalStore.save(payload, module: .crsrFast, summary: "CRS-R FAST: \(rating) · \(c.category.title)",
                        examiner: examiner, patient: patient, context: context)
        dismiss()
    }
}

func ratingText(_ conscious: Bool?) -> String {
    switch conscious {
    case .some(true): return String(localized: "Conscious")
    case .some(false): return String(localized: "Not conscious")
    case .none: return String(localized: "Incomplete")
    }
}

// MARK: - Progress

private struct ProgressHeader: View {
    let step: CRSRFastView.Step
    let startedAt: Date?
    var body: some View {
        let value: Double = switch step {
        case .precheck: 0
        case .baseline: 1
        case .item(let i): Double(i + 2)
        case .supplementary: 7
        case .result: 8
        }
        HStack(spacing: 10) {
            ProgressView(value: value, total: 8)
            if let startedAt {
                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    let s = max(0, Int(ctx.date.timeIntervalSince(startedAt)))
                    Label {
                        Text(verbatim: String(format: "%d:%02d", s / 60, s % 60)).monospacedDigit()
                    } icon: { Image(systemName: "stopwatch") }
                    .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal).padding(.vertical, 4)
    }
}

// MARK: - 1. Pre-check

private struct PrecheckStep: View {
    @Binding var payload: CRSRFastPayload
    let next: () -> Void
    private let limbs = ["RUE", "LUE", "RLE", "LLE"]

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    StepTitle(icon: "checklist", title: "Before you start",
                              subtitle: "Select the items")
                    ChoiceTile(title: String(localized: "Chart checked / team asked about confounders"),
                               systemImage: "doc.text.magnifyingglass", selected: payload.chartChecked, tint: .green) {
                        payload.chartChecked.toggle()
                    }
                    ChoiceTile(title: String(localized: "Introduced myself / good time to examine"),
                               systemImage: "person.wave.2.fill", selected: payload.introduced, tint: .green) {
                        payload.introduced.toggle()
                    }
                    confounderGrid(Confounder.allCases.filter(\.isOnFastRecordForm))
                    if drugsRelevant {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Which drugs are still active?", systemImage: "pills.fill").font(.headline)
                            DrugPicker(text: $payload.medications, placeholder: "Dose and time (optional)")
                        }
                    }
                    DisclosureGroup("Other confounders") {
                        confounderGrid(Confounder.allCases.filter { !$0.isOnFastRecordForm }).padding(.top, 8)
                    }
                    .font(.headline)
                    rassRow
                    postureGrid
                }
                .padding()
            }
            BottomBar {
                PrimaryButton(title: "Start 1-minute baseline", systemImage: "timer", action: next)
            }
        }
    }

    private func confounderGrid(_ list: [Confounder]) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
            ForEach(list) { c in
                TallTile(title: c.label, systemImage: c.systemImage,
                         selected: payload.confounders.contains(c)) {
                    if payload.confounders.contains(c) { payload.confounders.remove(c) } else { payload.confounders.insert(c) }
                }
            }
        }
    }

    private var rassRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("RASS", systemImage: "bed.double.fill").font(.headline)
            RASSSlider(value: $payload.rass)
        }
    }

    /// The record form asks for the drugs only when they are still acting, so the field appears only then.
    private var drugsRelevant: Bool {
        !payload.medications.isEmpty
            || !payload.confounders.isDisjoint(with: [.psychoactiveNotLifted, .generalAnesthesia24h, .neuromuscularBlockade])
    }

    private var postureGrid: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Resting posture", systemImage: "figure.stand").font(.headline)
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
                ForEach(limbs, id: \.self) { limb in
                    GridRow {
                        Text(LocalizedStringKey(limb)).font(.subheadline.bold()).frame(width: 44, alignment: .leading)
                        Picker(limb, selection: Binding(
                            get: { payload.posture[limb] ?? .normal },
                            set: { payload.posture[limb] = $0 })) {
                                ForEach(LimbPosture.allCases, id: \.self) { Text($0.label).tag($0) }
                            }
                            .pickerStyle(.menu)
                    }
                }
            }
        }
    }
}

// MARK: - 2. Baseline

private struct BaselineStep: View {
    @Binding var payload: CRSRFastPayload
    let showArousal: () -> Void
    let next: () -> Void
    @State private var start = Date()

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    StepTitle(icon: "eye", title: "Observe 1 minute",
                              subtitle: "Do not stimulate. Tap what you see.")
                    timerRing
                    ChoiceRow(title: "Eye opening", systemImage: "eye.fill",
                              options: BaselineEyeOpening.allCases, label: { $0.label },
                              selection: $payload.baseline.eyeOpening)
                    if payload.baseline.eyeOpening == BaselineEyeOpening.none
                        || payload.baseline.eyeOpening == .withStimulation {
                        VStack(alignment: .leading, spacing: 8) {
                            OpenButton(title: payload.baseline.eyeOpening == BaselineEyeOpening.none
                                           ? "Eyes closed: arousal facilitation" : "Arousal facilitation first",
                                       subtitle: "Tap to open the 3 steps",
                                       systemImage: "hand.raised.fill", action: showArousal)
                            Text("Then talk to the patient: more alert?").font(.callout.weight(.semibold))
                            HStack(spacing: 8) {
                                ChoiceTile(title: String(localized: "More alert"), systemImage: "eye.fill",
                                           selected: payload.moreAlertBeforeItems == true, tint: .green) {
                                    payload.moreAlertBeforeItems = payload.moreAlertBeforeItems == true ? nil : true
                                }
                                ChoiceTile(title: String(localized: "Still drowsy"), systemImage: "powersleep",
                                           selected: payload.moreAlertBeforeItems == false, tint: .orange) {
                                    payload.moreAlertBeforeItems = payload.moreAlertBeforeItems == false ? nil : false
                                }
                            }
                        }
                        .padding(10)
                        .background(Color.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: Bedside.corner))
                    }
                    ChoiceRow(title: "Visual tracking", systemImage: "eyes",
                              options: BaselineTracking.allCases, label: { $0.label },
                              selection: $payload.baseline.tracking, columns: 3)
                    ChoiceRow(title: "Active movements", systemImage: "figure.wave",
                              options: BaselineMovement.allCases, label: { $0.label },
                              selection: $payload.baseline.movement)
                    if payload.baseline.movement == .automatic {
                        BigCounter(title: "Automatic episodes", systemImage: "figure.wave",
                                   value: $payload.trials.automaticEpisodes, target: 2)
                    }
                    Label("Keep watching for automatic movements and words during the whole exam.",
                          systemImage: "lightbulb")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .padding()
            }
            BottomBar {
                PrimaryButton(title: "Start items", action: next)
            }
        }
        .onAppear { start = Date() }
    }

    private var timerRing: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { ctx in
            let total = Double(CRSRFast.baselineObservationSeconds)
            let elapsed = min(total, max(0, ctx.date.timeIntervalSince(start)))
            let remaining = Int((total - elapsed).rounded(.up))
            Button { start = Date() } label: {
                ZStack {
                    Circle().stroke(Color(.tertiarySystemFill), lineWidth: 12)
                    Circle().trim(from: 0, to: elapsed / total)
                        .stroke(remaining == 0 ? Color.green : Color.accentColor,
                                style: StrokeStyle(lineWidth: 12, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 0) {
                        if remaining == 0 {
                            Image(systemName: "checkmark").font(.system(size: 40, weight: .bold)).foregroundStyle(.green)
                        } else {
                            Text("\(remaining)").font(.system(size: 44, weight: .bold, design: .rounded).monospacedDigit())
                            Text("s").font(.caption).foregroundStyle(.secondary)
                        }
                        Image(systemName: "arrow.counterclockwise").font(.caption).foregroundStyle(.secondary)
                    }
                }
                .frame(width: 140, height: 140)
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity)
            .accessibilityLabel(Text("Restart timer"))
        }
    }
}

// MARK: - 3. Item screen

private struct FastItemScreen: View {
    let item: FastItem
    let position: Int
    let count: Int
    @Binding var payload: CRSRFastPayload
    let showArousal: () -> Void
    let next: () -> Void

    private var result: FastItemResult { payload.session.result(for: item) }
    private var derived: FastItemResult? { payload.trials.derived(item) }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    Text(CRSRFast.shortPrompt(item))
                        .font(.callout).foregroundStyle(.secondary)
                    if usesResponseWindow {
                        CountdownRing(seconds: 10, idle: "Give the stimulus, then tap: 10 s window",
                                      running: "Watch for a response…", done: "10 s over – mark the trial")
                    }
                    TrialArea(item: item, trials: $payload.trials)
                    if showsAnytimeBar { AnytimeBar(trials: $payload.trials) }
                }
                .padding()
            }
            bottomBar
        }
    }

    private var usesResponseWindow: Bool {
        item.id != CRSRFast.automaticMotor.id
    }

    private var showsAnytimeBar: Bool {
        item.kind == .core && item.id != CRSRFast.automaticMotor.id && item.id != CRSRFast.intelligibleExpression.id
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: item.systemImage)
                .font(.title)
                .foregroundStyle(OnFill(item.sign.color))
                .frame(width: 56, height: 56)
                .background(item.sign.color, in: RoundedRectangle(cornerRadius: Bedside.corner))
            VStack(alignment: .leading, spacing: 4) {
                Group {
                    if item.kind == .core { Text("Item \(position) of \(count)") }
                    else { Text("Supplementary \(position) of \(count)") }
                }
                .font(.caption).foregroundStyle(.secondary)
                Text(item.title).font(.title3.bold())
                Text(item.sign.marker).font(.caption.bold())
                    .padding(.horizontal, 8).padding(.vertical, 2)
                    .foregroundStyle(item.sign.color)
                    .background(item.sign.color.opacity(0.15), in: Capsule())
            }
            Spacer()
            VStack(spacing: 10) {
                InfoButton(title: item.title, guide: item.guide)
                Button(action: showArousal) {
                    Image(systemName: "eye.slash.fill").font(.title3)
                }
                .tint(.orange)
                .accessibilityLabel(Text("Eyes closed: arousal facilitation"))
            }
        }
        .onChange(of: payload.trials.objectUseNeuromuscular) { _, on in
            if !on, payload.session.result(for: CRSRFast.functionalObjectUse) == .unableToTest {
                payload.session.results[CRSRFast.functionalObjectUse.id] = .notTested
                payload.applyTrials()
            }
        }
    }

    private var bottomBar: some View {
        BottomBar {
            HStack(spacing: 8) {
                ResultBadge(result: result)
                Spacer()
                if derived == nil && result != .present {
                    Button {
                        setResult(result == .absent ? .notTested : .absent)
                    } label: { Text("Not observed").frame(minHeight: 36) }
                        .buttonStyle(.bordered).tint(result == .absent ? .gray : .accentColor)
                }
                Button {
                    setResult(result == .unableToTest ? .notTested : .unableToTest)
                } label: { Text("Can't test").frame(minHeight: 36) }
                    .buttonStyle(.bordered).tint(result == .unableToTest ? .gray : .accentColor)
            }
            PrimaryButton(title: result == .present && item.kind == .core ? LocalizedStringKey("Present – see result") : LocalizedStringKey("Next"),
                          systemImage: result == .present ? "checkmark.circle.fill" : "arrow.right",
                          tint: result == .present ? .green : .accentColor, action: next)
                .disabled(result == .notTested)
        }
    }

    private func setResult(_ r: FastItemResult) {
        payload.session.results[item.id] = r
        payload.applyTrials()
    }
}

/// Tap-to-score trial grid for each item.
private struct TrialArea: View {
    let item: FastItem
    @Binding var trials: FastTrials

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            switch item.id {
            case CRSRFast.commandFollowing.id:
                TrialLegend()
                ForEach(0..<2, id: \.self) { c in
                    VStack(alignment: .leading, spacing: 6) {
                        CommandPicker(index: c, trials: $trials)
                        dots($trials.command[c], captions: ["1", "2", "3", "4"])
                    }
                }
                if trials.commandTypesClash {
                    Label("Choose 2 commands of different types (eye, limb, oral).", systemImage: "exclamationmark.triangle.fill")
                        .font(.caption).foregroundStyle(.orange)
                }
            case CRSRFast.visual.id:
                VisualLegend()
                ForEach(0..<2, id: \.self) { s in
                    HStack(spacing: 10) {
                        ForEach(0..<4, id: \.self) { d in
                            VisualDot(mark: $trials.visual[s * 4 + d], caption: ["→", "←", "↑", "↓"][d])
                        }
                    }
                }
            case CRSRFast.automaticMotor.id:
                BigCounter(title: "Automatic episodes", systemImage: "figure.wave",
                           value: $trials.automaticEpisodes, target: 2)
                Text("e.g. scratching, grabbing the sheet or tube, crossing legs – not reflexes.")
                    .font(.caption).foregroundStyle(.secondary)
            case CRSRFast.localization.id:
                TrialLegend()
                dots($trials.localization, captions: [String(localized: "Left"), String(localized: "Left"),
                                                      String(localized: "Right"), String(localized: "Right")])
            case CRSRFast.intelligibleExpression.id:
                PromptStrip(steps: [String(localized: "Voice"), String(localized: "Up"), String(localized: "Grass"),
                                    String(localized: "Up"), String(localized: "Grass")])
                WordLog(trials: $trials)
            case CRSRFast.functionalObjectUse.id:
                Label("e.g. cup and pen · object 1, object 2, then repeat", systemImage: "cup.and.saucer.fill")
                    .font(.callout).foregroundStyle(.secondary)
                TrialLegend()
                dots($trials.objectUse, captions: ["1", "2", "1", "2"])
                Toggle(isOn: $trials.objectUseNeuromuscular) {
                    Label("Can't hold the objects (neuromuscular)", systemImage: "hand.raised.slash.fill")
                }
                .font(.callout)
            default:
                if item.id == CRSRFast.functionalCommunication.id && !trials.communicationGateOpen {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Give only if there is command following or spontaneous yes/no.",
                              systemImage: "lock.fill")
                            .font(.callout.weight(.semibold)).foregroundStyle(.orange)
                        Toggle("Spontaneous yes/no seen", isOn: $trials.yesNoObserved).font(.callout)
                    }
                    .padding(10)
                    .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: Bedside.corner))
                }
                TrialLegend(correctMeans: "accurate yes/no", incorrectMeans: "clear but wrong")
                QuestionPager(trials: $trials)
                dots($trials.communication, captions: ["1", "2", "3", "4", "5", "6"])
                if item.id == CRSRFast.intentionalCommunication.id {
                    Toggle(isOn: $trials.moreThanAfterClapping) {
                        Label("More responses than after hand clapping", systemImage: "hands.clap.fill")
                    }
                    .font(.callout)
                }
            }
        }
    }

    private func dots(_ marks: Binding<[TrialMark]>, captions: [String]) -> some View {
        HStack(spacing: 10) {
            ForEach(marks.wrappedValue.indices, id: \.self) { i in
                TrialDot(mark: marks[i], caption: captions[i])
            }
        }
    }
}

private struct TrialLegend: View {
    var correctMeans: LocalizedStringKey = "correct"
    var incorrectMeans: LocalizedStringKey = "incorrect"
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Tap a circle to change its mark:", systemImage: "hand.tap.fill").font(.caption.weight(.semibold))
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) { marks }
                VStack(alignment: .leading, spacing: 6) { marks }
            }
        }
        .font(.callout)
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: Bedside.corner))
    }
    @ViewBuilder private var marks: some View {
        legend("+", .green, correctMeans)
        legend("−", .orange, incorrectMeans)
        legend("0", .gray, "no response")
    }
    private func legend(_ s: String, _ c: Color, _ t: LocalizedStringKey) -> some View {
        HStack(spacing: 4) {
            Text(verbatim: s).font(.callout.bold()).foregroundStyle(OnFill(c))
                .frame(width: 24, height: 24).background(c, in: Circle())
            Text(t).lineLimit(1).fixedSize()
        }
    }
}

private struct VisualLegend: View {
    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 4) { Image(systemName: "arrow.left.and.right").foregroundStyle(.green); Text("pursuit") }
            HStack(spacing: 4) { Image(systemName: "scope").foregroundStyle(.teal); Text("fixation > 2 s") }
            HStack(spacing: 4) { Text(verbatim: "0").bold(); Text("none") }
        }
        .font(.caption).foregroundStyle(.secondary)
    }
}

/// Behaviours that count whenever they occur (manual): automatic movements and words.
private struct AnytimeBar: View {
    @Binding var trials: FastTrials
    @State private var askWord = false
    @State private var word = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Label("Did you notice other possible signs?", systemImage: "eye.circle.fill").font(.headline)
                Text("These two signs count at any moment of the exam, not only during their own item. Tap + each time.")
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            CountTile(title: "Automatic movement", example: "e.g. scratches, grabs the sheet or tube – not a reflex",
                      systemImage: "figure.wave", count: trials.automaticEpisodes, target: 2,
                      tint: CRSRFast.automaticMotor.sign.color,
                      add: { trials.automaticEpisodes += 1 },
                      remove: { trials.automaticEpisodes = max(0, trials.automaticEpisodes - 1) })
            CountTile(title: "Understandable word", example: "2 different words, spoken, mouthed or written",
                      systemImage: "text.bubble.fill", count: trials.distinctWords, target: 2,
                      tint: CRSRFast.intelligibleExpression.sign.color,
                      add: { word = ""; askWord = true },
                      remove: { if !trials.wordLog.isEmpty { trials.wordLog.removeLast() } })
        }
        .padding(10)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: Bedside.corner))
        .alert("Word heard", isPresented: $askWord) {
            TextField("Exact word", text: $word)
            Button("Add") { if !word.trimmingCharacters(in: .whitespaces).isEmpty { trials.wordLog.append(word) } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("At least consonant–vowel–consonant ('mom' yes, 'ma' no).")
        }
    }
}

struct ResultBadge: View {
    let result: FastItemResult
    var body: some View {
        Text(result.shortLabel)
            .font(.subheadline.bold())
            .padding(.horizontal, 10).padding(.vertical, 6)
            .foregroundStyle(OnFill(result == .notTested ? nil : result.color, otherwise: .secondary))
            .background(result.color, in: Capsule())
    }
}

// MARK: - 4. Result

private struct ResultStep: View {
    @Binding var payload: CRSRFastPayload
    let go: (CRSRFastView.Step) -> Void
    let save: () -> Void

    var body: some View {
        let c = payload.classification
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    banner(c)
                    Text("Not a diagnostic device. Confirm with repeated exams and the full CRS-R.")
                        .font(.caption).foregroundStyle(.secondary)
                    if !c.advisories.isEmpty {
                        DisclosureGroup {
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(c.advisories, id: \.self) { Text($0).font(.callout) }
                            }
                            .padding(.top, 6)
                        } label: {
                            Label("Before you conclude (\(c.advisories.count))", systemImage: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange).font(.headline)
                        }
                    }
                    CompletionCodeRow(code: $payload.completionCode)
                    itemsList
                    if payload.session.stopRuleReached || payload.session.allCoreAdministered {
                        Button {
                            if let next = payload.session.nextCoreItem { go(.item(next.order - 1)) } else { go(.supplementary(0)) }
                        } label: {
                            Label("Continue with remaining / supplementary items", systemImage: "plus.circle")
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.bordered)
                    }
                    details(c)
                }
                .padding()
            }
            BottomBar {
                PrimaryButton(title: "Save", systemImage: "square.and.arrow.down.fill", action: save)
                    .disabled(payload.completionCode == nil)
                if payload.completionCode == nil {
                    Text("Set the completion code to save.").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    private func banner(_ c: Classification) -> some View {
        let color: Color = c.fastConscious == true ? .green : (c.fastConscious == false ? .orange : .gray)
        return VStack(alignment: .leading, spacing: 6) {
            Text(ratingText(c.fastConscious)).font(.largeTitle.bold())
            Text(c.category.title).font(.title3.weight(.semibold))
            Text(c.category.definition).font(.callout)
        }
        .foregroundStyle(OnFill(color))
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.gradient, in: RoundedRectangle(cornerRadius: Bedside.corner))
    }

    private var itemsList: some View {
        VStack(spacing: 6) {
            ForEach(CRSRFast.allItems) { item in
                Button {
                    if item.kind == .core { go(.item(item.order - 1)) }
                    else if let i = CRSRFast.supplementaryItems.firstIndex(of: item) { go(.supplementary(i)) }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: item.systemImage).foregroundStyle(item.sign.color).frame(width: 28)
                        Text(item.title).font(.callout).multilineTextAlignment(.leading)
                        Spacer()
                        ResultBadge(result: payload.session.result(for: item))
                    }
                    .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func details(_ c: Classification) -> some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 12) {
                LabeledContent("Eye opening") {
                    Picker("Eye opening", selection: $payload.session.arousal) {
                        ForEach(ArousalObservation.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                }
                LabeledContent("fMRI/EEG (CMD)") {
                    Picker("fMRI/EEG (CMD)", selection: $payload.cmd) {
                        ForEach(CMDStatus.allCases, id: \.self) { Text($0.label).tag($0) }
                    }
                }
                Stepper(value: $payload.arousalFacilitationCount, in: 0...20) {
                    Label("Arousal facilitation: \(payload.arousalFacilitationCount)", systemImage: "hand.raised.fill")
                }
                TextField("Notes", text: $payload.notes, axis: .vertical).textFieldStyle(.roundedBorder)
                ExaminerInline()
                ReferenceLine(ids: c.category.referenceIDs)
            }
            .padding(.top, 8)
        } label: {
            Label("Details", systemImage: "slider.horizontal.3").font(.headline)
        }
    }
}

// MARK: - Shared pieces

struct StepTitle: View {
    let icon: String
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.title).foregroundStyle(.tint).frame(width: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.title2.bold())
                Text(subtitle).font(.callout).foregroundStyle(.secondary)
            }
        }
    }
}

struct BottomBar<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.colorScheme) private var colorScheme
    var body: some View {
        VStack(spacing: 8) { content }
            .padding()
            .background(BarSurface())
            .overlay(alignment: .top) { if colorScheme == .dark { Divider() } }
    }
}

struct ExaminerInline: View {
    @AppStorage("lastExaminer") private var examiner = ""
    var body: some View {
        TextField("Examiner initials (optional)", text: $examiner).textFieldStyle(.roundedBorder)
            // A stored space would hide the placeholder.
            .onAppear { if examiner.allSatisfy(\.isWhitespace) { examiner = "" } }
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
        case .present: return String(localized: "Present")
        case .absent: return String(localized: "Absent")
        case .unableToTest: return String(localized: "Can't test")
        }
    }
    var color: Color {
        switch self {
        case .notTested: return Color(.tertiarySystemFill)
        case .present: return .green
        case .absent: return .gray
        case .unableToTest: return .orange
        }
    }
}

extension DoCLevelSign {
    var marker: String {
        switch self {
        case .mcsMinus: return String(localized: "MCS− sign")
        case .mcsPlus: return String(localized: "MCS+ sign")
        case .emergence: return String(localized: "eMCS sign")
        }
    }
}

extension Confounder {
    var systemImage: String {
        switch self {
        case .psychoactiveNotLifted: return "pills.fill"
        case .generalAnesthesia24h: return "lungs.fill"
        case .ictalEvent24h: return "bolt.fill"
        case .intubation: return "wind"
        case .fever: return "thermometer.high"
        case .underarousal: return "eye.slash.fill"
        case .neuromuscularBlockade: return "figure.fall"
        case .metabolic: return "drop.fill"
        case .hydrocephalus: return "brain.head.profile"
        case .pain: return "bandage.fill"
        case .aphasiaOrLanguage: return "character.bubble.fill"
        case .sensoryDeficit: return "ear.trianglebadge.exclamationmark"
        case .motorLimitation: return "figure.roll"
        }
    }
}

// MARK: - Usability aids (CRSR-FAST video tips)

/// Arousal Facilitation Protocol as 3 pictogram steps.
private struct AFPSteps: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                step("1", "face.smiling", "Face")
                Image(systemName: "arrow.right").foregroundStyle(.secondary)
                step("2", "person.bust", "Neck")
                Image(systemName: "arrow.right").foregroundStyle(.secondary)
                step("3", "figure.arms.open", "Shoulder")
            }
            Label("Grip the muscle at its base, roll it 3–4 times. Then the other side.", systemImage: "arrow.triangle.2.circlepath")
                .font(.callout)
            Label("Repeat whenever the eyes close ≥ 3 s or there is no response.", systemImage: "eye.slash")
                .font(.callout).foregroundStyle(.secondary)
        }
    }
    private func step(_ n: String, _ icon: String, _ title: LocalizedStringKey) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon).font(.title)
                .frame(width: 60, height: 60)
                .background(Color.orange.opacity(0.18), in: RoundedRectangle(cornerRadius: Bedside.corner))
            Text(verbatim: n).font(.caption.bold())
            Text(title).font(.caption)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Command type + preset chips + free text, for each of the 2 commands.
private struct CommandPicker: View {
    let index: Int
    @Binding var trials: FastTrials

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Picker("Type", selection: Binding(get: { trials.commandTypes[index] },
                                              set: { setType($0) })) {
                Text(verbatim: "–").tag(CommandType?.none)
                ForEach(CommandType.allCases, id: \.self) { Text($0.label).tag(Optional($0)) }
            }
            .pickerStyle(.segmented)
            if let type = trials.commandTypes[index] {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(type.presets, id: \.self) { preset in
                            Button(preset) { trials.commandNames[index] = preset }
                                .buttonStyle(.bordered)
                                .tint(trials.commandNames[index] == preset ? .accentColor : .secondary)
                                .font(.callout)
                        }
                    }
                }
            }
            TextField(index == 0 ? LocalizedStringKey("Command 1 (e.g. look up)") : LocalizedStringKey("Command 2 (e.g. open mouth)"),
                      text: $trials.commandNames[index])
                .textFieldStyle(.roundedBorder)
        }
    }

    /// A ready-made command of another type is cleared, so "Oral" cannot keep showing "Touch your nose".
    private func setType(_ type: CommandType?) {
        let name = trials.commandNames[index]
        if type != trials.commandTypes[index], CommandType.allCases.contains(where: { $0 != type && $0.presets.contains(name) }) {
            trials.commandNames[index] = ""
        }
        trials.commandTypes[index] = type
    }
}

/// Exact words heard for Item 5 (2 different C-V-C words needed).
private struct WordLog: View {
    @Binding var trials: FastTrials
    @State private var word = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Different words", systemImage: "text.bubble.fill").font(.headline)
                Spacer()
                Text(verbatim: "\(trials.distinctWords) / 2").font(.title2.bold().monospacedDigit())
                    .foregroundStyle(trials.wordEvidence >= 2 ? Color.green : Color.primary)
            }
            HStack {
                TextField("Exact word heard", text: $word)
                    .textFieldStyle(.roundedBorder)
                    .textInputAutocapitalization(.never)
                    .onSubmit(add)
                Button(action: add) { Image(systemName: "plus.circle.fill").font(.title2) }
                    .disabled(word.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            if !trials.wordLog.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(trials.wordLog.indices, id: \.self) { i in
                            Button { trials.wordLog.remove(at: i) } label: {
                                Label(trials.wordLog[i], systemImage: "xmark.circle.fill")
                            }
                            .buttonStyle(.bordered).font(.callout)
                        }
                    }
                }
            }
            Text("C-V-C: 'mom' yes, 'ma' no. Mouthed, written or alphabet board count. Spontaneous words count too.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private func add() {
        let w = word.trimmingCharacters(in: .whitespaces)
        guard !w.isEmpty else { return }
        trials.wordLog.append(w)
        word = ""
    }
}

/// Situational questions one at a time, with 3 big answer buttons.
private struct QuestionPager: View {
    @Binding var trials: FastTrials

    private var current: Int? { trials.communication.firstIndex(of: .none) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker("Question set", selection: $trials.communicationSet) {
                ForEach(QuestionSet.allCases, id: \.self) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            if let i = current {
                Text(verbatim: "\(i + 1) / 6").font(.caption).foregroundStyle(.secondary)
                Text(trials.communicationSet.questions[i])
                    .font(.title3.weight(.semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: Bedside.corner))
                HStack(spacing: 8) {
                    answer("+", "Accurate", .green, .correct, i)
                    answer("−", "Clear but wrong", .orange, .incorrect, i)
                    answer("0", "No response", .gray, .noResponse, i)
                }
            } else {
                Label("All 6 questions answered. Tap a circle to change.", systemImage: "checkmark.circle.fill")
                    .font(.callout).foregroundStyle(.green)
            }
        }
    }

    private func answer(_ symbol: String, _ title: LocalizedStringKey, _ color: Color, _ mark: TrialMark, _ i: Int) -> some View {
        Button { trials.communication[i] = mark } label: {
            VStack(spacing: 2) {
                Text(verbatim: symbol).font(.title.bold())
                Text(title).font(.caption).lineLimit(2).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, minHeight: Bedside.tapHeight + 10)
            .foregroundStyle(OnFill(color))
            .background(color, in: RoundedRectangle(cornerRadius: Bedside.corner))
        }
        .buttonStyle(.plain)
    }
}

/// Completion code: shown on the result screen and required before saving.
private struct CompletionCodeRow: View {
    @Binding var code: CompletionCode?
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Completion code", systemImage: code == nil ? "exclamationmark.circle.fill" : "checkmark.seal.fill")
                .font(.headline)
                .foregroundStyle(code == nil ? Color.orange : (code?.isValid == true ? Color.green : Color.orange))
            Picker("Completion code", selection: $code) {
                Text("Not set").tag(CompletionCode?.none)
                ForEach(CompletionCode.allCases) { Text($0.label).tag(Optional($0)) }
            }
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(10)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: Bedside.corner))
    }
}

/// Order of the verbal prompts for Item 5.
private struct PromptStrip: View {
    let steps: [String]
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(steps.indices, id: \.self) { i in
                    if i > 0 { Image(systemName: "arrow.right").font(.caption).foregroundStyle(.secondary) }
                    Text(verbatim: steps[i])
                        .font(.callout.weight(.semibold))
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(Color(.secondarySystemBackground), in: Capsule())
                }
            }
        }
    }
}
