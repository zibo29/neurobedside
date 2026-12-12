import Foundation

/// The CRS-R behaviour that a CRSR-FAST item corresponds to, used for the CRS-R-equivalent
/// subcategory (Bodien 2022, Table 3; Giacino 2018). The CRSR-FAST itself is BINARY
/// (conscious / not conscious, Bodien 2023): the subcategory is an extra, clearly labelled inference.
public enum DoCLevelSign: String, Codable, Sendable {
    case mcsMinus   // MCS− sign (non-linguistic: fixation/pursuit, automatic motor, localisation)
    case mcsPlus    // MCS+ sign (language-related: command following, intelligible verbalisation, intentional communication)
    case emergence  // eMCS sign (functional object use, functional accurate communication)
}

public enum FastItemKind: String, Codable, Sendable {
    case core
    case supplementary
}

public struct FastItem: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let order: Int
    public let kind: FastItemKind
    public let title: String
    public let sign: DoCLevelSign
    /// Can be credited if observed spontaneously during baseline observation.
    public let creditableIfSpontaneous: Bool
    public let guide: HelpGuide
}

/// CRSR-FAST content, from the CRSR-FAST Administration and Scoring Manual (Bodien & Giacino;
/// Supplementary Information 1 to Bodien et al., Ann Neurol 2023) – read and verified 2026-12-09.
///
/// General rules (manual, Administration Guidelines 1–13):
/// - Before: review confounders, lift sedation when possible, observe spontaneous behaviour for 1 minute,
///   give the Arousal Facilitation Protocol (AFP) if eyes closed / underaroused.
/// - Items in the order of the record form; 10-s response window; score only clearly discernible responses.
/// - Stop as soon as the first behavioural sign of consciousness is detected, EXCEPT that the
///   command-following item is always administered.
/// - Suspected auditory impairment: re-administer command following and intelligible speech in writing.
/// - After: assign a Test Completion Code and record confounders.
public enum CRSRFast {
    public static let baselineObservationSeconds = 60

    public static let commandFollowing = FastItem(
        id: "fast.command", order: 1, kind: .core,
        title: tr("Reproducible movement to command"),
        sign: .mcsPlus, creditableIfSpontaneous: false,
        guide: HelpGuide(
            materials: [tr("Two common objects for object-related commands (optional)")],
            howToElicit: [
                tr("ALWAYS administer this item, even if other signs of consciousness have already been seen."),
                tr("Select at least 2 commands of different types: eye movement, limb movement, or oral movement/vocalisation."),
                tr("Examples – eye: 'Look at the [object]', 'Look away from me', 'Look up at the ceiling'; limb: 'Take the [object]', 'Kick the [object]', 'Touch your nose', 'Move your [body part]'; oral: 'Stick out your tongue', 'Say ah'."),
                tr("Give each command over 4 trials at 10-second intervals, using the same command for all 4 trials of that type."),
                tr("If hearing impairment is suspected, repeat using written commands.")
            ],
            whatCounts: [
                tr("At least 3 clearly discernible and accurate responses over 4 trials of either type of command."),
                tr("Response must occur within 10 s; later responses are noted but not scored.")
            ],
            pitfalls: [
                tr("Choose movements that are rare at rest; a frequent spontaneous movement is not a response."),
                tr("Reflex grasp is not command following."),
                tr("Score only clearly discernible responses: if in doubt, it is absent.")
            ],
            referenceIDs: ["crsrFastManual", "bodien2023", "giacino2002"]))

    public static let visual = FastItem(
        id: "fast.visual", order: 2, kind: .core,
        title: tr("Fixation / visual pursuit"),
        sign: .mcsMinus, creditableIfSpontaneous: false,
        guide: HelpGuide(
            materials: [tr("Hand-held mirror")],
            howToElicit: [
                trf("Hold the mirror %@ directly in front of the face and ask the patient to look at it.", Units.nearDistance()),
                tr("Move the mirror slowly 45° to the right and hold it there for at least 2 seconds."),
                tr("Repeat to the left of midline, above midline and below midline."),
                tr("Do the whole sequence twice.")
            ],
            whatCounts: [
                tr("Visual pursuit: the eyes follow the mirror for 45° without losing fixation on 2 occasions in any direction."),
                tr("Visual fixation: the eyes leave the initial point and re-fixate on the new location for at least 2 s, on at least 2 episodes.")
            ],
            pitfalls: [
                tr("Roving or nystagmoid eye movements are not pursuit."),
                tr("Check for ptosis, oculomotor palsy, cortical blindness (completion code 2.1).")
            ],
            referenceIDs: ["crsrFastManual", "bodien2023"]))

