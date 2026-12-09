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

/// CRSR-FAST content.
///
/// SOURCES AND KNOWN GAPS (also listed in docs/CLINICAL_LOGIC.md):
/// - Item set, binary output, 1-minute baseline observation, stop rule ("administered in order until a
///   scoreable response is elicited", spontaneous behaviours creditable), resting posture and confounders:
///   Bodien 2023 (verified).
/// - Order and MCS−/MCS+/eMCS marking of each item: CRSR-FAST record form (Bodien 2023, Figure 1):
///   command following (MCS+) → fixation/visual pursuit (MCS−) → automatic motor (MCS−) →
///   localisation to noxious stimulation (MCS−) → intelligible expression (MCS+); supplementary:
///   functional object use (eMCS), functional accurate communication (eMCS), non-functional intentional
///   communication (MCS+). The form's response grid (8/8/2/4/2/4/6/1 cells) matches CRS-R trial counts.
/// - Per-item stimuli/trials/criteria: taken from the full CRS-R 2020 manual for the same behaviour.
///   NOT VERIFIED against the CRSR-FAST v1 manual, which may use abbreviated trial counts.
public enum CRSRFast {
    public static let baselineObservationSeconds = 60

    public static let commandFollowing = FastItem(
        id: "fast.command", order: 1, kind: .core,
        title: "Reproducible movement to command",
        sign: .mcsPlus, creditableIfSpontaneous: false,
        guide: HelpGuide(
            materials: ["Two common objects (e.g. cup, comb) if using object-related commands"],
            howToElicit: [
                "First observe 1 minute: note how often the patient spontaneously does the movement you plan to ask for (baseline).",
                "Choose a movement the patient can physically do: e.g. 'Look at the ceiling', 'Stick out your tongue', 'Open your mouth', 'Move your [limb]', or 'Touch the [object]'.",
                "Give the command clearly, once, and wait up to 10 seconds. Repeat for 4 trials of the same command.",
                "Leave a short pause between trials; do not touch or move the limb you are testing."
            ],
            whatCounts: [
                "Clear, accurate response within 10 s on at least 3 of 4 trials of one command (CRS-R Auditory 3).",
                "The response must be clearly more frequent than at baseline."
            ],
            pitfalls: [
                "Reflex grasp is not command following: use 'let go' or a non-grasp command.",
                "Eye closure/opening can be spontaneous; prefer commands that are rare at baseline.",
                "Check hearing aids, language, and that the patient is not paralysed or deeply sedated."
            ],
            referenceIDs: ["crsrManual2020", "bodien2023", "crsrFastManual", "giacino2002"]))

    public static let visual = FastItem(
        id: "fast.visual", order: 2, kind: .core,
        title: "Visual fixation or visual pursuit",
        sign: .mcsMinus, creditableIfSpontaneous: true,
        guide: HelpGuide(
            materials: ["Hand mirror", "Brightly coloured object"],
            howToElicit: [
                "Fixation: hold a bright object 15–20 cm in front of the face, then move it rapidly to the upper, lower, left and right fields (4 trials).",
                "Pursuit: hold a mirror 10–15 cm from the face and slowly move it 45° left and right, up and down (2 trials each direction).",
                "If no pursuit with both eyes, repeat with one eye covered (eye patch) – strabismus or diplopia may prevent binocular pursuit."
            ],
            whatCounts: [
                "Fixation: eyes move to the new target and hold for > 2 s, on at least 2 trials (CRS-R Visual 2).",
                "Pursuit: eyes follow the mirror through 45° without losing fixation on 2 occasions in any direction (CRS-R Visual 3)."
            ],
            pitfalls: [
                "Roving or nystagmoid eye movements are not pursuit.",
                "A mirror (own face) elicits pursuit more often than an object: always use it.",
                "Check for cortical blindness, ptosis, oculomotor palsy."
            ],
            referenceIDs: ["crsrManual2020", "bodien2023", "crsrFastManual"]))

    public static let automaticMotor = FastItem(
        id: "fast.automatic", order: 3, kind: .core,
        title: "Automatic motor response",
        sign: .mcsMinus, creditableIfSpontaneous: true,
        guide: HelpGuide(
            materials: ["Spoon (for patients with limited limb movement)"],
            howToElicit: [
                "Watch for spontaneous automatic behaviours during the whole exam: scratching the nose, pulling the sheet, grabbing the bed rail, touching the tube.",
                "If none: 'Show me how to wave' (while you wave) alternated with 'Do not move at all, just hold still' – 4 trials.",
                "Limited limb movement: hold a spoon near the lips, 'Open your mouth' alternated with 'Do not move'."
            ],
            whatCounts: [
                "At least 2 clearly non-reflexive automatic episodes (e.g. waving back or opening the mouth on trials 2 and 4) (CRS-R Motor 5)."
            ],
            pitfalls: [
                "Tremor, myoclonus, posturing, chewing or teeth grinding are reflexive: do not credit.",
                "Pulling at lines and tubes counts only if clearly purposeful and not a reaction to discomfort."
            ],
            referenceIDs: ["crsrManual2020", "bodien2023", "crsrFastManual"]))

