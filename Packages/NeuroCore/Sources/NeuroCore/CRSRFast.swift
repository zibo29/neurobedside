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
        title: "Reproducible movement to command",
        sign: .mcsPlus, creditableIfSpontaneous: false,
        guide: HelpGuide(
            materials: ["Two common objects for object-related commands (optional)"],
            howToElicit: [
                "ALWAYS administer this item, even if other signs of consciousness have already been seen.",
                "Select at least 2 commands of different types: eye movement, limb movement, or oral movement/vocalisation.",
                "Examples – eye: 'Look at the [object]', 'Look away from me', 'Look up at the ceiling'; limb: 'Take the [object]', 'Kick the [object]', 'Touch your nose', 'Move your [body part]'; oral: 'Stick out your tongue', 'Say ah'.",
                "Give each command over 4 trials at 10-second intervals, using the same command for all 4 trials of that type.",
                "If hearing impairment is suspected, repeat using written commands."
            ],
            whatCounts: [
                "At least 3 clearly discernible and accurate responses over 4 trials of either type of command.",
                "Response must occur within 10 s; later responses are noted but not scored."
            ],
            pitfalls: [
                "Choose movements that are rare at rest; a frequent spontaneous movement is not a response.",
                "Reflex grasp is not command following.",
                "Score only clearly discernible responses: if in doubt, it is absent."
            ],
            referenceIDs: ["crsrFastManual", "bodien2023", "giacino2002"]))

    public static let visual = FastItem(
        id: "fast.visual", order: 2, kind: .core,
        title: "Fixation / visual pursuit",
        sign: .mcsMinus, creditableIfSpontaneous: false,
        guide: HelpGuide(
            materials: ["Hand-held mirror"],
            howToElicit: [
                "Hold the mirror 4–6 inches (10–15 cm) directly in front of the face and ask the patient to look at it.",
                "Move the mirror slowly 45° to the right and hold it there for at least 2 seconds.",
                "Repeat to the left of midline, above midline and below midline.",
                "Do the whole sequence twice."
            ],
            whatCounts: [
                "Visual pursuit: the eyes follow the mirror for 45° without losing fixation on 2 occasions in any direction.",
                "Visual fixation: the eyes leave the initial point and re-fixate on the new location for at least 2 s, on at least 2 episodes."
            ],
            pitfalls: [
                "Roving or nystagmoid eye movements are not pursuit.",
                "Check for ptosis, oculomotor palsy, cortical blindness (completion code 2.1)."
            ],
            referenceIDs: ["crsrFastManual", "bodien2023"]))

    public static let automaticMotor = FastItem(
        id: "fast.automatic", order: 3, kind: .core,
        title: "Automatic motor response",
        sign: .mcsMinus, creditableIfSpontaneous: true,
        guide: HelpGuide(
            howToElicit: [
                "There is no test procedure: observe throughout the examination (baseline included).",
                "Automatic motor behaviours are complex, over-learned movement sequences triggered by the environment, e.g. scratching the nose, grasping the bed rail, pulling tubes/lines, picking up objects."
            ],
            whatCounts: [
                "At least 2 episodes observed during the examination, each clearly different from a reflexive response."
            ],
            pitfalls: [
                "Grasp reflex, tremor, myoclonus, posturing, chewing are reflexive: do not score.",
                "Restlessness or agitation alone is not an automatic motor sequence."
            ],
            referenceIDs: ["crsrFastManual", "bodien2023"]))

    public static let localization = FastItem(
        id: "fast.localization", order: 4, kind: .core,
        title: "Localisation to noxious stimulation",
        sign: .mcsMinus, creditableIfSpontaneous: false,
        guide: HelpGuide(
            howToElicit: [
                "Check for lines, fractures, contusions or skin lesions at the site first.",
                "Squeeze a finger or toe between your thumb and index finger as hard as possible for about 5 s.",
                "2 trials on each side (4 trials). If limb range of motion is restricted, stimulate another region, e.g. chest or thigh."
            ],
            whatCounts: [
                "The NON-stimulated limb locates and contacts the stimulated body part or the examiner's hand on at least 2 of 4 trials.",
                "May also be scored from what you see during the Arousal Facilitation Protocol."
            ],
            pitfalls: [
                "Withdrawal of the stimulated limb is not localisation.",
                "Flexion posturing can bring the hand near the stimulus: require a goal-directed movement and contact."
            ],
            referenceIDs: ["crsrFastManual", "bodien2023"]))

    public static let intelligibleExpression = FastItem(
        id: "fast.verbal", order: 5, kind: .core,
        title: "Intelligible expression",
        sign: .mcsPlus, creditableIfSpontaneous: true,
        guide: HelpGuide(
            materials: ["Pen and paper or alphabet board (optional)"],
            howToElicit: [
                "Say: 'I would like to hear your voice.'",
                "Give each prompt twice: 'The opposite of up is ___?' and 'The colour of grass is ___?'",
                "If hearing impairment is suspected, present the prompts in writing."
            ],
            whatCounts: [
                "Each verbalisation has at least one consonant-vowel-consonant triad ('mom' yes, 'ma' no).",
                "Two different words documented by the examiner; they need not be accurate but must be fully intelligible.",
                "Mouthing, writing or alphabet board are acceptable.",
                "Spontaneous words at any time during the assessment that meet these criteria are also scored."
            ],
            pitfalls: [
                "A repeated word-like sound is not two words.",
                "Intubated patients may still mouth or write words."
            ],
            referenceIDs: ["crsrFastManual", "bodien2023"]))

    // MARK: Supplementary items

    public static let functionalObjectUse = FastItem(
        id: "fast.objectUse", order: 6, kind: .supplementary,
        title: "Functional object use",
        sign: .emergence, creditableIfSpontaneous: false,
        guide: HelpGuide(
            materials: ["Two common objects (e.g. comb, cup)"],
            howToElicit: [
                "Place one object in the hand: 'Show me how to use a [object]'. Then the second object, same instruction.",
                "Repeat with the same objects: 2 trials per object, 4 trials in total."
            ],
            whatCounts: ["Movements generally compatible with each object's function (e.g. comb on or near the head) on all 4 trials."],
            pitfalls: ["If the patient cannot hold the object because of neuromuscular involvement, note it and do not score the item."],
            referenceIDs: ["crsrFastManual", "bodien2023"]))

    /// Situational orientation questions of the CRSR-FAST Communication Assessment Protocol.
    public static let situationalQuestionsVisual = [
        "Am I touching my ear right now? (touch nose)",
        "Am I touching my nose right now? (touch nose)",
        "Am I touching my ear right now? (touch ear)",
        "Am I touching my ear right now? (touch nose)",
        "Am I touching my nose right now? (touch ear)",
        "Am I touching my ear right now? (touch ear)"
    ]
    public static let situationalQuestionsAuditory = [
        "Am I clapping my hands right now? (do not clap)",
        "Am I clapping my hands right now? (clap)",
        "Am I clapping my hands right now? (clap)",
        "Am I clapping my hands right now? (do not clap)",
        "Am I clapping my hands right now? (clap)",
        "Am I clapping my hands right now? (do not clap)"
    ]

    public static let functionalCommunication = FastItem(
        id: "fast.functionalComm", order: 7, kind: .supplementary,
        title: "Functional: accurate communication",
        sign: .emergence, creditableIfSpontaneous: false,
        guide: HelpGuide(
            howToElicit: [
                "Administer only if there is command following or spontaneous yes/no responses.",
                "Ask the 6 situational orientation questions (visual set, auditory set, or both):"
            ] + situationalQuestionsVisual.map { "Visual – \($0)" } + situationalQuestionsAuditory.map { "Auditory – \($0)" },
            whatCounts: ["Clearly discernible and accurate responses within 10 s on all 6 questions of the visual or auditory set."],
            pitfalls: ["Agree the yes/no code (words, nod/shake, thumbs-up) before starting."],
            referenceIDs: ["crsrFastManual", "bodien2023"]))

    public static let intentionalCommunication = FastItem(
        id: "fast.intentionalComm", order: 8, kind: .supplementary,
        title: "Non-functional: intentional communication",
        sign: .mcsPlus, creditableIfSpontaneous: false,
        guide: HelpGuide(
            howToElicit: ["Use the same 6 situational orientation questions."],
            whatCounts: [
                "A clearly discernible communicative response (head nod/shake, thumbs-up) within 10 s on at least 2 of 6 questions, irrespective of accuracy.",
                "The response must occur more often after verbal prompts (questions) than after non-specific auditory stimulation (e.g. hand clapping)."
            ],
            pitfalls: ["Frequent spontaneous head movements: compare with the clapping control."],
            referenceIDs: ["crsrFastManual", "bodien2023"]))

    public static let coreItems = [commandFollowing, visual, automaticMotor, localization, intelligibleExpression]
    public static let supplementaryItems = [functionalObjectUse, functionalCommunication, intentionalCommunication]
    public static let allItems = coreItems + supplementaryItems

    /// Arousal Facilitation Protocol (CRSR-FAST manual).
    public static let arousalFacilitation = HelpGuide(
        howToElicit: [
            "Give it any time the eyes close for ≥ 3 s and/or there is no behavioural response to verbal and tactile stimuli.",
            "First confirm there are no internal lines, local injuries (fractures, contusions, pressure sores) or systemic complications.",
            "Deep pressure on one side to the face, neck and shoulder: grasp the muscle firmly at its base between thumb and forefinger and roll it back and forth 3–4 times.",
            "Repeat on the other side, then resume the exam."
        ],
        whatCounts: [
            "The goal is to prolong arousal (eye opening), not to score a response.",
            "Localisation to noxious stimulation may be scored if seen during the AFP."
        ],
        pitfalls: ["Record how many times the AFP was given on the form."],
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
        case .spontaneous: return "Eyes open spontaneously"
        case .withStimulation: return "Eyes open only with stimulation"
        case .never: return "No eye opening, even with stimulation"
        case .notRecorded: return "Not recorded"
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
        case .psychoactiveNotLifted: return "Psychoactive agents not lifted for exam"
        case .generalAnesthesia24h: return "General anaesthesia within 24 h"
        case .ictalEvent24h: return "Ictal event within 24 h"
        case .intubation: return "Intubation"
        case .fever: return "Fever > 99 °F (37.2 °C) within 2 h of exam"
        case .underarousal: return "Underarousal (sustained eye closure > 3 s)"
        case .neuromuscularBlockade: return "Neuromuscular blockade"
        case .metabolic: return "Metabolic / electrolyte derangement"
        case .hydrocephalus: return "Acute hydrocephalus"
        case .pain: return "Pain"
        case .aphasiaOrLanguage: return "Aphasia / language barrier"
        case .sensoryDeficit: return "Visual or hearing deficit"
        case .motorLimitation: return "Physical limitation (fracture, hemiparesis, contractures)"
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
        case .completedValid: return "1 – Completed in full, in person – results valid"
        case .attemptedSensory, .notAttemptedSensory: reason = "impaired sensory function"
        case .attemptedAphasia, .notAttemptedAphasia: reason = "aphasia"
        case .attemptedPhysical, .notAttemptedPhysical: reason = "physical limitation"
        case .attemptedLanguage, .notAttemptedLanguage: reason = "primary language barrier"
        case .attemptedInstability, .notAttemptedInstability: reason = "illness / medical instability"
        case .attemptedExaminerError, .notAttemptedExaminerError: reason = "examiner error"
        case .attemptedLogistics, .notAttemptedLogistics: reason = "logistical problem"
        case .attemptedOther, .notAttemptedOther: reason = "other"
        }
        return rawValue.hasPrefix("2") ? "\(rawValue) – Attempted, not completed: \(reason)"
                                       : "\(rawValue) – Not attempted: \(reason)"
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