    public static let automaticMotor = FastItem(
        id: "fast.automatic", order: 3, kind: .core,
        title: tr("Automatic motor response"),
        sign: .mcsMinus, creditableIfSpontaneous: true,
        guide: HelpGuide(
            howToElicit: [
                tr("There is no test procedure: observe throughout the examination (baseline included)."),
                tr("Automatic motor behaviours are complex, over-learned movement sequences triggered by the environment, e.g. scratching the nose, grasping the bed rail, pulling tubes/lines, picking up objects.")
            ],
            whatCounts: [
                tr("At least 2 episodes observed during the examination, each clearly different from a reflexive response.")
            ],
            pitfalls: [
                tr("Grasp reflex, tremor, myoclonus, posturing, chewing are reflexive: do not score."),
                tr("Restlessness or agitation alone is not an automatic motor sequence.")
            ],
            referenceIDs: ["crsrFastManual", "bodien2023"]))

    public static let localization = FastItem(
        id: "fast.localization", order: 4, kind: .core,
        title: tr("Localisation to noxious stimulation"),
        sign: .mcsMinus, creditableIfSpontaneous: false,
        guide: HelpGuide(
            howToElicit: [
                tr("Check for lines, fractures, contusions or skin lesions at the site first."),
                tr("Squeeze a finger or toe between your thumb and index finger as hard as possible for about 5 s."),
                tr("2 trials on each side (4 trials). If limb range of motion is restricted, stimulate another region, e.g. chest or thigh.")
            ],
            whatCounts: [
                tr("The NON-stimulated limb locates and contacts the stimulated body part or the examiner's hand on at least 2 of 4 trials."),
                tr("May also be scored from what you see during the Arousal Facilitation Protocol.")
            ],
            pitfalls: [
                tr("Withdrawal of the stimulated limb is not localisation."),
                tr("Flexion posturing can bring the hand near the stimulus: require a goal-directed movement and contact.")
            ],
            referenceIDs: ["crsrFastManual", "bodien2023"]))

    public static let intelligibleExpression = FastItem(
        id: "fast.verbal", order: 5, kind: .core,
        title: tr("Intelligible expression"),
        sign: .mcsPlus, creditableIfSpontaneous: true,
        guide: HelpGuide(
            materials: [tr("Pen and paper or alphabet board (optional)")],
            howToElicit: [
                tr("Say: 'I would like to hear your voice.'"),
                tr("Give each prompt twice: 'The opposite of up is ___?' and 'The colour of grass is ___?'"),
                tr("If hearing impairment is suspected, present the prompts in writing.")
            ],
            whatCounts: [
                tr("Each verbalisation has at least one consonant-vowel-consonant triad ('mom' yes, 'ma' no)."),
                tr("Two different words documented by the examiner; they need not be accurate but must be fully intelligible."),
                tr("Mouthing, writing or alphabet board are acceptable."),
                tr("Spontaneous words at any time during the assessment that meet these criteria are also scored.")
            ],
            pitfalls: [
                tr("A repeated word-like sound is not two words."),
                tr("Intubated patients may still mouth or write words.")
            ],
            referenceIDs: ["crsrFastManual", "bodien2023"]))

    // MARK: Supplementary items

    public static let functionalObjectUse = FastItem(
        id: "fast.objectUse", order: 6, kind: .supplementary,
        title: tr("Functional object use"),
        sign: .emergence, creditableIfSpontaneous: false,
        guide: HelpGuide(
            materials: [tr("Two common objects (e.g. comb, cup)")],
            howToElicit: [
                tr("Place one object in the hand: 'Show me how to use a [object]'. Then the second object, same instruction."),
                tr("Repeat with the same objects: 2 trials per object, 4 trials in total.")
            ],
            whatCounts: [tr("Movements generally compatible with each object's function (e.g. comb on or near the head) on all 4 trials.")],
            pitfalls: [tr("If the patient cannot hold the object because of neuromuscular involvement, note it and do not score the item.")],
            referenceIDs: ["crsrFastManual", "bodien2023"]))

