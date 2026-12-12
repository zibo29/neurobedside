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

    var body: some View {
        Form {
            Section {
                Text("Checklist reproducing the ERC-ESICM 2025 algorithm for patients comatose after cardiac arrest. It predicts neurological outcome only and does not account for extracerebral factors. It is not a decision rule for withdrawal of treatment.")
                    .font(.callout)
            }
            Section("Entry criteria") {
                Stepper("Hours since ROSC: \(payload.hoursSinceROSC)", value: $payload.hoursSinceROSC, in: 0...336, step: 12)
                Toggle("Unconscious", isOn: $payload.unconscious)
                Stepper("GCS motor: \(payload.gcsMotor)", value: $payload.gcsMotor, in: 1...6)
                Toggle("Major confounders excluded", isOn: $payload.confoundersExcluded)
                Text(PostAnoxic.confounders.joined(separator: " · ")).font(.caption).foregroundStyle(.secondary)
            }
            Section {
                ForEach(PostAnoxic.Unfavourable.allCases) { sign in
                    let open = sign.isAvailable(hoursSinceROSC: payload.hoursSinceROSC)
                    Toggle(isOn: Binding(
                        get: { open && payload.unfavourable.contains(sign) },
                        set: { if $0 { payload.unfavourable.insert(sign) } else { payload.unfavourable.remove(sign) } })) {
                        VStack(alignment: .leading) {
                            Text(sign.label)
                            Text(sign.detail).font(.caption).foregroundStyle(.secondary)
                            if !open { NotYetLabel(hours: sign.earliestHours) }
                        }
                    }
                    .disabled(!open)
                }
            } header: { Text("Unfavourable signs (≥ 2 → poor outcome very likely)") }
            Section {
                ForEach(PostAnoxic.Favourable.allCases) { sign in
                    let open = sign.isAvailable(hoursSinceROSC: payload.hoursSinceROSC)
                    Toggle(isOn: Binding(
                        get: { open && payload.favourable.contains(sign) },
                        set: { if $0 { payload.favourable.insert(sign) } else { payload.favourable.remove(sign) } })) {
                        VStack(alignment: .leading) {
                            Text(sign.label)
                            if !open { NotYetLabel(hours: sign.earliestHours) }
                        }
                    }
                    .disabled(!open)
                }
            } header: { Text("Favourable signs (any → good outcome likely)") }
            Section("Result") {
                Text(payload.outcome.title).font(.title3.bold())
                ForEach(payload.advisories, id: \.self) { Label($0, systemImage: "exclamationmark.triangle").font(.callout) }
                ReferenceLine(ids: ["nolan2025"])
            }
            Section("Notes") { TextField("Notes", text: $payload.notes, axis: .vertical) }
            ExaminerField()
        }
        .navigationTitle("Post-anoxic coma")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    LocalStore.save(payload, module: .postAnoxic, summary: payload.summary,
                                    examiner: examiner, patient: patient, context: context)
                    dismiss()
                }
            }
        }
    }
}


/// Shown under a post-anoxic sign whose time window after ROSC has not started yet.
private struct NotYetLabel: View {
    let hours: Int
    var body: some View {
        Label("Available from \(hours) h after ROSC", systemImage: "clock.badge.exclamationmark")
            .font(.caption.weight(.semibold)).foregroundStyle(.orange)
    }
}
