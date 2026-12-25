import SwiftUI
import SwiftData
import NeuroCore

/// RASS on a slider, then the CAM-ICU as a visual path: 1 AND 2 AND (3 OR 4).
/// Scoring stays in CAMICUInput; this screen only collects the answers.
struct SedationDeliriumView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""
    @State private var payload = SedationDeliriumPayload()
    @State private var letterErrors: Set<Int> = []
    @State private var lettersFinished = false
    /// Answers to the 4 questions and the command (true = correct).
    @State private var thinking: [Bool?] = Array(repeating: nil, count: CAMICU.thinkingQuestions.count + 1)

    private var cam: CAMICUInput { payload.cam }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                CAMCard(title: "RASS", systemImage: "bed.double.fill", state: nil) {
                    RASSSteps(value: cam.rass)
                    RASSSlider(value: $payload.cam.rass)
                    HelpDisclosure(guide: RASS.item.guide)
                }
                CAMCard(title: "Sedatives / analgesics running", systemImage: "pills.fill", state: nil) {
                    DrugPicker(text: $payload.sedatives, placeholder: "Drug, dose, time of last change",
                               drugs: ICUDrug.sedativesAnalgesics)
                }
                if cam.result == .unableToAssess {
                    Label("RASS −4 or −5: CAM-ICU cannot be assessed. Reassess later.", systemImage: "nosign")
                        .font(.callout.weight(.semibold))
                        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.indigo.opacity(0.15), in: RoundedRectangle(cornerRadius: Bedside.corner))
                } else if cam.rass != nil {
                    Text(verbatim: "CAM-ICU").font(.title2.bold())
                    CAMPath(cam: cam)
                    camCards
                }
                ExaminerInline()
                ReferenceLine(ids: ["sessler2002", "ely2001", "camIcuItalian"])
            }
            .padding()
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { resultBar }
        .onChange(of: letterErrors) { recordLetters() }
        .onChange(of: lettersFinished) { recordLetters() }
        .onChange(of: thinking) {
            let errors = thinking.filter { $0 == false }.count
            payload.cam.thinkingErrors = CAMICU.recordedErrors(errors, finished: !thinking.contains(nil), limit: 1)
        }
        .navigationTitle("RASS + CAM-ICU")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    LocalStore.save(payload, module: .sedationDelirium, summary: payload.summary,
                                    examiner: examiner, patient: patient, context: context)
                    dismiss()
                }.disabled(cam.rass == nil)
            }
        }
    }

    private func recordLetters() {
        payload.cam.attentionErrors = CAMICU.recordedErrors(letterErrors.count, finished: lettersFinished, limit: 2)
    }

    private var resultBar: some View {
        let (color, icon): (Color, String) = switch cam.result {
        case .positive: (.red, "exclamationmark.triangle.fill")
        case .negative: (.green, "checkmark.circle.fill")
        case .unableToAssess: (.indigo, "nosign")
        case .incomplete: (.gray, "hourglass")
        }
        return Label(payload.summary, systemImage: icon)
            .font(.callout.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(color)
            .padding(.horizontal)
            .background(color.opacity(0.15)).background(BarSurface())
    }

    @ViewBuilder private var camCards: some View {
        CAMCard(title: "Feature 1 – Acute onset or fluctuating course", systemImage: "waveform.path.ecg",
                state: cam.acuteChangeOrFluctuation) {
            Text("Different from usual, or changing over the last 24 h?").font(.callout)
            HStack(spacing: 8) {
                ChoiceTile(title: String(localized: "Yes"), selected: cam.acuteChangeOrFluctuation == true, tint: .red) {
                    payload.cam.acuteChangeOrFluctuation = cam.acuteChangeOrFluctuation == true ? nil : true
                }
                ChoiceTile(title: String(localized: "No"), selected: cam.acuteChangeOrFluctuation == false, tint: .green) {
                    payload.cam.acuteChangeOrFluctuation = cam.acuteChangeOrFluctuation == false ? nil : false
                }
            }
            HelpDisclosure(guide: CAMICU.feature1Guide)
        }
        if cam.acuteChangeOrFluctuation == true {
            CAMCard(title: "Feature 2 – Inattention (> 2 errors)", systemImage: "ear.fill", state: cam.feature2) {
                Label("Squeeze my hand when you hear the letter A.", systemImage: "hand.raised.fill").font(.callout)
                Text("Read one letter every 3 seconds. Tap each letter the patient gets wrong.")
                    .font(.caption).foregroundStyle(.secondary)
                letterGrid
                HStack {
                    Text("Errors: \(String(letterErrors.count))").font(.headline.monospacedDigit())
                    Spacer()
                    Button { lettersFinished.toggle() } label: {
                        Label("Test finished", systemImage: lettersFinished ? "checkmark.circle.fill" : "circle")
                            .frame(minHeight: 36)
                    }
                    .buttonStyle(.bordered).tint(lettersFinished ? .green : .accentColor)
                }
                HelpDisclosure(guide: CAMICU.feature2Guide)
            }
        }
        if cam.acuteChangeOrFluctuation == true && cam.feature2 == true {
            CAMCard(title: "Feature 3 – Altered level of consciousness", systemImage: "eye.fill", state: cam.feature3) {
                if cam.feature3 == true { Text("Present (RASS ≠ 0)") } else { Text("Absent (RASS 0) – test Feature 4") }
            }
            if cam.feature3 == false {
                CAMCard(title: "Feature 4 – Disorganised thinking (> 1 error)", systemImage: "brain.head.profile", state: cam.feature4) {
                    ForEach(CAMICU.thinkingQuestions.indices, id: \.self) { i in
                        let q = CAMICU.thinkingQuestions[i]
                        answerRow(i, title: q.text,
                                  hint: q.expected ? String(localized: "Correct answer: yes") : String(localized: "Correct answer: no"))
                    }
                    answerRow(CAMICU.thinkingQuestions.count, title: String(localized: "Hold up this many fingers"),
                              hint: String(localized: "Show 2 fingers, then ask for the same with the other hand without showing them. If both arms cannot move: 'Add one more finger'"))
                    HelpDisclosure(guide: CAMICU.feature4Guide)
                }
            }
        }
    }

    private var letterGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 6) {
            ForEach(CAMICU.attentionLetters.indices, id: \.self) { i in
                let letter = CAMICU.attentionLetters[i], wrong = letterErrors.contains(i)
                Button { if wrong { letterErrors.remove(i) } else { letterErrors.insert(i) } } label: {
                    VStack(spacing: 2) {
                        Text(verbatim: letter).font(.title2.bold())
                        Image(systemName: wrong ? "xmark" : (letter == "A" ? "hand.raised.fill" : "minus")).font(.caption)
                    }
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .foregroundStyle(wrong ? Color.white : Color.primary)
                    .background(wrong ? Color.red : (letter == "A" ? Color.accentColor.opacity(0.2) : Color(.tertiarySystemFill)),
                                in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: letter))
                .accessibilityValue(wrong ? Text("Error") : Text("Correct"))
            }
        }
    }

    private func answerRow(_ i: Int, title: String, hint: String) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.callout.weight(.semibold))
                Text(hint).font(.caption).foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            mark(i, true, "checkmark", .green, Text("Correct"))
            mark(i, false, "xmark", .red, Text("Error"))
        }
    }

    private func mark(_ i: Int, _ value: Bool, _ icon: String, _ color: Color, _ label: Text) -> some View {
        let on = thinking[i] == value
        return Button { thinking[i] = on ? nil : value } label: {
            Image(systemName: icon).font(.headline)
                .frame(width: 44, height: 44)
                .foregroundStyle(OnFill(on ? color : nil, otherwise: color))
                .background(on ? color : color.opacity(0.15), in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Card with an icon, a title and, for CAM-ICU features, a present / absent badge.
private struct CAMCard<Content: View>: View {
    let title: LocalizedStringKey
    let systemImage: String
    let state: Bool?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Label(title, systemImage: systemImage).font(.headline)
                Spacer(minLength: 4)
                if let state {
                    Text(state ? "Present" : "Absent").font(.caption.bold()).fixedSize()
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .foregroundStyle(OnFill(state ? .red : .green))
                        .background(state ? Color.red : Color.green, in: Capsule())
                }
            }
            content
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(RoundedRectangle(cornerRadius: Bedside.corner).stroke(Color(.separator)))
    }
}

/// The CAM-ICU rule at a glance: 1 + 2 + (3 or 4) = delirium, each coloured as it is answered.
private struct CAMPath: View {
    let cam: CAMICUInput
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                dot("1", cam.acuteChangeOrFluctuation)
                Image(systemName: "plus")
                dot("2", cam.feature2)
                Image(systemName: "plus")
                HStack(spacing: 6) {
                    dot("3", cam.feature3)
                    Text("or")
                    dot("4", cam.feature4)
                }
                .padding(5)
                .overlay(Capsule().stroke(Color.secondary, style: StrokeStyle(lineWidth: 1, dash: [4])))
                Image(systemName: "equal")
                Text("delirium").bold()
            }
            .font(.callout).lineLimit(1).minimumScaleFactor(0.7)
            HStack(spacing: 12) {
                Label("Present", systemImage: "circle.fill").foregroundStyle(.red)
                Label("Absent", systemImage: "circle.fill").foregroundStyle(.green)
                Label("To do", systemImage: "circle").foregroundStyle(.secondary)
            }
            .font(.caption)
        }
    }
    private func dot(_ n: String, _ state: Bool?) -> some View {
        Text(verbatim: n).font(.headline)
            .frame(width: 36, height: 36)
            .foregroundStyle(OnFill(state.map { $0 ? .red : .green }))
            .background(state.map { $0 ? Color.red : Color.green } ?? Color(.tertiarySystemFill), in: Circle())
    }
}

