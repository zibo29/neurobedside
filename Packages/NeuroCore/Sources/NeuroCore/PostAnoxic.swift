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
            case .noPupillaryAndCornealReflexes: return tr("No pupillary and corneal reflexes at 72 h or later")
            case .bilateralAbsentN20: return tr("Bilaterally absent N20 SSEP wave at 24 h or later")
            case .suppressedEEG: return tr("Suppression or burst-suppression on EEG at 24 h or later")
            case .highNSE: return tr("NSE > 60 µg/L at 48 h and/or 72 h")
            case .statusMyoclonus: return tr("Status myoclonus within 72 h")
            case .diffuseAnoxicInjuryImaging: return tr("Diffuse and extensive hypoxic-ischaemic injury on brain CT (any time) or MRI (after 2 days)")
            }
        }
        /// Earliest time after ROSC at which the sign counts (Fig. 5). Signs with only an upper limit
        /// (status myoclonus within 72 h) or none (CT at any time) return 0.
        public var earliestHours: Int {
            switch self {
            case .noPupillaryAndCornealReflexes: return 72
            case .bilateralAbsentN20, .suppressedEEG: return 24
            case .highNSE: return 48
            case .statusMyoclonus, .diffuseAnoxicInjuryImaging: return 0
            }
        }
        public func isAvailable(hoursSinceROSC h: Int) -> Bool { h >= earliestHours }
        /// Opposite finding of the same test: the two cannot be recorded together.
        public var opposite: Favourable? { Favourable.allCases.first { $0.opposite == self } }
        public var detail: String {
            switch self {
            case .noPupillaryAndCornealReflexes: return tr("Use a pupillometer, when available, to decide that the pupillary light reflex is absent.")
            case .bilateralAbsentN20: return tr("Consider a neuromuscular blocking drug when recording SSEPs.")
            case .suppressedEEG: return tr("Highly malignant EEG patterns.")
            case .highNSE: return tr("Serial NSE at 24, 48 and 72 h; a rising trend further supports poor outcome and limits confounding from haemolysis.")
            case .statusMyoclonus: return tr("Continuous and generalised myoclonus persisting for 30 min or more.")
            case .diffuseAnoxicInjuryImaging: return tr("Marked reduction of grey/white matter ratio on CT, or extensive diffusion restriction on MRI. Have images read by an experienced reader.")
            }
        }
    }

    public enum Favourable: String, CaseIterable, Codable, Identifiable, Sendable {
        case gcsMotor4or5, continuousNormalVoltageEEG, lowNSE, noDiffusionChangesMRI
        public var id: String { rawValue }
        public var label: String {
            switch self {
            case .gcsMotor4or5: return tr("GCS-M 4 or 5")
            case .continuousNormalVoltageEEG: return tr("Continuous, normal-voltage EEG background within 72 h")
            case .lowNSE: return tr("NSE 17 µg/L or less within 72 h")
            case .noDiffusionChangesMRI: return tr("No diffusion changes on MRI at 2–7 days")
            }
        }
        /// Earliest time after ROSC at which the sign counts (Fig. 5); "within 72 h" signs return 0.
        public var earliestHours: Int { self == .noDiffusionChangesMRI ? 48 : 0 }
        public func isAvailable(hoursSinceROSC h: Int) -> Bool { h >= earliestHours }
        /// Opposite finding of the same test: the two cannot be recorded together.
        public var opposite: Unfavourable? {
            switch self {
            case .gcsMotor4or5: return nil
            case .continuousNormalVoltageEEG: return .suppressedEEG
            case .lowNSE: return .highNSE
            case .noDiffusionChangesMRI: return .diffuseAnoxicInjuryImaging
            }
        }
    }

    /// Major confounders listed in the Fig. 5 notes.
    public static let confounders = [
        tr("Analgo-sedation"), tr("Neuromuscular blockade"), tr("Hypothermia"), tr("Severe hypotension"),
        tr("Hypoglycaemia"), tr("Sepsis"), tr("Metabolic and respiratory derangements")
    ]

    public enum Outcome: String, Codable, Sendable {
        case notEligible, poorVeryLikely, goodLikely, indeterminate
        public var title: String {
            switch self {
            case .notEligible: return tr("Algorithm not applicable yet")
            case .poorVeryLikely: return tr("Poor neurological outcome very likely")
            case .goodLikely: return tr("Good neurological outcome likely")
            case .indeterminate: return tr("Indeterminate outcome – observe and re-evaluate")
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

    /// Signs that count at the current time after ROSC; a sign ticked before its time window is ignored.
    public var countedUnfavourable: Set<PostAnoxic.Unfavourable> { unfavourable.filter { $0.isAvailable(hoursSinceROSC: hoursSinceROSC) } }
    /// GCS-M 4 or 5 always follows `gcsMotor`: a stored tick (older assessments) is ignored.
    public var countedFavourable: Set<PostAnoxic.Favourable> {
        var s = favourable.filter { $0.isAvailable(hoursSinceROSC: hoursSinceROSC) }
        if gcsMotor == 4 || gcsMotor == 5 { s.insert(.gcsMotor4or5) } else { s.remove(.gcsMotor4or5) }
        return s
    }

    /// M6 (obeys commands) rules out "unconscious", whatever was tapped before.
    public var isUnconscious: Bool { unconscious && gcsMotor != 6 }

    /// The recorded finding that rules this one out, if any.
    public func exclusion(of s: PostAnoxic.Unfavourable) -> PostAnoxic.Favourable? {
        s.opposite.flatMap { countedFavourable.contains($0) ? $0 : nil }
    }
    public func exclusion(of s: PostAnoxic.Favourable) -> PostAnoxic.Unfavourable? {
        s.opposite.flatMap { countedUnfavourable.contains($0) ? $0 : nil }
    }

    /// Records or removes a sign. Nothing happens if the opposite finding is already recorded; an opposite
    /// left over from outside its time window is dropped, so the two can never count together later.
    public mutating func set(_ s: PostAnoxic.Unfavourable, _ on: Bool) {
        guard on else { unfavourable.remove(s); return }
        guard exclusion(of: s) == nil else { return }
        if let o = s.opposite { favourable.remove(o) }
        unfavourable.insert(s)
    }
    public mutating func set(_ s: PostAnoxic.Favourable, _ on: Bool) {
        guard on else { favourable.remove(s); return }
        guard exclusion(of: s) == nil else { return }
        if let o = s.opposite { unfavourable.remove(o) }
        favourable.insert(s)
    }

    /// Entry criteria (Fig. 5): unconscious, GCS motor ≤ 5 at ≥ 72 h, confounders excluded.
    public var eligible: Bool { isUnconscious && gcsMotor <= 5 && hoursSinceROSC >= 72 && confoundersExcluded }

    public var outcome: PostAnoxic.Outcome {
        guard eligible else { return .notEligible }
        if countedUnfavourable.count >= 2 { return .poorVeryLikely }
        if !countedFavourable.isEmpty { return .goodLikely }
        return .indeterminate
    }

    public var advisories: [String] {
        var a: [String] = []
        if !eligible {
            if hoursSinceROSC < 72 { a.append(tr("Most signs can be recorded before 72 h, but conclusions are made only at the clinical assessment at 72 h or later.")) }
            if !confoundersExcluded { a.append(trf("Exclude major confounders first: %@.", PostAnoxic.confounders.joined(separator: ", "))) }
            if gcsMotor == 6 { a.append(tr("GCS-M 6 (obeys commands): the patient is not comatose; the algorithm does not apply.")) }
        }
        if outcome == .poorVeryLikely && !countedFavourable.isEmpty {
            a.append(tr("Discordant findings: favourable signs are also present. Re-check confounders and test quality before concluding."))
        }
        if outcome == .indeterminate {
            a.append(tr("Repeat the brain CT if the first one showed no hypoxic-ischaemic injury; continue observation."))
        }
        a.append(tr("Keep discussions about withdrawal of life-sustaining treatment separate from the prognostic assessment; consider age, comorbidity, organ function and patient preferences."))
        return a
    }

    public var summary: String { trf("Post-anoxic (ERC-ESICM 2025): %@ · %d unfavourable, %d favourable", outcome.title, countedUnfavourable.count, countedFavourable.count) }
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
