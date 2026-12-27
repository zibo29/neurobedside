import Foundation

// MARK: - Embolic stroke of undetermined source, RoPE score and PASCAL

/// ESUS criteria (Hart 2014), RoPE score (Kent 2013) and PASCAL classification (Kent 2021).
/// Sources and choices: docs/CLINICAL_LOGIC.md.
public enum ESUS {
    /// Findings that give the stroke another classification. ESUS = all four looked for and absent.
    public enum Finding: String, Codable, CaseIterable, Sendable, Identifiable {
        case lacunar, stenosis, cardiac, other
        public var id: String { rawValue }
        public var title: String {
            switch self {
            case .lacunar: return tr("Lacunar infarct")
            case .stenosis: return tr("Stenosis of 50% or more")
            case .cardiac: return tr("Major cardioembolic source")
            case .other: return tr("Another specific cause")
            }
        }
        public var detail: String {
            switch self {
            case .lacunar: return tr("Subcortical infarct in the territory of a small penetrating artery, up to 1.5 cm on CT or 2.0 cm on diffusion MRI.")
            case .stenosis: return tr("Atherosclerosis of an extracranial or intracranial artery that supplies the ischaemic area.")
            case .cardiac: return tr("Atrial fibrillation or flutter, intracardiac thrombus, prosthetic valve, mitral stenosis, cardiac tumour, myocardial infarction in the last 4 weeks, ejection fraction < 30%, endocarditis or vegetations.")
            case .other: return tr("Dissection, arteritis, vasospasm or migraine, drug use.")
            }
        }
    }

    public enum Verdict: Equatable, Sendable {
        case esus
        case otherCause([Finding])
    }

    /// Points for age, 18 years or older.
    public static func agePoints(_ age: Double) -> Int? {
        switch age {
        case ..<18: return nil
        case ..<30: return 5
        case ..<40: return 4
        case ..<50: return 3
        case ..<60: return 2
        case ..<70: return 1
        case ...120: return 0
        default: return nil
        }
    }

    /// Fraction of strokes attributable to the foramen ovale, %, with its 95% CI.
    public static func attributable(_ rope: Int) -> (value: Int, ci: ClosedRange<Int>) {
        switch rope {
        case ...3: return (0, 0...4)
        case 4: return (38, 25...48)
        case 5: return (34, 21...45)
        case 6: return (62, 54...68)
        case 7: return (72, 66...76)
        case 8: return (84, 79...87)
        default: return (88, 83...91)
        }
    }

    public enum PASCAL: String, Codable, Sendable {
        case unlikely, possible, probable
        public var title: String {
            switch self {
            case .unlikely: return tr("PFO unlikely to be the cause")
            case .possible: return tr("PFO possibly the cause")
            case .probable: return tr("PFO probably the cause")
            }
        }
        /// Effect of device closure on recurrent stroke, patients aged 18–60.
        public var closure: String {
            switch self {
            case .unlikely: return tr("Closure showed no benefit: HR 1.14 (95% CI 0.53–2.46).")
            case .possible: return tr("Closure reduced recurrent stroke: HR 0.38 (95% CI 0.22–0.65).")
            case .probable: return tr("Closure reduced recurrent stroke: HR 0.10 (95% CI 0.03–0.35).")
            }
        }
    }

    public static let guide = HelpGuide(
        howToElicit: [
            tr("Brain CT or MRI: type and site of the infarct."),
            tr("CT or MR angiography, or ultrasound, of the neck and intracranial arteries."),
            tr("12-lead ECG and at least 24 h of rhythm monitoring."),
            tr("Echocardiography. With no cause found, look for a foramen ovale with contrast (bubbles)."),
            tr("Use RoPE only when no other cause is found and a foramen ovale is present.")
        ],
        whatCounts: [
            tr("RoPE: 1 point each for no hypertension, no diabetes, no previous stroke or TIA, non-smoker and cortical infarct; 0–5 points for age. Total 0–10."),
            tr("Large shunt: more than 20 bubbles in the left atrium on transoesophageal echocardiography."),
            tr("Atrial septal aneurysm: excursion of 10 mm or more from the midline."),
            tr("PASCAL: RoPE of 7 or more and a high-risk foramen ovale (large shunt or aneurysm) = probable; only one of the two = possible; neither = unlikely.")
        ],
        pitfalls: [
            tr("ESUS is a working diagnosis: look for hidden atrial fibrillation with prolonged monitoring."),
            tr("ESUS alone is not a reason for anticoagulants: dabigatran did not prove better than aspirin, nor did apixaban in atrial cardiopathy."),
            tr("A high RoPE means that the foramen ovale is a likely cause, and also a lower risk of recurrence."),
            tr("Over 60 years there is not enough evidence to recommend closure.")
        ],
        referenceIDs: ["hart2014", "nouh2016", "kent2013", "kent2021", "caso2024", "diener2019", "kamel2024"])
}

public struct ESUSPayload: Codable, Sendable, Equatable {
    /// Finding id → present.
    public var findings: [String: Bool] = [:]
    public var age: Double?
    public var hypertension: Bool?
    public var diabetes: Bool?
    public var previousStroke: Bool?
    public var smoker: Bool?
    public var corticalInfarct: Bool?
    public var foramenOvale: Bool?
    public var largeShunt: Bool?
    public var septalAneurysm: Bool?
    public var notes = ""
    public init() {}