    /// Situational orientation questions of the CRSR-FAST Communication Assessment Protocol.
    public static let situationalQuestionsVisual = [
        tr("Am I touching my ear right now? (touch nose)"),
        tr("Am I touching my nose right now? (touch nose)"),
        tr("Am I touching my ear right now? (touch ear)"),
        tr("Am I touching my ear right now? (touch nose)"),
        tr("Am I touching my nose right now? (touch ear)"),
        tr("Am I touching my ear right now? (touch ear)")
    ]
    public static let situationalQuestionsAuditory = [
        tr("Am I clapping my hands right now? (do not clap)"),
        tr("Am I clapping my hands right now? (clap)"),
        tr("Am I clapping my hands right now? (clap)"),
        tr("Am I clapping my hands right now? (do not clap)"),
        tr("Am I clapping my hands right now? (clap)"),
        tr("Am I clapping my hands right now? (do not clap)")
    ]

    public static let functionalCommunication = FastItem(
        id: "fast.functionalComm", order: 7, kind: .supplementary,
        title: tr("Functional: accurate communication"),
        sign: .emergence, creditableIfSpontaneous: false,
        guide: HelpGuide(
            howToElicit: [
                tr("Administer only if there is command following or spontaneous yes/no responses."),
                tr("Ask the 6 situational orientation questions (visual set, auditory set, or both):")
            ] + situationalQuestionsVisual.map { tr("Visual") + " – " + $0 } + situationalQuestionsAuditory.map { tr("Auditory") + " – " + $0 },
            whatCounts: [tr("Clearly discernible and accurate responses within 10 s on all 6 questions of the visual or auditory set.")],
            pitfalls: [tr("Agree the yes/no code (words, nod/shake, thumbs-up) before starting.")],
            referenceIDs: ["crsrFastManual", "bodien2023"]))

    public static let intentionalCommunication = FastItem(
        id: "fast.intentionalComm", order: 8, kind: .supplementary,
        title: tr("Non-functional: intentional communication"),
        sign: .mcsPlus, creditableIfSpontaneous: false,
        guide: HelpGuide(
            howToElicit: [tr("Use the same 6 situational orientation questions.")],
            whatCounts: [
                tr("A clearly discernible communicative response (head nod/shake, thumbs-up) within 10 s on at least 2 of 6 questions, irrespective of accuracy."),
                tr("The response must occur more often after verbal prompts (questions) than after non-specific auditory stimulation (e.g. hand clapping).")
            ],
            pitfalls: [tr("Frequent spontaneous head movements: compare with the clapping control.")],
            referenceIDs: ["crsrFastManual", "bodien2023"]))

    public static let coreItems = [commandFollowing, visual, automaticMotor, localization, intelligibleExpression]
    public static let supplementaryItems = [functionalObjectUse, functionalCommunication, intentionalCommunication]
    public static let allItems = coreItems + supplementaryItems

    /// Arousal Facilitation Protocol (CRSR-FAST manual).
    public static let arousalFacilitation = HelpGuide(
        howToElicit: [
            tr("Give it any time the eyes close for ≥ 3 s and/or there is no behavioural response to verbal and tactile stimuli."),
            tr("First confirm there are no internal lines, local injuries (fractures, contusions, pressure sores) or systemic complications."),
            tr("Deep pressure on one side to the face, neck and shoulder: grasp the muscle firmly at its base between thumb and forefinger and roll it back and forth 3–4 times."),
            tr("Repeat on the other side, then resume the exam.")
        ],
        whatCounts: [
            tr("The goal is to prolong arousal (eye opening), not to score a response."),
            tr("Localisation to noxious stimulation may be scored if seen during the AFP.")
        ],
        pitfalls: [tr("Record how many times the AFP was given on the form.")],
        referenceIDs: ["crsrFastManual", "intheicu"])
}

/// Result of each CRSR-FAST item at the bedside.
public enum FastItemResult: String, Codable, CaseIterable, Sendable {
    case notTested
    case present
    case absent
    /// Could not be tested (e.g. paralysis, intubation for verbal, eye swelling).
    case unableToTest
}

/// Eye opening / arousal recorded during the exam (used to separate coma from VS/UWS).
public enum ArousalObservation: String, Codable, CaseIterable, Sendable {
    case spontaneous
    case withStimulation
    case never
    case notRecorded

