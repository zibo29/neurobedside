import Foundation

// MARK: - RASS

/// Richmond Agitation-Sedation Scale (Sessler 2002), +4 to −5.
public enum RASS {
    public static let item = OrdinalItem(
        id: "rass",
        title: "RASS",
        options: [
            ScoreOption(score: 4, label: tr("+4 Combative"), detail: tr("Overtly combative, violent, immediate danger to staff.")),
            ScoreOption(score: 3, label: tr("+3 Very agitated"), detail: tr("Pulls or removes tubes/catheters; aggressive.")),
            ScoreOption(score: 2, label: tr("+2 Agitated"), detail: tr("Frequent non-purposeful movement, fights ventilator.")),
            ScoreOption(score: 1, label: tr("+1 Restless"), detail: tr("Anxious but movements not aggressive or vigorous.")),
            ScoreOption(score: 0, label: tr("0 Alert and calm"), detail: ""),
            ScoreOption(score: -1, label: tr("−1 Drowsy"), detail: tr("Not fully alert, sustained awakening (eye contact) to voice > 10 s.")),
            ScoreOption(score: -2, label: tr("−2 Light sedation"), detail: tr("Briefly awakens with eye contact to voice < 10 s.")),
            ScoreOption(score: -3, label: tr("−3 Moderate sedation"), detail: tr("Movement or eye opening to voice, but no eye contact.")),
            ScoreOption(score: -4, label: tr("−4 Deep sedation"), detail: tr("No response to voice; movement or eye opening to physical stimulation.")),
            ScoreOption(score: -5, label: tr("−5 Unarousable"), detail: tr("No response to voice or physical stimulation."))
        ],
        guide: HelpGuide(
            howToElicit: [
                tr("Observe the patient without stimulation: alert, restless or agitated? (0 to +4)"),
                tr("If not alert: say the name and ask the patient to open the eyes and look at you. Repeat once if needed. (−1 to −3)"),
                tr("If no response to voice: shake the shoulder and/or rub the sternum. (−4 to −5)")
            ],
            whatCounts: [tr("Eye contact sustained > 10 s = −1; < 10 s = −2; eye opening/movement without eye contact = −3.")],
            pitfalls: [
                tr("In disorders of consciousness, a low RASS off sedation reflects the brain injury itself, not sedation: record drugs separately."),
                tr("RASS −4/−5: CAM-ICU cannot be assessed; recheck later.")
            ],
            referenceIDs: ["sessler2002"]))
}

// MARK: - CAM-ICU

/// CAM-ICU (Ely 2001). Delirium = Feature 1 AND Feature 2 AND (Feature 3 OR Feature 4).
/// Assessable only if RASS ≥ −3.
public struct CAMICUInput: Codable, Sendable, Equatable {
    public var rass: Int?
    /// Feature 1: acute change or fluctuating course of mental status.
    public var acuteChangeOrFluctuation: Bool?
    /// Feature 2: inattention – number of errors on the letters test (0–10).
    public var attentionErrors: Int?
    /// Feature 4: disorganised thinking – number of errors (4 yes/no questions + 1 two-step command).
    public var thinkingErrors: Int?

    public init() {}

    public enum Result: String, Codable, Sendable {
        case unableToAssess, incomplete, positive, negative
        public var label: String {
            switch self {
            case .unableToAssess: return tr("Unable to assess (RASS −4/−5)")
            case .incomplete: return tr("Incomplete")
            case .positive: return tr("CAM-ICU positive – delirium present")
            case .negative: return tr("CAM-ICU negative")
            }
        }
    }

    public var feature2: Bool? { attentionErrors.map { $0 > 2 } }
    /// Feature 3: altered level of consciousness = RASS other than 0.
    public var feature3: Bool? { rass.map { $0 != 0 } }
    public var feature4: Bool? { thinkingErrors.map { $0 > 1 } }

    public var result: Result {
        guard let rass else { return .incomplete }
        if rass <= -4 { return .unableToAssess }
        guard let f1 = acuteChangeOrFluctuation else { return .incomplete }
        if !f1 { return .negative }
        guard let f2 = feature2 else { return .incomplete }
        if !f2 { return .negative }
        if feature3 == true { return .positive }
        guard let f4 = feature4 else { return .incomplete }
        return f4 ? .positive : .negative
    }
}