    public static let localization = FastItem(
        id: "fast.localization", order: 4, kind: .core,
        title: "Localisation to noxious stimulation",
        sign: .mcsMinus, creditableIfSpontaneous: false,
        guide: HelpGuide(
            howToElicit: [
                "Check the chart and with the nurse for lines, fractures and skin lesions at the stimulation site.",
                "Extend all four limbs; record the resting posture.",
                "Squeeze a finger or toe for at least 5 s, 2 trials on each side (4 trials)."
            ],
            whatCounts: [
                "The NON-stimulated limb moves to and contacts the stimulated body part (or the examiner's hand) on at least 2 of 4 trials (CRS-R Motor 3)."
            ],
            pitfalls: [
                "Withdrawal of the stimulated limb is NOT localisation.",
                "Flexion posturing can bring the hand near the stimulus: look for a goal-directed trajectory and contact.",
                "Spasticity/contractures (resting posture) can limit this item: record them."
            ],
            referenceIDs: ["crsrManual2020", "bodien2023", "crsrFastManual"]))

    public static let intelligibleExpression = FastItem(
        id: "fast.verbal", order: 5, kind: .core,
        title: "Intelligible expression",
        sign: .mcsPlus, creditableIfSpontaneous: true,
        guide: HelpGuide(
            materials: ["Pen and paper or alphabet board (non-intubated or tracheostomy with speaking valve)"],
            howToElicit: [
                "Say 'I would like to hear your voice'. Ask questions such as 'What is your name?', 'How are you?', and show an object 'What is this?'.",
                "Wait about 10 s between prompts. Spontaneous intelligible words heard at any time also count."
            ],
            whatCounts: [
                "Each word must contain at least one consonant-vowel-consonant sequence ('mom' yes, 'ma' no).",
                "At least two different intelligible words (CRS-R Oromotor/Verbal 3). Writing or an alphabet board is acceptable."
            ],
            pitfalls: [
                "Intubated patients usually cannot score this item: rely on other items, do not conclude 'not conscious' from it.",
                "Moaning or reflexive vocalisation does not count."
            ],
            referenceIDs: ["crsrManual2020", "bodien2023", "crsrFastManual"]))

    // MARK: Supplementary items

    public static let functionalObjectUse = FastItem(
        id: "fast.objectUse", order: 6, kind: .supplementary,
        title: "Functional object use",
        sign: .emergence, creditableIfSpontaneous: true,
        guide: HelpGuide(
            materials: ["Two common objects (comb, cup, toothbrush)"],
            howToElicit: [
                "Place an object in the patient's hand: 'Show me how to use a [object]'.",
                "2 trials per object, 2 objects (4 trials)."
            ],
            whatCounts: [
                "Movements consistent with the object's function on all 4 trials (e.g. comb brought to the head) (CRS-R Motor 6)."
            ],
            pitfalls: ["If the patient cannot hold the object because of weakness, do not score: document it."],
            referenceIDs: ["crsrManual2020", "bodien2023", "crsrFastManual"]))

    public static let functionalCommunication = FastItem(
        id: "fast.functionalComm", order: 7, kind: .supplementary,
        title: "Functional, accurate communication",
        sign: .emergence, creditableIfSpontaneous: false,
        guide: HelpGuide(
            howToElicit: [
                "Establish a yes/no code first (verbal, nod, thumbs-up, eye blink) and check the patient can produce both.",
                "Ask 6 situational orientation questions, e.g. 'Am I touching my ear?' (while you do or don't), 'Am I clapping my hands?'."
            ],
            whatCounts: ["Clear AND accurate response within 10 s on all 6 questions (CRS-R Communication 2)."],
            pitfalls: ["Use the visual set if hearing is impaired; one repetition per question is allowed."],
            referenceIDs: ["crsrManual2020", "bodien2023", "crsrFastManual"]))

    public static let intentionalCommunication = FastItem(
        id: "fast.intentionalComm", order: 8, kind: .supplementary,
        title: "Non-functional intentional communication",
        sign: .mcsPlus, creditableIfSpontaneous: true,
        guide: HelpGuide(
            howToElicit: ["Use the same 6 situational questions as above."],
            whatCounts: [
                "A clear communicative response (yes/no gesture, nod, thumbs-up) within 10 s on at least 2 of 6 questions, regardless of accuracy (CRS-R Communication 1)."
            ],
            pitfalls: ["Spontaneous head movements are frequent: compare with baseline."],
            referenceIDs: ["crsrManual2020", "bodien2023", "crsrFastManual"]))

    public static let coreItems = [commandFollowing, visual, automaticMotor, localization, intelligibleExpression]
    public static let supplementaryItems = [functionalObjectUse, functionalCommunication, intentionalCommunication]
    public static let allItems = coreItems + supplementaryItems

    /// Arousal facilitation protocol (CRS-R 2020 manual), used when eyes close or responsiveness stops
    /// for about 1 minute during the exam.
    public static let arousalFacilitation = HelpGuide(
        howToElicit: [
            "Start when the eyelids stay closed or the patient stops responding for about 1 minute.",
            "Check for IV lines, local injuries or other contraindications first.",
            "Apply deep pressure: firmly squeeze and roll the muscles of the face, neck, shoulder and sternocleidomastoid on one side, 3–4 times, from face to neck.",
            "Repeat on the other side, then resume the exam."
        ],
        whatCounts: ["Purpose is to prolong sustained eye opening, not to score a response."],
        pitfalls: ["Do not continue testing a patient with eyes closed: responses are much less likely."],
        referenceIDs: ["crsrManual2020", "intheicu"])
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