    public var label: String {
        switch self {
        case .spontaneous: return tr("Eyes open spontaneously")
        case .withStimulation: return tr("Eyes open only with stimulation")
        case .never: return tr("No eye opening, even with stimulation")
        case .notRecorded: return tr("Not recorded")
        }
    }
}

/// Bedside confounders. The first six are the checkboxes of the CRSR-FAST record form (Bodien 2023, Fig. 1);
/// the rest are additional confounders listed by the 2025 ISICEM roundtable (Bodien 2025).
public enum Confounder: String, Codable, CaseIterable, Identifiable, Sendable {
    // CRSR-FAST record form
    case psychoactiveNotLifted, generalAnesthesia24h, ictalEvent24h, intubation, fever, underarousal
    // Additional (ISICEM 2025)
    case neuromuscularBlockade, metabolic, hydrocephalus, pain, aphasiaOrLanguage, sensoryDeficit, motorLimitation
    public var id: String { rawValue }
    public var isOnFastRecordForm: Bool {
        switch self {
        case .psychoactiveNotLifted, .generalAnesthesia24h, .ictalEvent24h, .intubation, .fever, .underarousal: return true
        default: return false
        }
    }
    public var label: String {
        switch self {
        case .psychoactiveNotLifted: return tr("Psychoactive agents not lifted for exam")
        case .generalAnesthesia24h: return tr("General anaesthesia within 24 h")
        case .ictalEvent24h: return tr("Ictal event within 24 h")
        case .intubation: return tr("Intubation")
        case .fever: return trf("Fever > %@ within 2 h of exam", Units.feverThreshold())
        case .underarousal: return tr("Underarousal (sustained eye closure > 3 s)")
        case .neuromuscularBlockade: return tr("Neuromuscular blockade")
        case .metabolic: return tr("Metabolic / electrolyte derangement")
        case .hydrocephalus: return tr("Acute hydrocephalus")
        case .pain: return tr("Pain")
        case .aphasiaOrLanguage: return tr("Aphasia / language barrier")
        case .sensoryDeficit: return tr("Visual or hearing deficit")
        case .motorLimitation: return tr("Physical limitation (fracture, hemiparesis, contractures)")
        }
    }
    /// Confounders that can by themselves abolish behavioural output (consciousness cannot be excluded).
    public var masksBehaviour: Bool {
        switch self {
        case .psychoactiveNotLifted, .generalAnesthesia24h, .ictalEvent24h, .neuromuscularBlockade, .underarousal: return true
        default: return false
        }
    }
}

/// Test completion codes of the CRSR-FAST record form (Bodien 2023, Fig. 1).
public enum CompletionCode: String, Codable, CaseIterable, Identifiable, Sendable {
    case completedValid = "1"
    case attemptedSensory = "2.1", attemptedAphasia = "2.2", attemptedPhysical = "2.3", attemptedLanguage = "2.4",
         attemptedInstability = "2.5", attemptedExaminerError = "2.6", attemptedLogistics = "2.7", attemptedOther = "2.8"
    case notAttemptedSensory = "3.1", notAttemptedAphasia = "3.2", notAttemptedPhysical = "3.3", notAttemptedLanguage = "3.4",
         notAttemptedInstability = "3.5", notAttemptedExaminerError = "3.6", notAttemptedLogistics = "3.7", notAttemptedOther = "3.8"
    public var id: String { rawValue }
    public var label: String {
        let reason: String
        switch self {
        case .completedValid: return tr("1 – Completed in full, in person – results valid")
        case .attemptedSensory, .notAttemptedSensory: reason = tr("impaired sensory function")
        case .attemptedAphasia, .notAttemptedAphasia: reason = tr("aphasia")
        case .attemptedPhysical, .notAttemptedPhysical: reason = tr("physical limitation")
        case .attemptedLanguage, .notAttemptedLanguage: reason = tr("primary language barrier")
        case .attemptedInstability, .notAttemptedInstability: reason = tr("illness / medical instability")
        case .attemptedExaminerError, .notAttemptedExaminerError: reason = tr("examiner error")
        case .attemptedLogistics, .notAttemptedLogistics: reason = tr("logistical problem")
        case .attemptedOther, .notAttemptedOther: reason = tr("other")
        }
        return rawValue.hasPrefix("2") ? trf("%@ – Attempted, not completed: %@", rawValue, reason)
                                       : trf("%@ – Not attempted: %@", rawValue, reason)
    }
    public var isValid: Bool { self == .completedValid }
}

