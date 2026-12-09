import Foundation

// MARK: - NIHSS

/// NIH Stroke Scale (Brott 1989), 15 items, total 0–42. Item wording follows the standard NINDS form and
/// the Italian version used by Dave's unit (Sapienza University; resources/articles/29_NIHSS.pdf).
/// Items marked UN/NT (amputation, joint fusion, intubation) are not added to the total.
public enum NIHSS {
    private static let ref = ["brott1989", "nihssItalian"]

    private static func motor(_ id: String, _ title: String, seconds: Int, position: String) -> OrdinalItem {
        OrdinalItem(id: id, title: title, options: [
            ScoreOption(score: 0, label: "No drift", detail: "Holds position for full \(seconds) s."),
            ScoreOption(score: 1, label: "Drift", detail: "Drifts down before \(seconds) s, does not hit bed/support."),
            ScoreOption(score: 2, label: "Some effort against gravity", detail: "Falls to bed before \(seconds) s, some effort against gravity."),
            ScoreOption(score: 3, label: "No effort against gravity", detail: "Limb falls, gravity eliminated movement only."),
            ScoreOption(score: 4, label: "No movement", detail: ""),
            ScoreOption(score: nil, label: "UN", detail: "Amputation or joint fusion: explain in notes.")
        ], guide: HelpGuide(
            howToElicit: [position, "Test each limb in turn, starting with the non-paretic one. Use voice and pantomime in aphasic patients; noxious stimulus is not used."],
            whatCounts: ["Count aloud and watch for drift during the whole \(seconds) s."],
            pitfalls: ["Only amputation or joint fusion allow UN; explain the reason in the notes."],
            referenceIDs: ref))
    }