private struct HelpDisclosure: View {
    let guide: HelpGuide
    var body: some View {
        DisclosureGroup("How to test") { HelpGuideBody(guide: guide).padding(.top, 6) }.font(.callout)
    }
}

struct PostAnoxicView: View {
    let patient: Patient
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("lastExaminer") private var examiner = ""
    @State private var payload = PostAnoxicPayload()
    @State private var showAbout = false
    @State private var showConfounders = false

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ROSCTimeline(hours: $payload.hoursSinceROSC)

                // Entry criteria: three taps.
                SectionHeader(title: "Entry criteria", systemImage: "door.left.hand.open")
                HStack(spacing: 10) {
                    EntryTile(title: "Unconscious", systemImage: "moon.zzz.fill",
                              lockedNote: payload.gcsMotor == 6 ? "Not compatible with M6" : nil,
                              on: Binding(get: { payload.isUnconscious }, set: { payload.unconscious = $0 }))
                    EntryTile(title: "Confounders excluded", systemImage: "checkmark.shield.fill", on: $payload.confoundersExcluded)
                        .overlay(alignment: .topTrailing) {
                            Button { showConfounders = true } label: { Image(systemName: "info.circle") }
                                .padding(8).accessibilityLabel(Text("Major confounders"))
                                .foregroundStyle(OnFill(payload.confoundersExcluded ? .accentColor : nil, otherwise: .accentColor))
                        }
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("GCS motor").font(.callout.weight(.semibold))
                    HStack(spacing: 6) {
                        ForEach(1...6, id: \.self) { m in
                            Button { payload.gcsMotor = m } label: {
                                Text(verbatim: "M\(m)").font(.headline).monospacedDigit()
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .foregroundStyle(payload.gcsMotor == m ? AnyShapeStyle(OnFill(m == 6 ? .gray : .accentColor)) : AnyShapeStyle(.primary))
                                    .background(payload.gcsMotor == m ? (m == 6 ? Color.gray : Color.accentColor) : Color(.tertiarySystemFill),
                                                in: RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    Text("M ≤ 5 = comatose for this algorithm · M6 obeys commands").font(.caption).foregroundStyle(.secondary)
                }

                // Unfavourable signs.
                HStack {
                    SectionHeader(title: "Unfavourable signs", systemImage: "arrow.down.circle.fill", tint: .red)
                    Spacer()
                    CountBadge(count: payload.countedUnfavourable.count, target: 2, tint: .red)
                }
                Text("2 or more → poor outcome very likely").font(.caption).foregroundStyle(.secondary)
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(PostAnoxic.Unfavourable.allCases) { s in
                        SignCard(title: s.shortTitle, systemImage: s.systemImage, window: s.window, fullText: s.label, detail: s.detail,
                                 tint: .red, available: s.isAvailable(hoursSinceROSC: payload.hoursSinceROSC),
                                 earliestHours: s.earliestHours,
                                 excludedBy: payload.exclusion(of: s)?.shortTitle,
                                 on: Binding(get: { payload.unfavourable.contains(s) },
                                             set: { payload.set(s, $0) }))
                    }
                }

                // Favourable signs.
                HStack {
                    SectionHeader(title: "Favourable signs", systemImage: "arrow.up.circle.fill", tint: .green)
                    Spacer()
                    CountBadge(count: payload.countedFavourable.count, target: 1, tint: .green)
                }
                Text("Any → good outcome likely (if fewer than 2 unfavourable)").font(.caption).foregroundStyle(.secondary)
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(PostAnoxic.Favourable.allCases) { s in
                        SignCard(title: s.shortTitle, systemImage: s.systemImage, window: s.window, fullText: s.label, detail: nil,
                                 tint: .green, available: s.isAvailable(hoursSinceROSC: payload.hoursSinceROSC),
                                 earliestHours: s.earliestHours,
                                 automatic: s == .gcsMotor4or5,
                                 excludedBy: payload.exclusion(of: s)?.shortTitle,
                                 on: Binding(get: { payload.countedFavourable.contains(s) },
                                             set: { payload.set(s, $0) }))
                    }
                }

                OutcomeCard(outcome: payload.outcome, advisories: payload.advisories)

                TextField("Notes", text: $payload.notes, axis: .vertical).textFieldStyle(.roundedBorder)
                ExaminerInline()
                ReferenceLine(ids: ["nolan2025"])
            }
            .padding()
        }
        .oledBackground()
        .navigationTitle("Post-anoxic coma")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showAbout = true } label: { Image(systemName: "info.circle") }
                    .accessibilityLabel(Text("About this checklist"))
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    LocalStore.save(payload, module: .postAnoxic, summary: payload.summary,
                                    examiner: examiner, patient: patient, context: context)
                    dismiss()
                }
            }
        }
        .alert("About this checklist", isPresented: $showAbout) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Checklist reproducing the ERC-ESICM 2025 algorithm for patients comatose after cardiac arrest. It predicts neurological outcome only and does not account for extracerebral factors. It is not a decision rule for withdrawal of treatment.")
        }
        .alert("Major confounders", isPresented: $showConfounders) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(PostAnoxic.confounders.joined(separator: " · "))
        }
    }
}