/// Stop-rule engine for a CRSR-FAST session.
public struct FastSession: Codable, Sendable, Equatable {
    public var results: [String: FastItemResult] = [:]
    public var arousal: ArousalObservation = .notRecorded
    public var baselineCompleted = false

    public init() {}

    public func result(for item: FastItem) -> FastItemResult { results[item.id] ?? .notTested }

    /// Strict CRSR-FAST stop rule: the binary rating is reached as soon as one core item is present.
    public var stopRuleReached: Bool {
        CRSRFast.coreItems.contains { result(for: $0) == .present }
    }

    /// Next core item to administer (in order), or nil when all core items are done.
    public var nextCoreItem: FastItem? {
        CRSRFast.coreItems.first { result(for: $0) == .notTested }
    }

    /// Binary CRSR-FAST rating (Bodien 2023): conscious if at least one item is endorsed.
    public var isConscious: Bool {
        CRSRFast.allItems.contains { result(for: $0) == .present }
    }

    public var allCoreAdministered: Bool {
        CRSRFast.coreItems.allSatisfy { result(for: $0) != .notTested }
    }
}

// MARK: - Guided trial recording (tap-to-score)

/// Baseline observation choices (record-form "Spontaneous Behaviors"), as tap selections.
public enum BaselineEyeOpening: String, Codable, CaseIterable, Sendable {
    case none, withStimulation, spontaneous, sustained
    public var label: String {
        switch self {
        case .none: return tr("Closed")
        case .withStimulation: return tr("Only with stimulation")
        case .spontaneous: return tr("Spontaneous")
        case .sustained: return tr("Sustained")
        }
    }
    public var arousal: ArousalObservation {
        switch self {
        case .none: return .never
        case .withStimulation: return .withStimulation
        case .spontaneous, .sustained: return .spontaneous
        }
    }
}

public enum BaselineTracking: String, Codable, CaseIterable, Sendable {
    case none, fixation, pursuit
    public var label: String {
        switch self {
        case .none: return tr("None")
        case .fixation: return tr("Fixation")
        case .pursuit: return tr("Pursuit")
        }
    }
}

public enum BaselineMovement: String, Codable, CaseIterable, Sendable {
    case none, reflexive, nonPurposeful, automatic
    public var label: String {
        switch self {
        case .none: return tr("None")
        case .reflexive: return tr("Reflex / posturing")
        case .nonPurposeful: return tr("Non-purposeful")
        case .automatic: return tr("Automatic (purposeful)")
        }
    }
}

public enum LimbPosture: String, Codable, CaseIterable, Sendable {
    case normal, flexed, extended, contracture, notAssessable
    public var label: String {
        switch self {
        case .normal: return tr("Normal")
        case .flexed: return tr("Flexed")
        case .extended: return tr("Extended")
        case .contracture: return tr("Contracture")
        case .notAssessable: return tr("N/A")
        }
    }
}

public struct BaselineObservation: Codable, Sendable, Equatable {
    public var eyeOpening: BaselineEyeOpening?
    public var tracking: BaselineTracking?
    public var movement: BaselineMovement?
    public init() {}
}

/// Outcome of a single trial on the record form: 0 = no response, − = incorrect, + = correct.
public enum TrialMark: String, Codable, CaseIterable, Sendable {
    case none, noResponse, incorrect, correct
    public var next: TrialMark {
        switch self {
        case .none: return .correct
        case .correct: return .incorrect
        case .incorrect: return .noResponse
        case .noResponse: return .none
        }
    }
    public var symbol: String {
        switch self {
        case .none: return "·"
        case .noResponse: return "0"
        case .incorrect: return "−"
        case .correct: return "+"
        }
    }
}

/// Visual item: each of the 8 mirror movements (2 sequences × right/left/up/down) is marked.
public enum VisualMark: String, Codable, CaseIterable, Sendable {
    case none, noResponse, fixation, pursuit
    public var next: VisualMark {
        switch self {
        case .none: return .pursuit
        case .pursuit: return .fixation
        case .fixation: return .noResponse
        case .noResponse: return .none
        }
    }
}