    public var isEmpty: Bool { self == ESUSPayload() }

    /// One cause is enough to exclude ESUS; ESUS needs all four answers.
    public var verdict: ESUS.Verdict? {
        let present = ESUS.Finding.allCases.filter { findings[$0.rawValue] == true }
        if !present.isEmpty { return .otherCause(present) }
        return ESUS.Finding.allCases.allSatisfy { findings[$0.rawValue] == false } ? .esus : nil
    }

    public var rope: Int? {
        guard let age, let agePoints = ESUS.agePoints(age), let hypertension, let diabetes, let previousStroke, let smoker, let corticalInfarct
        else { return nil }
        return agePoints + [!hypertension, !diabetes, !previousStroke, !smoker, corticalInfarct].filter { $0 }.count
    }

    public var pascal: ESUS.PASCAL? {
        guard foramenOvale == true, let rope, let largeShunt, let septalAneurysm else { return nil }
        switch (rope >= 7, largeShunt || septalAneurysm) {
        case (true, true): return .probable
        case (false, false): return .unlikely
        default: return .possible
        }
    }

    public var summary: String {
        var parts: [String] = []
        switch verdict {
        case .esus?: parts.append(tr("ESUS criteria met"))
        case .otherCause(let f)?: parts.append(trf("ESUS excluded: %@", f.map(\.title).joined(separator: ", ")))
        case nil: parts.append(tr("ESUS: incomplete"))
        }
        if let rope { parts.append(trf("RoPE %d/10", rope)) }
        if let pascal { parts.append(pascal.title) }
        return parts.joined(separator: " · ")
    }
}

public enum ESUSReferences {
    public static let hart2014 = Reference(
        id: "hart2014",
        citation: "Hart RG, Diener HC, Coutts SB, et al. Embolic strokes of undetermined source: the case for a new clinical construct. Lancet Neurol. 2014;13(4):429-438.",
        doi: "10.1016/S1474-4422(13)70310-7",
        status: .partiallyVerified,
        note: "Abstract read. The detailed criteria were read in Nouh 2016 and MDCalc; the minimum tests (24 h of rhythm monitoring) come from secondary sources.")
    public static let nouh2016 = Reference(
        id: "nouh2016",
        citation: "Nouh A, Hussain M, Mehta T, Yaghi S. Embolic strokes of unknown source and cryptogenic stroke: implications in clinical practice. Front Neurol. 2016;7:37.",
        doi: "10.3389/fneur.2016.00037",
        status: .verified,
        note: "Criteria read in the text.")
    public static let kent2013 = Reference(
        id: "kent2013",
        citation: "Kent DM, Ruthazer R, Weimar C, et al. An index to identify stroke-related vs incidental patent foramen ovale in cryptogenic stroke. Neurology. 2013;81(7):619-625.",
        doi: "10.1212/WNL.0b013e3182a08d59",
        status: .verified,
        note: "Abstract read; points checked in the ESO 2024 guideline (Table 6), attributable fractions in Gąsiorek et al. (doi 10.5603/CJ.a2018.0046, Table 3).")
    public static let kent2021 = Reference(
        id: "kent2021",
        citation: "Kent DM, Saver JL, Kasner SE, et al. Heterogeneity of treatment effects in an analysis of pooled individual patient data from randomized trials of device closure of patent foramen ovale after stroke. JAMA. 2021;326(22):2277-2286.",
        doi: "10.1001/jama.2021.20956",
        status: .verified,
        note: "PASCAL categories, definitions and hazard ratios read in the text.")
    public static let caso2024 = Reference(
        id: "caso2024",
        citation: "Caso V, Turc G, Abdul-Rahim AH, et al. European Stroke Organisation (ESO) guidelines on the diagnosis and management of patent foramen ovale (PFO) after stroke. Eur Stroke J. 2024;9(4):800-834.",
        doi: "10.1177/23969873241247978",
        status: .verified,
        note: "Closure plus antiplatelets recommended at 18–60 years when the stroke is associated with the foramen ovale; no evidence-based recommendation above 60.")
    public static let diener2019 = Reference(
        id: "diener2019",
        citation: "Diener HC, Sacco RL, Easton JD, et al. Dabigatran for prevention of stroke after embolic stroke of undetermined source (RE-SPECT ESUS). N Engl J Med. 2019;380(20):1906-1917.",
        doi: "10.1056/NEJMoa1813959",
        status: .verified,
        note: "Abstract read.")
    public static let kamel2024 = Reference(
        id: "kamel2024",
        citation: "Kamel H, Longstreth WT, Tirschwell DL, et al. Apixaban to prevent recurrence after cryptogenic stroke in patients with atrial cardiopathy (ARCADIA). JAMA. 2024;331(7):573-581.",
        doi: "10.1001/jama.2023.27188",
        status: .verified,
        note: "Abstract read.")
    public static let all = [hart2014, nouh2016, kent2013, kent2021, caso2024, diener2019, kamel2024]
}