public enum CAMICU {
    public static let feature1Guide = HelpGuide(
        howToElicit: [tr("Is the mental status different from baseline? Has it fluctuated in the past 24 h (RASS, GCS, previous delirium assessments)?")],
        whatCounts: [tr("Either yes → Feature 1 present.")],
        referenceIDs: ["ely2001", "camIcuItalian"])
    public static let feature2Guide = HelpGuide(
        howToElicit: [
            tr("Say: 'Squeeze my hand when you hear the letter A.'"),
            tr("Read 10 letters in a normal, steady voice, 3 seconds apart: S A V E A H A A R T.")
        ],
        whatCounts: [tr("Error = no squeeze on A, or squeeze on another letter. More than 2 errors → Feature 2 present.")],
        referenceIDs: ["ely2001", "camIcuItalian"])
    /// Letters read aloud for Feature 2, the same in English and in the Italian form (camIcuItalian).
    public static let attentionLetters = "SAVEAHAART".map(String.init)

    /// Feature 4 questions (set A) with the expected answer (true = yes).
    public static let thinkingQuestions: [(text: String, expected: Bool)] = [
        (tr("Will a stone float on water?"), false),
        (tr("Are there fish in the sea?"), true),
        (tr("Does one pound weigh more than two?"), false),
        (tr("Can you use a hammer to pound a nail?"), true)
    ]

    /// Error count to record while a test is running: nil until it is finished, unless the errors
    /// already exceed the limit (further answers cannot change the result).
    public static func recordedErrors(_ errors: Int, finished: Bool, limit: Int) -> Int? {
        finished || errors > limit ? errors : nil
    }

    public static let feature4Guide = HelpGuide(
        howToElicit: [
            tr("Yes/no questions (set A): Will a stone float on water? Are there fish in the sea? Does one pound weigh more than two? Can you use a hammer to pound a nail?"),
            tr("Command: 'Hold up this many fingers' (show 2), then 'Now do the same with the other hand' (without showing). If the patient cannot move both arms: 'Add one more finger'. Error if the whole command is not completed.")
        ],
        whatCounts: [tr("More than 1 error in total → Feature 4 present.")],
        referenceIDs: ["ely2001", "camIcuItalian"])
}

public struct SedationDeliriumPayload: Codable, Sendable, Equatable {
    public var cam = CAMICUInput()
    public var sedatives: String = ""
    public init() {}
    public var summary: String {
        var s = cam.rass.map { "RASS \($0 > 0 ? "+" : "")\($0)" } ?? "RASS –"
        s += " · " + cam.result.label
        return s
    }
}

public enum SedationReferences {
    public static let sessler2002 = Reference(
        id: "sessler2002",
        citation: "Sessler CN, Gosnell MS, Grap MJ, et al. The Richmond Agitation-Sedation Scale: validity and reliability in adult intensive care unit patients. Am J Respir Crit Care Med. 2002;166(10):1338-1344.",
        doi: "10.1164/rccm.2107138",
        status: .partiallyVerified,
        note: "PMID 12421743. Volume/pages/DOI not re-checked against the full text.")
    public static let ely2001 = Reference(
        id: "ely2001",
        citation: "Ely EW, Inouye SK, Bernard GR, et al. Delirium in mechanically ventilated patients: validity and reliability of the confusion assessment method for the intensive care unit (CAM-ICU). JAMA. 2001;286(21):2703-2710.",
        doi: "10.1001/jama.286.21.2703",
        status: .partiallyVerified,
        note: "PMID 11730446. Scoring thresholds follow the current CAM-ICU worksheet (icudelirium.org), not re-checked.")
    public static let camIcuItalian = Reference(
        id: "camIcuItalian",
        citation: "Scala CAM-ICU – versione italiana (modulo in uso, Servizio Sanitario Regionale Emilia-Romagna).",
        status: .verified,
        note: "Form in resources/articles/8_CAM-ICU.pdf: letters, 3-second interval, questions and thresholds checked against it. The form does not name its translators or validation study.")
    public static let all = [sessler2002, ely2001, camIcuItalian]
}