/// Tap-recorded trials for each CRSR-FAST item; derives present/absent with the manual's criteria.
public struct FastTrials: Codable, Sendable, Equatable {
    /// Two commands × 4 trials.
    public var command: [[TrialMark]] = Array(repeating: Array(repeating: .none, count: 4), count: 2)
    public var commandNames: [String] = ["", ""]
    /// 2 sequences × 4 directions (R, L, up, down).
    public var visual: [VisualMark] = Array(repeating: .none, count: 8)
    /// Automatic motor episodes observed at any time.
    public var automaticEpisodes = 0
    /// 4 trials: left, left, right, right.
    public var localization: [TrialMark] = Array(repeating: .none, count: 4)
    /// Different intelligible C-V-C words documented.
    public var intelligibleWords = 0
    /// Functional object use: 2 objects × 2 trials.
    public var objectUse: [TrialMark] = Array(repeating: .none, count: 4)
    /// Situational orientation questions (6).
    public var communication: [TrialMark] = Array(repeating: .none, count: 6)
    /// Intentional communication must be more frequent after questions than after hand clapping.
    public var moreThanAfterClapping = false
    /// Command type chosen for each of the 2 commands (must differ: eye / limb / oral).
    public var commandTypes: [CommandType?] = [nil, nil]
    /// Exact words heard (item 5); the examiner must document 2 different words.
    public var wordLog: [String] = []
    /// Localisation seen during the Arousal Facilitation Protocol (manual: may be scored there).
    public var afpLocalizations = 0
    /// Object use not scorable: patient cannot hold objects because of neuromuscular involvement.
    public var objectUseNeuromuscular = false
    /// Spontaneous yes/no responses observed (gate for accurate communication, with command following).
    public var yesNoObserved = false
    /// Which situational question set was used.
    public var communicationSet: QuestionSet = .visual

    public init() {}

    private enum CodingKeys: String, CodingKey {
        case command, commandNames, visual, automaticEpisodes, localization, intelligibleWords, objectUse,
             communication, moreThanAfterClapping, commandTypes, wordLog, afpLocalizations,
             objectUseNeuromuscular, yesNoObserved, communicationSet
    }

    /// Tolerant decoding: trials saved by earlier versions still open.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = FastTrials.blank
        command = try c.decodeIfPresent([[TrialMark]].self, forKey: .command) ?? d.command
        commandNames = try c.decodeIfPresent([String].self, forKey: .commandNames) ?? d.commandNames
        visual = try c.decodeIfPresent([VisualMark].self, forKey: .visual) ?? d.visual
        automaticEpisodes = try c.decodeIfPresent(Int.self, forKey: .automaticEpisodes) ?? 0
        localization = try c.decodeIfPresent([TrialMark].self, forKey: .localization) ?? d.localization
        intelligibleWords = try c.decodeIfPresent(Int.self, forKey: .intelligibleWords) ?? 0
        objectUse = try c.decodeIfPresent([TrialMark].self, forKey: .objectUse) ?? d.objectUse
        communication = try c.decodeIfPresent([TrialMark].self, forKey: .communication) ?? d.communication
        moreThanAfterClapping = try c.decodeIfPresent(Bool.self, forKey: .moreThanAfterClapping) ?? false
        commandTypes = try c.decodeIfPresent([CommandType?].self, forKey: .commandTypes) ?? d.commandTypes
        wordLog = try c.decodeIfPresent([String].self, forKey: .wordLog) ?? []
        afpLocalizations = try c.decodeIfPresent(Int.self, forKey: .afpLocalizations) ?? 0
        objectUseNeuromuscular = try c.decodeIfPresent(Bool.self, forKey: .objectUseNeuromuscular) ?? false
        yesNoObserved = try c.decodeIfPresent(Bool.self, forKey: .yesNoObserved) ?? false
        communicationSet = try c.decodeIfPresent(QuestionSet.self, forKey: .communicationSet) ?? .visual
    }
    private static let blank = FastTrials()

    /// Different words logged (case-insensitive, blanks ignored).
    public var distinctWords: Int {
        Set(wordLog.map { $0.trimmingCharacters(in: .whitespaces).lowercased() }.filter { !$0.isEmpty }).count
    }
    /// Intelligible-expression evidence: the larger of the counter and the distinct words logged.
    public var wordEvidence: Int { max(intelligibleWords, distinctWords) }
    /// The two commands are of the same type (the manual asks for different types).
    public var commandTypesClash: Bool {
        if let a = commandTypes.first ?? nil, let b = commandTypes.last ?? nil { return a == b }
        return false
    }
    /// Accurate communication should be given only with command following or spontaneous yes/no.
    public var communicationGateOpen: Bool { yesNoObserved || derived(CRSRFast.commandFollowing) == .present }

    private func done(_ a: [TrialMark]) -> Bool { !a.contains(.none) }

    /// Derived result, or nil while not enough trials have been recorded to decide.
    public func derived(_ item: FastItem) -> FastItemResult? {
        switch item.id {
        case CRSRFast.commandFollowing.id:
            if command.contains(where: { $0.filter { $0 == .correct }.count >= 3 }) { return .present }
            return command.allSatisfy(done) ? .absent : nil
        case CRSRFast.visual.id:
            let p = visual.filter { $0 == .pursuit }.count
            let f = visual.filter { $0 == .fixation }.count
            if p >= 2 || f >= 2 { return .present }
            return visual.contains(.none) ? nil : .absent
        case CRSRFast.automaticMotor.id:
            return automaticEpisodes >= 2 ? .present : nil
        case CRSRFast.localization.id:
            // App interpretation: each localisation seen during the AFP counts like one correct trial.
            if localization.filter({ $0 == .correct }).count + afpLocalizations >= 2 { return .present }
            return done(localization) ? .absent : nil
        case CRSRFast.intelligibleExpression.id:
            return wordEvidence >= 2 ? .present : nil
        case CRSRFast.functionalObjectUse.id:
            if objectUseNeuromuscular { return .unableToTest }
            if objectUse.allSatisfy({ $0 == .correct }) { return .present }
            return done(objectUse) ? .absent : nil
        case CRSRFast.functionalCommunication.id:
            if communication.allSatisfy({ $0 == .correct }) { return .present }
            return done(communication) ? .absent : nil
        case CRSRFast.intentionalCommunication.id:
            let responses = communication.filter { $0 == .correct || $0 == .incorrect }.count
            if responses >= 2 && moreThanAfterClapping { return .present }
            return done(communication) ? .absent : nil
        default:
            return nil
        }
    }
}

