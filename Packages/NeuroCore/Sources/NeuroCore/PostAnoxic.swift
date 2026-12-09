import Foundation

/// Neurological prognostication after cardiac arrest: ERC-ESICM Guidelines 2025, Fig. 5
/// (Nolan, Sandroni et al., Resuscitation 2025;215:110809; co-published in Intensive Care Med).
/// A checklist that reproduces the published algorithm. It is NOT a decision to withdraw treatment:
/// the guideline asks to keep WLST discussions separate from the prognostic assessment.
public enum PostAnoxic {
    public enum Unfavourable: String, CaseIterable, Codable, Identifiable, Sendable {
        case noPupillaryAndCornealReflexes, bilateralAbsentN20, suppressedEEG, highNSE, statusMyoclonus, diffuseAnoxicInjuryImaging
        public var id: String { rawValue }
        public var label: String {
            switch self {
            case .noPupillaryAndCornealReflexes: return "No pupillary and corneal reflexes at 72 h or later"
            case .bilateralAbsentN20: return "Bilaterally absent N20 SSEP wave at 24 h or later"
            case .suppressedEEG: return "Suppression or burst-suppression on EEG at 24 h or later"
            case .highNSE: return "NSE > 60 µg/L at 48 h and/or 72 h"
            case .statusMyoclonus: return "Status myoclonus within 72 h"
            case .diffuseAnoxicInjuryImaging: return "Diffuse and extensive hypoxic-ischaemic injury on brain CT (any time) or MRI (after 2 days)"
            }
        }
        public var detail: String {
            switch self {
            case .noPupillaryAndCornealReflexes: return "Use a pupillometer, when available, to decide that the pupillary light reflex is absent."
            case .bilateralAbsentN20: return "Consider a neuromuscular blocking drug when recording SSEPs."
            case .suppressedEEG: return "Highly malignant EEG patterns."
            case .highNSE: return "Serial NSE at 24, 48 and 72 h; a rising trend further supports poor outcome and limits confounding from haemolysis."
            case .statusMyoclonus: return "Continuous and generalised myoclonus persisting for 30 min or more."
            case .diffuseAnoxicInjuryImaging: return "Marked reduction of grey/white matter ratio on CT, or extensive diffusion restriction on MRI. Have images read by an experienced reader."
            }
        }
    }

    public enum Favourable: String, CaseIterable, Codable, Identifiable, Sendable {
        case gcsMotor4or5, continuousNormalVoltageEEG, lowNSE, noDiffusionChangesMRI
        public var id: String { rawValue }
        public var label: String {
            switch self {
            case .gcsMotor4or5: return "GCS-M 4 or 5"
            case .continuousNormalVoltageEEG: return "Continuous, normal-voltage EEG background within 72 h"
            case .lowNSE: return "NSE 17 µg/L or less within 72 h"
            case .noDiffusionChangesMRI: return "No diffusion changes on MRI at 2–7 days"
            }
        }
    }

    /// Major confounders listed in the Fig. 5 notes.
    public static let confounders = [
        "Analgo-sedation", "Neuromuscular blockade", "Hypothermia", "Severe hypotension",
        "Hypoglycaemia", "Sepsis", "Metabolic and respiratory derangements"
    ]

    public enum Outcome: String, Codable, Sendable {
        case notEligible, poorVeryLikely, goodLikely, indeterminate
        public var title: String {
            switch self {
            case .notEligible: return "Algorithm not applicable yet"
            case .poorVeryLikely: return "Poor neurological outcome very likely"
            case .goodLikely: return "Good neurological outcome likely"
            case .indeterminate: return "Indeterminate outcome – observe and re-evaluate"
            }
        }
    }
}

public struct PostAnoxicPayload: Codable, Sendable, Equatable {
    public var hoursSinceROSC: Int = 72
    public var unconscious = true
    public var gcsMotor: Int = 1
    public var confoundersExcluded = false
    public var unfavourable: Set<PostAnoxic.Unfavourable> = []
    public var favourable: Set<PostAnoxic.Favourable> = []
    public var notes = ""
    public init() {}

    /// Entry criteria (Fig. 5): unconscious, GCS motor ≤ 5 at ≥ 72 h, confounders excluded.
    public var eligible: Bool { unconscious && gcsMotor <= 5 && hoursSinceROSC >= 72 && confoundersExcluded }

    public var outcome: PostAnoxic.Outcome {
        guard eligible else { return .notEligible }
        if unfavourable.count >= 2 { return .poorVeryLikely }
        if !favourable.isEmpty { return .goodLikely }
        return .indeterminate
    }

    public var advisories: [String] {
        var a: [String] = []
        if !eligible {
            if hoursSinceROSC < 72 { a.append("Most signs can be recorded before 72 h, but conclusions are made only at the clinical assessment at 72 h or later.") }
            if !confoundersExcluded { a.append("Exclude major confounders first: \(PostAnoxic.confounders.joined(separator: ", ")).") }
            if gcsMotor == 6 { a.append("GCS-M 6 (obeys commands): the patient is not comatose; the algorithm does not apply.") }
        }
        if outcome == .poorVeryLikely && !favourable.isEmpty {
            a.append("Discordant findings: favourable signs are also present. Re-check confounders and test quality before concluding.")
        }
        if outcome == .indeterminate {
            a.append("Repeat the brain CT if the first one showed no hypoxic-ischaemic injury; continue observation.")
        }
        a.append("Keep discussions about withdrawal of life-sustaining treatment separate from the prognostic assessment; consider age, comorbidity, organ function and patient preferences.")
        return a
    }

    public var summary: String { "Post-anoxic (ERC-ESICM 2025): \(outcome.title) · \(unfavourable.count) unfavourable, \(favourable.count) favourable" }
}

public enum PostAnoxicReferences {
    public static let nolan2025 = Reference(
        id: "nolan2025",
        citation: "Nolan JP, Sandroni C, Cariou A, et al. European Resuscitation Council and European Society of Intensive Care Medicine Guidelines 2025: Post-Resuscitation Care. Resuscitation. 2025;215:110809.",
        doi: "10.1016/j.resuscitation.2025.110809",
        status: .verified,
        note: "Full text in resources/articles (PIIS0300957225003211.pdf). Checklist reproduces Fig. 5 and its notes. Co-published in Intensive Care Med.")
    public static let all = [nolan2025]
}