// MARK: - Post-anoxic visuals

/// Hours since ROSC: big number, −/+ 6 h, quick picks, and a 0–96 h line with the 24/48/72 h milestones.
private struct ROSCTimeline: View {
    @Binding var hours: Int
    private let maxShown = 96.0
    private let marks: [(h: Int, label: LocalizedStringKey)] = [(24, "SSEP · EEG"), (48, "NSE · MRI"), (72, "Reflexes · conclusion")]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Label("Since ROSC", systemImage: "clock.arrow.circlepath").font(.headline)
                Spacer()
                Text(verbatim: "\(hours) h").font(.largeTitle.bold()).monospacedDigit()
                    .foregroundStyle(tint)
            }
            GeometryReader { geo in
                let w = geo.size.width
                ZStack(alignment: .topLeading) {
                    Capsule().fill(Color(.systemFill)).frame(width: w, height: 10).position(x: w / 2, y: 10)
                    let filled = max(10, w * min(Double(hours), maxShown) / maxShown)
                    Capsule().fill(tint).frame(width: filled, height: 10).position(x: filled / 2, y: 10)
                    ForEach(marks, id: \.h) { m in
                        let x = w * Double(m.h) / maxShown
                        Circle().fill(hours >= m.h ? tint : Color(.systemGray3))
                            .overlay(Circle().stroke(Color(.systemBackground), lineWidth: 2))
                            .frame(width: 18, height: 18).position(x: x, y: 10)
                        VStack(spacing: 1) {
                            Text(verbatim: "\(m.h) h").font(.caption.bold())
                            Text(m.label).font(.caption2).foregroundStyle(.secondary)
                                .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
                        }
                        .frame(width: w / 4 - 4, height: 46, alignment: .top)
                        .position(x: x, y: 24 + 23)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture { p in set(p.x / w) }
                // Sideways drags only: scrolling the page over the line must not change the hours.
                .gesture(DragGesture(minimumDistance: 10).onChanged { g in
                    if abs(g.translation.width) > abs(g.translation.height) { set(g.location.x / w) }
                })
            }
            .frame(height: 72)
            HStack(spacing: 6) {
                chip(selected: false, label: "6 hours less") { hours = max(0, hours - 6) } content: { Image(systemName: "minus") }
                ForEach([24, 48, 72, 96], id: \.self) { h in
                    chip(selected: hours == h, label: "\(h) h") { hours = h } content: { Text(verbatim: "\(h)").monospacedDigit() }
                }
                chip(selected: false, label: "6 hours more") { hours = min(336, hours + 6) } content: { Image(systemName: "plus") }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: Bedside.corner))
        .sensoryFeedback(.selection, trigger: hours)
    }

    private var tint: Color { hours >= 72 ? .green : .orange }

    private func set(_ fraction: Double) {
        let h = Int((min(max(fraction, 0), 1) * maxShown / 6).rounded()) * 6
        if h != hours { hours = h }
    }

    private func chip(selected: Bool, label: LocalizedStringKey, action: @escaping () -> Void,
                      @ViewBuilder content: () -> some View) -> some View {
        Button(action: action) {
            content().font(.headline).lineLimit(1).minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, minHeight: 44)
                .foregroundStyle(OnFill(selected ? .accentColor : nil))
                .background(selected ? Color.accentColor : Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct SectionHeader: View {
    let title: LocalizedStringKey
    let systemImage: String
    var tint: Color = .accentColor
    var body: some View {
        Label(title, systemImage: systemImage).font(.title3.bold()).foregroundStyle(tint == .accentColor ? Color.primary : tint)
    }
}

private struct CountBadge: View {
    let count: Int
    let target: Int
    let tint: Color
    var body: some View {
        Text(verbatim: "\(count)").font(.title2.bold()).monospacedDigit()
            .frame(minWidth: 44, minHeight: 36)
            .foregroundStyle(count >= target ? AnyShapeStyle(OnFill(tint)) : AnyShapeStyle(tint))
            .background(count >= target ? tint : tint.opacity(0.15), in: Capsule())
    }
}

private struct EntryTile: View {
    let title: LocalizedStringKey
    let systemImage: String
    /// Why the tile cannot be switched on (nil = free).
    var lockedNote: LocalizedStringKey? = nil
    @Binding var on: Bool
    var body: some View {
        Button { on.toggle() } label: {
            VStack(spacing: 6) {
                Image(systemName: lockedNote != nil ? "lock.fill" : (on ? systemImage : "circle.dashed")).font(.title2)
                Text(title).font(.callout.weight(.semibold)).multilineTextAlignment(.center).lineLimit(2)
                if let lockedNote { Text(lockedNote).font(.caption).multilineTextAlignment(.center) }
            }
            .frame(maxWidth: .infinity, minHeight: 84)
            .foregroundStyle(on ? AnyShapeStyle(OnFill(.accentColor)) : AnyShapeStyle(.primary))
            .background(on ? Color.accentColor : Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: Bedside.corner))
        }
        .buttonStyle(.plain)
        .disabled(lockedNote != nil)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// One sign as a tappable card: icon, short title, time window; greyed with a clock before its window opens,
/// or with a lock when the opposite finding is already recorded.
private struct SignCard: View {
    let title: LocalizedStringKey
    let systemImage: String
    let window: LocalizedStringKey
    let fullText: String
    let detail: String?
    let tint: Color
    let available: Bool
    let earliestHours: Int
    var automatic = false   // set by another control, not by tapping the card
    var excludedBy: LocalizedStringKey? = nil   // short title of the opposite finding already recorded
    @Binding var on: Bool
    @State private var showInfo = false

    private var selected: Bool { available && on }
    private var free: Bool { available && (excludedBy == nil || on) }

    var body: some View {
        Button { if free && !automatic { on.toggle() } } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: available ? systemImage : "clock.fill").font(.title2)
                        .foregroundStyle(OnFill(selected ? tint : nil, otherwise: available ? .primary : .orange))
                    Spacer()
                    Image(systemName: selected ? "checkmark.circle.fill" : (free ? "circle" : "lock.fill")).font(.title3)
                }
                Text(title).font(.callout.weight(.semibold)).multilineTextAlignment(.leading)
                    .lineLimit(3).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Group {
                    if available, !free, let excludedBy {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Not compatible with:").font(.caption)
                            Text(excludedBy).font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(Color.primary).multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    } else if available {
                        Text(window).font(.caption.weight(.semibold)).opacity(0.85)
                    } else {
                        Text("From \(earliestHours) h").font(.callout.weight(.bold)).foregroundStyle(Color.primary)
                    }
                }
                .padding(.trailing, 26)   // room for the (i) button
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 128, alignment: .topLeading)
            .foregroundStyle(selected ? AnyShapeStyle(OnFill(tint)) : AnyShapeStyle(free ? Color.primary : Color.secondary))
            .background(selected ? tint : (free ? tint.opacity(0.12) : Color(.tertiarySystemFill)),
                        in: RoundedRectangle(cornerRadius: Bedside.corner))
            .overlay(RoundedRectangle(cornerRadius: Bedside.corner).stroke(tint.opacity(free && !selected ? 0.5 : 0), lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottomTrailing) {
            Button { showInfo = true } label: { Image(systemName: "info.circle").padding(10) }
                .foregroundStyle(selected ? AnyShapeStyle(OnFill(tint)) : AnyShapeStyle(Color.accentColor))
                .accessibilityLabel(Text("Details"))
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .alert(Text(title), isPresented: $showInfo) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(detail.map { "\(fullText)\n\n\($0)" } ?? fullText)
        }
    }
}

private struct OutcomeCard: View {
    let outcome: PostAnoxic.Outcome
    let advisories: [String]
    private var tint: Color {
        switch outcome {
        case .poorVeryLikely: return .red
        case .goodLikely: return .green
        case .indeterminate: return .orange
        case .notEligible: return .gray
        }
    }
    private var icon: String {
        switch outcome {
        case .poorVeryLikely: return "arrow.down.circle.fill"
        case .goodLikely: return "arrow.up.circle.fill"
        case .indeterminate: return "questionmark.circle.fill"
        case .notEligible: return "hourglass"
        }
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(outcome.title, systemImage: icon).font(.title3.bold())
                .foregroundStyle(OnFill(tint))
                .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(tint, in: RoundedRectangle(cornerRadius: Bedside.corner))
            ForEach(advisories, id: \.self) {
                Label($0, systemImage: "exclamationmark.triangle").font(.callout)
            }
        }
    }
}