extension CRSRFast {
    /// One-line bedside prompt per item (the full procedure is in the help guide).
    public static func shortPrompt(_ item: FastItem) -> String {
        switch item.id {
        case commandFollowing.id: return tr("2 different commands × 4 trials · 10 s each · ≥ 3/4 correct")
        case visual.id: return trf("Mirror at %@ · 45° right, left, up, down · hold 2 s · twice", Units.nearDistance())
        case automaticMotor.id: return tr("Observe only · ≥ 2 clearly non-reflex automatic episodes, at any time")
        case localization.id: return tr("Squeeze finger/toe 5 s · 2 per side · other limb touches the site ≥ 2/4")
        case intelligibleExpression.id: return tr("'Opposite of up is…?' 'Colour of grass is…?' twice · ≥ 2 different words")
        case functionalObjectUse.id: return tr("2 objects × 2 trials · 'Show me how to use…' · 4/4 correct")
        case functionalCommunication.id: return tr("6 situational questions · 6/6 accurate")
        case intentionalCommunication.id: return tr("Same 6 questions · ≥ 2 clear yes/no responses · more than after clapping")
        default: return ""
        }
    }
}


/// Command types of the CRSR-FAST: the 2 commands must be of different types.
public enum CommandType: String, Codable, CaseIterable, Sendable {
    case eye, limb, oral
    public var label: String {
        switch self {
        case .eye: return tr("Eye")
        case .limb: return tr("Limb")
        case .oral: return tr("Oral")
        }
    }
    /// Example commands from the CRSR-FAST manual.
    public var presets: [String] {
        switch self {
        case .eye: return [tr("Look up at the ceiling"), tr("Look away from me"), tr("Look at the object")]
        case .limb: return [tr("Touch the pen"), tr("Touch the cup"), tr("Touch your nose"), tr("Take the object"), tr("Move your hand")]
        case .oral: return [tr("Stick out your tongue"), tr("Say ah"), tr("Open your mouth")]
        }
    }
}

/// Situational orientation question set used for the communication items.
public enum QuestionSet: String, Codable, CaseIterable, Sendable {
    case visual, auditory
    public var label: String { self == .visual ? tr("Visual") : tr("Auditory") }
    public var questions: [String] {
        self == .visual ? CRSRFast.situationalQuestionsVisual : CRSRFast.situationalQuestionsAuditory
    }
}