    public static let items: [OrdinalItem] = [
        OrdinalItem(id: "nihss.1a", title: "1a. Level of consciousness", options: [
            ScoreOption(score: 0, label: "Alert", detail: "Keenly responsive."),
            ScoreOption(score: 1, label: "Not alert, arousable by minor stimulation", detail: ""),
            ScoreOption(score: 2, label: "Not alert, requires repeated/strong stimulation", detail: "Or obtunded, needs painful stimuli for non-stereotyped movements."),
            ScoreOption(score: 3, label: "Unresponsive / reflex responses only", detail: "Only reflex motor or autonomic responses, or totally flaccid.")
        ], guide: HelpGuide(howToElicit: ["Score even if testing is limited by tube, trauma or language barrier.", "3 only if no movement other than reflexive posturing in response to noxious stimulation."], whatCounts: ["Best level of alertness."], referenceIDs: ref)),
        OrdinalItem(id: "nihss.1b", title: "1b. LOC questions (month, age)", options: [
            ScoreOption(score: 0, label: "Both correct", detail: ""),
            ScoreOption(score: 1, label: "One correct", detail: "Also: intubated, orotracheal trauma, severe dysarthria, language barrier."),
            ScoreOption(score: 2, label: "Neither correct", detail: "Also: aphasic or stuporous patients who do not understand.")
        ], guide: HelpGuide(howToElicit: ["Ask the month and the patient's age.", "Grade only the first answer; no help or hints."], whatCounts: ["Exact answer only; close is not correct."], referenceIDs: ref)),
        OrdinalItem(id: "nihss.1c", title: "1c. LOC commands", options: [
            ScoreOption(score: 0, label: "Both performed", detail: ""),
            ScoreOption(score: 1, label: "One performed", detail: ""),
            ScoreOption(score: 2, label: "Neither performed", detail: "")
        ], guide: HelpGuide(howToElicit: ["'Open and close your eyes', then 'Grip and release your hand' (non-paretic hand).", "If no response, pantomime. Substitute another one-step command if hands cannot be used."], whatCounts: ["An unequivocal attempt counts even if not completed because of weakness. Only the first attempt is scored."], referenceIDs: ref)),
        OrdinalItem(id: "nihss.2", title: "2. Best gaze", options: [
            ScoreOption(score: 0, label: "Normal", detail: ""),
            ScoreOption(score: 1, label: "Partial gaze palsy", detail: "Abnormal in one or both eyes, no forced deviation; or isolated III, IV, VI palsy."),
            ScoreOption(score: 2, label: "Forced deviation / total gaze paresis", detail: "Not overcome by oculocephalic manoeuvre.")
        ], guide: HelpGuide(howToElicit: ["Test horizontal eye movements only, voluntary or reflexive (oculocephalic).", "In aphasic patients, establish eye contact and move around the bed."], whatCounts: ["Conjugate deviation overcome by voluntary or reflexive activity = 1."], referenceIDs: ref)),
        OrdinalItem(id: "nihss.3", title: "3. Visual fields", options: [
            ScoreOption(score: 0, label: "No visual loss", detail: ""),
            ScoreOption(score: 1, label: "Partial hemianopia", detail: "Including quadrantanopia; clear asymmetry."),
            ScoreOption(score: 2, label: "Complete hemianopia", detail: ""),
            ScoreOption(score: 3, label: "Bilateral hemianopia", detail: "Including cortical blindness.")
        ], guide: HelpGuide(howToElicit: ["Confrontation: upper and lower quadrants, finger counting or visual threat.", "Then double simultaneous stimulation (result used for item 11)."], whatCounts: ["Monocular blindness: score the fields of the other eye."], referenceIDs: ref)),
        OrdinalItem(id: "nihss.4", title: "4. Facial palsy", options: [
            ScoreOption(score: 0, label: "Normal", detail: "Symmetrical movements."),
            ScoreOption(score: 1, label: "Minor paralysis", detail: "Flattened nasolabial fold, asymmetry on smiling."),
            ScoreOption(score: 2, label: "Partial paralysis", detail: "Total or near-total paralysis of lower face."),
            ScoreOption(score: 3, label: "Complete paralysis", detail: "Upper and lower face, one or both sides.")
        ], guide: HelpGuide(howToElicit: ["'Show me your teeth', 'Raise your eyebrows', 'Close your eyes tightly'; use pantomime if needed.", "In poorly responsive patients, grade the grimace to noxious stimuli."], whatCounts: ["Remove tape/tubes obscuring the face if possible."], referenceIDs: ref)),
        motor("nihss.5a", "5a. Motor – left arm", seconds: 10, position: "Arms extended, palms down, 90° if sitting or 45° if supine."),
        motor("nihss.5b", "5b. Motor – right arm", seconds: 10, position: "Arms extended, palms down, 90° if sitting or 45° if supine."),
        motor("nihss.6a", "6a. Motor – left leg", seconds: 5, position: "Leg at 30°, always tested supine."),
        motor("nihss.6b", "6b. Motor – right leg", seconds: 5, position: "Leg at 30°, always tested supine."),
        OrdinalItem(id: "nihss.7", title: "7. Limb ataxia", options: [
            ScoreOption(score: 0, label: "Absent", detail: ""),
            ScoreOption(score: 1, label: "Present in one limb", detail: ""),
            ScoreOption(score: 2, label: "Present in two limbs", detail: ""),
            ScoreOption(score: nil, label: "UN", detail: "Amputation or joint fusion.")
        ], guide: HelpGuide(howToElicit: ["Finger-nose-finger and heel-shin on both sides, eyes open."], whatCounts: ["Ataxia scored only if out of proportion to weakness."], pitfalls: ["Absent if the patient cannot understand or is paralysed."], referenceIDs: ref)),
        OrdinalItem(id: "nihss.8", title: "8. Sensory", options: [
            ScoreOption(score: 0, label: "Normal", detail: ""),
            ScoreOption(score: 1, label: "Mild-moderate loss", detail: "Pinprick less sharp or dull, but aware of being touched."),
            ScoreOption(score: 2, label: "Severe or total loss", detail: "Not aware of being touched (face, arm, leg).")
        ], guide: HelpGuide(howToElicit: ["Pinprick on face, arms (not hands), legs, trunk; compare sides.", "In obtunded/aphasic patients, observe grimace or withdrawal."], whatCounts: ["2 only when severe or total loss is clearly demonstrated. Stupor/aphasia usually 0–1; coma (1a=3) = 2."], referenceIDs: ref)),
        OrdinalItem(id: "nihss.9", title: "9. Best language", options: [
            ScoreOption(score: 0, label: "No aphasia", detail: ""),
            ScoreOption(score: 1, label: "Mild-moderate aphasia", detail: "Some loss of fluency/comprehension; content still identifiable."),
            ScoreOption(score: 2, label: "Severe aphasia", detail: "Fragmentary expression; listener must infer."),
            ScoreOption(score: 3, label: "Mute / global aphasia", detail: "No usable speech or comprehension; also coma.")
        ], guide: HelpGuide(materials: ["NIHSS picture, naming sheet and sentence list"], howToElicit: ["Describe the picture, name the objects, read the sentences.", "Intubated: ask to write."], whatCounts: ["Comatose patient (1a = 3) scores 3."], referenceIDs: ref)),
        OrdinalItem(id: "nihss.10", title: "10. Dysarthria", options: [
            ScoreOption(score: 0, label: "Normal", detail: ""),
            ScoreOption(score: 1, label: "Mild-moderate", detail: "Slurs some words; understood with some difficulty."),
            ScoreOption(score: 2, label: "Severe", detail: "Unintelligible, or mute/anarthric."),
            ScoreOption(score: nil, label: "UN", detail: "Intubated or other physical barrier.")
        ], guide: HelpGuide(howToElicit: ["Read or repeat the NIHSS word list."], whatCounts: ["Grade articulation, not language."], referenceIDs: ref)),
        OrdinalItem(id: "nihss.11", title: "11. Extinction and inattention (neglect)", options: [
            ScoreOption(score: 0, label: "No abnormality", detail: ""),
            ScoreOption(score: 1, label: "Inattention in one modality", detail: "Visual, tactile, auditory, spatial or personal; or extinction to bilateral simultaneous stimulation."),
            ScoreOption(score: 2, label: "Profound hemi-inattention", detail: "More than one modality; does not recognise own hand.")
        ], guide: HelpGuide(howToElicit: ["Use information from the previous items; test double simultaneous visual and tactile stimulation."], whatCounts: ["Aphasic patients who attend to both sides score 0."], referenceIDs: ref))
    ]