extension PostAnoxic.Unfavourable {
    var shortTitle: LocalizedStringKey {
        switch self {
        case .noPupillaryAndCornealReflexes: return "No pupillary + corneal reflexes"
        case .bilateralAbsentN20: return "Bilateral absent N20 (SSEP)"
        case .suppressedEEG: return "EEG suppression / burst-suppression"
        case .highNSE: return "NSE > 60 µg/L"
        case .statusMyoclonus: return "Status myoclonus"
        case .diffuseAnoxicInjuryImaging: return "Diffuse HIBI on CT / MRI"
        }
    }
    var systemImage: String {
        switch self {
        case .noPupillaryAndCornealReflexes: return "eye.slash.fill"
        case .bilateralAbsentN20: return "waveform.path.ecg"
        case .suppressedEEG: return "waveform.path"
        case .highNSE: return "testtube.2"
        case .statusMyoclonus: return "bolt.fill"
        case .diffuseAnoxicInjuryImaging: return "brain.head.profile"
        }
    }
    var window: LocalizedStringKey {
        switch self {
        case .noPupillaryAndCornealReflexes: return "≥ 72 h"
        case .bilateralAbsentN20, .suppressedEEG: return "≥ 24 h"
        case .highNSE: return "48 h and/or 72 h"
        case .statusMyoclonus: return "≤ 72 h"
        case .diffuseAnoxicInjuryImaging: return "CT any time · MRI > 2 days"
        }
    }
}

extension PostAnoxic.Favourable {
    var shortTitle: LocalizedStringKey {
        switch self {
        case .gcsMotor4or5: return "GCS-M 4 or 5"
        case .continuousNormalVoltageEEG: return "Continuous normal-voltage EEG"
        case .lowNSE: return "NSE ≤ 17 µg/L"
        case .noDiffusionChangesMRI: return "No diffusion changes on MRI"
        }
    }
    var systemImage: String {
        switch self {
        case .gcsMotor4or5: return "hand.raised.fill"
        case .continuousNormalVoltageEEG: return "waveform"
        case .lowNSE: return "testtube.2"
        case .noDiffusionChangesMRI: return "brain"
        }
    }
    var window: LocalizedStringKey {
        switch self {
        case .gcsMotor4or5: return "Set by GCS motor"
        case .continuousNormalVoltageEEG, .lowNSE: return "≤ 72 h"
        case .noDiffusionChangesMRI: return "2–7 days"
        }
    }
}