    /// Total of scored items (UN items excluded), or nil if any item is still unanswered.
    public static func total(_ scores: [String: ScoreOption]) -> Int? {
        guard items.allSatisfy({ scores[$0.id] != nil }) else { return nil }
        return items.compactMap { scores[$0.id]?.score }.reduce(0, +)
    }

    /// Severity bands from the Italian form (secondary source: Hage 2011). Not a validated classification.
    public static func severity(_ total: Int) -> String {
        switch total {
        case 0: return "No stroke symptoms"
        case 1...4: return "Minor stroke"
        case 5...15: return "Moderate stroke"
        case 16...20: return "Moderate to severe stroke"
        default: return "Severe stroke"
        }
    }
}

// MARK: - ICH score

/// ICH score (Hemphill 2001): GCS, volume, IVH, infratentorial origin, age; 0–6.
public struct ICHScoreInput: Codable, Sendable, Equatable {
    public var gcs: Int = 15
    public var volumeML: Double = 0
    public var intraventricular = false
    public var infratentorial = false
    public var age: Int = 60
    public init() {}

    public var gcsPoints: Int { gcs <= 4 ? 2 : (gcs <= 12 ? 1 : 0) }
    public var score: Int {
        gcsPoints + (volumeML >= 30 ? 1 : 0) + (intraventricular ? 1 : 0) + (infratentorial ? 1 : 0) + (age >= 80 ? 1 : 0)
    }
    /// ABC/2 volume estimate (cm³ = mL): A, B, C in cm.
    public static func abc2(a: Double, b: Double, c: Double) -> Double { a * b * c / 2 }

    /// 30-day mortality in the derivation cohort (n = 152). Score 0 → 0% and 5 → 100% are stated in the
    /// abstract (verified); intermediate values are from the paper's results (partially verified).
    public static let derivationMortality: [Int: Int] = [0: 0, 1: 13, 2: 26, 3: 72, 4: 97, 5: 100]
}

public enum PathologyReferences {
    public static let brott1989 = Reference(
        id: "brott1989",
        citation: "Brott T, Adams HP Jr, Olinger CP, et al. Measurements of acute cerebral infarction: a clinical examination scale. Stroke. 1989;20(7):864-870.",
        doi: "10.1161/01.str.20.7.864",
        status: .partiallyVerified,
        note: "Title, journal, year and DOI checked (PubMed 2749846); author list and end page not re-checked.")
    public static let nihssItalian = Reference(
        id: "nihssItalian",
        citation: "NIH Stroke Scale – versione italiana, Dipartimento di Scienze Neurologiche, Università degli Studi di Roma 'La Sapienza' (form in use, Servizio Sanitario Regionale Emilia-Romagna).",
        status: .verified,
        note: "Form in resources/articles/29_NIHSS.pdf; item scoring checked against it. Severity bands on the form cite Hage V, Nurse.Com Nursing Spectrum 2011;24(15):44-49 (secondary nursing source, not verified).")
    public static let hemphill2001 = Reference(
        id: "hemphill2001",
        citation: "Hemphill JC 3rd, Bonovich DC, Besmertis L, Manley GT, Johnston SC. The ICH score: a simple, reliable grading scale for intracerebral hemorrhage. Stroke. 2001;32(4):891-897.",
        doi: "10.1161/01.str.32.4.891",
        status: .verified,
        note: "PubMed 11283388: components, points, score 0 (0%) and 5 (100%) 30-day mortality checked. Intermediate mortality values and cohort size (n = 152) not re-checked against the full text.")
    public static let kothari1996 = Reference(
        id: "kothari1996",
        citation: "Kothari RU, Brott T, Broderick JP, et al. The ABCs of measuring intracerebral hemorrhage volumes. Stroke. 1996;27(8):1304-1305.",
        doi: "10.1161/01.str.27.8.1304",
        status: .notVerified)
    public static let greenberg2022 = Reference(
        id: "greenberg2022",
        citation: "Greenberg SM, Ziai WC, Cordonnier C, et al. 2022 Guideline for the management of patients with spontaneous intracerebral hemorrhage: a guideline from the AHA/ASA. Stroke. 2022;53(7):e282-e361.",
        doi: "10.1161/STR.0000000000000407",
        status: .partiallyVerified,
        note: "PubMed 35579034. Cautions against using prognostic scores alone to limit care (self-fulfilling prophecy).")

    public static let all = [brott1989, nihssItalian, hemphill2001, kothari1996, greenberg2022]
}
