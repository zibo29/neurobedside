import Foundation

// MARK: - NIHSS

/// NIH Stroke Scale (Brott 1989), 15 items, total 0–42. Item wording follows the standard NINDS form and
/// the Italian version used by Dave's unit (Sapienza University; resources/articles/29_NIHSS.pdf).
/// Items marked UN/NT (amputation, joint fusion, intubation) are not added to the total.
public enum NIHSS {
    private static let ref = ["brott1989", "nihssItalian"]

    private static func motor(_ id: String, _ title: String, seconds: Int, position: String) -> OrdinalItem {
        OrdinalItem(id: id, title: title, options: [
            ScoreOption(score: 0, label: tr("No drift"), detail: trf("Holds position for full %d s.", seconds)),
            ScoreOption(score: 1, label: tr("Drift"), detail: trf("Drifts down before %d s, does not hit bed/support.", seconds)),
            ScoreOption(score: 2, label: tr("Some effort against gravity"), detail: trf("Falls to bed before %d s, some effort against gravity.", seconds)),
            ScoreOption(score: 3, label: tr("No effort against gravity"), detail: tr("Limb falls, gravity eliminated movement only.")),
            ScoreOption(score: 4, label: tr("No movement"), detail: ""),
            ScoreOption(score: nil, label: tr("UN"), detail: tr("Amputation or joint fusion: explain in notes."))
        ], guide: HelpGuide(
            howToElicit: [position, tr("Test each limb in turn, starting with the non-paretic one. Use voice and pantomime in aphasic patients; noxious stimulus is not used.")],
            whatCounts: [trf("Count aloud and watch for drift during the whole %d s.", seconds)],
            pitfalls: [tr("Only amputation or joint fusion allow UN; explain the reason in the notes.")],
            referenceIDs: ref))
    }

    public static let items: [OrdinalItem] = [
        OrdinalItem(id: "nihss.1a", title: tr("1a. Level of consciousness"), options: [
            ScoreOption(score: 0, label: tr("Alert"), detail: tr("Keenly responsive.")),
            ScoreOption(score: 1, label: tr("Not alert, arousable by minor stimulation"), detail: ""),
            ScoreOption(score: 2, label: tr("Not alert, requires repeated/strong stimulation"), detail: tr("Or obtunded, needs painful stimuli for non-stereotyped movements.")),
            ScoreOption(score: 3, label: tr("Unresponsive / reflex responses only"), detail: tr("Only reflex motor or autonomic responses, or totally flaccid."))
        ], guide: HelpGuide(howToElicit: [tr("Score even if testing is limited by tube, trauma or language barrier."), tr("3 only if no movement other than reflexive posturing in response to noxious stimulation.")], whatCounts: [tr("Best level of alertness.")], referenceIDs: ref)),
        OrdinalItem(id: "nihss.1b", title: tr("1b. LOC questions (month, age)"), options: [
            ScoreOption(score: 0, label: tr("Both correct"), detail: ""),
            ScoreOption(score: 1, label: tr("One correct"), detail: tr("Also: intubated, orotracheal trauma, severe dysarthria, language barrier.")),
            ScoreOption(score: 2, label: tr("Neither correct"), detail: tr("Also: aphasic or stuporous patients who do not understand."))
        ], guide: HelpGuide(howToElicit: [tr("Ask the month and the patient's age."), tr("Grade only the first answer; no help or hints.")], whatCounts: [tr("Exact answer only; close is not correct.")], referenceIDs: ref)),
        OrdinalItem(id: "nihss.1c", title: tr("1c. LOC commands"), options: [
            ScoreOption(score: 0, label: tr("Both performed"), detail: ""),
            ScoreOption(score: 1, label: tr("One performed"), detail: ""),
            ScoreOption(score: 2, label: tr("Neither performed"), detail: "")
        ], guide: HelpGuide(howToElicit: [tr("'Open and close your eyes', then 'Grip and release your hand' (non-paretic hand)."), tr("If no response, pantomime. Substitute another one-step command if hands cannot be used.")], whatCounts: [tr("An unequivocal attempt counts even if not completed because of weakness. Only the first attempt is scored.")], referenceIDs: ref)),
        OrdinalItem(id: "nihss.2", title: tr("2. Best gaze"), options: [
            ScoreOption(score: 0, label: tr("Normal"), detail: ""),
            ScoreOption(score: 1, label: tr("Partial gaze palsy"), detail: tr("Abnormal in one or both eyes, no forced deviation; or isolated III, IV, VI palsy.")),
            ScoreOption(score: 2, label: tr("Forced deviation / total gaze paresis"), detail: tr("Not overcome by oculocephalic manoeuvre."))
        ], guide: HelpGuide(howToElicit: [tr("Test horizontal eye movements only, voluntary or reflexive (oculocephalic)."), tr("In aphasic patients, establish eye contact and move around the bed.")], whatCounts: [tr("Conjugate deviation overcome by voluntary or reflexive activity = 1.")], referenceIDs: ref)),
        OrdinalItem(id: "nihss.3", title: tr("3. Visual fields"), options: [
            ScoreOption(score: 0, label: tr("No visual loss"), detail: ""),
            ScoreOption(score: 1, label: tr("Partial hemianopia"), detail: tr("Including quadrantanopia; clear asymmetry.")),
            ScoreOption(score: 2, label: tr("Complete hemianopia"), detail: ""),
            ScoreOption(score: 3, label: tr("Bilateral hemianopia"), detail: tr("Including cortical blindness."))
        ], guide: HelpGuide(howToElicit: [tr("Confrontation: upper and lower quadrants, finger counting or visual threat."), tr("Then double simultaneous stimulation (result used for item 11).")], whatCounts: [tr("Monocular blindness: score the fields of the other eye.")], referenceIDs: ref)),
        OrdinalItem(id: "nihss.4", title: tr("4. Facial palsy"), options: [
            ScoreOption(score: 0, label: tr("Normal"), detail: tr("Symmetrical movements.")),
            ScoreOption(score: 1, label: tr("Minor paralysis"), detail: tr("Flattened nasolabial fold, asymmetry on smiling.")),
            ScoreOption(score: 2, label: tr("Partial paralysis"), detail: tr("Total or near-total paralysis of lower face.")),
            ScoreOption(score: 3, label: tr("Complete paralysis"), detail: tr("Upper and lower face, one or both sides."))
        ], guide: HelpGuide(howToElicit: [tr("'Show me your teeth', 'Raise your eyebrows', 'Close your eyes tightly'; use pantomime if needed."), tr("In poorly responsive patients, grade the grimace to noxious stimuli.")], whatCounts: [tr("Remove tape/tubes obscuring the face if possible.")], referenceIDs: ref)),
        motor("nihss.5a", tr("5a. Motor – left arm"), seconds: 10, position: tr("Arms extended, palms down, 90° if sitting or 45° if supine.")),
        motor("nihss.5b", tr("5b. Motor – right arm"), seconds: 10, position: tr("Arms extended, palms down, 90° if sitting or 45° if supine.")),
        motor("nihss.6a", tr("6a. Motor – left leg"), seconds: 5, position: tr("Leg at 30°, always tested supine.")),
        motor("nihss.6b", tr("6b. Motor – right leg"), seconds: 5, position: tr("Leg at 30°, always tested supine.")),
        OrdinalItem(id: "nihss.7", title: tr("7. Limb ataxia"), options: [
            ScoreOption(score: 0, label: tr("Absent"), detail: ""),
            ScoreOption(score: 1, label: tr("Present in one limb"), detail: ""),
            ScoreOption(score: 2, label: tr("Present in two limbs"), detail: ""),
            ScoreOption(score: nil, label: tr("UN"), detail: tr("Amputation or joint fusion."))
        ], guide: HelpGuide(howToElicit: [tr("Finger-nose-finger and heel-shin on both sides, eyes open.")], whatCounts: [tr("Ataxia scored only if out of proportion to weakness.")], pitfalls: [tr("Absent if the patient cannot understand or is paralysed.")], referenceIDs: ref)),
        OrdinalItem(id: "nihss.8", title: tr("8. Sensory"), options: [
            ScoreOption(score: 0, label: tr("Normal"), detail: ""),
            ScoreOption(score: 1, label: tr("Mild-moderate loss"), detail: tr("Pinprick less sharp or dull, but aware of being touched.")),
            ScoreOption(score: 2, label: tr("Severe or total loss"), detail: tr("Not aware of being touched (face, arm, leg)."))
        ], guide: HelpGuide(howToElicit: [tr("Pinprick on face, arms (not hands), legs, trunk; compare sides."), tr("In obtunded/aphasic patients, observe grimace or withdrawal.")], whatCounts: [tr("2 only when severe or total loss is clearly demonstrated. Stupor/aphasia usually 0–1; coma (1a=3) = 2.")], referenceIDs: ref)),
        OrdinalItem(id: "nihss.9", title: tr("9. Best language"), options: [
            ScoreOption(score: 0, label: tr("No aphasia"), detail: ""),
            ScoreOption(score: 1, label: tr("Mild-moderate aphasia"), detail: tr("Some loss of fluency/comprehension; content still identifiable.")),
            ScoreOption(score: 2, label: tr("Severe aphasia"), detail: tr("Fragmentary expression; listener must infer.")),
            ScoreOption(score: 3, label: tr("Mute / global aphasia"), detail: tr("No usable speech or comprehension; also coma."))
        ], guide: HelpGuide(materials: [tr("NIHSS picture, naming sheet and sentence list")], howToElicit: [tr("Describe the picture, name the objects, read the sentences."), tr("Intubated: ask to write.")], whatCounts: [tr("Comatose patient (1a = 3) scores 3.")], referenceIDs: ref)),
        OrdinalItem(id: "nihss.10", title: tr("10. Dysarthria"), options: [
            ScoreOption(score: 0, label: tr("Normal"), detail: ""),
            ScoreOption(score: 1, label: tr("Mild-moderate"), detail: tr("Slurs some words; understood with some difficulty.")),
            ScoreOption(score: 2, label: tr("Severe"), detail: tr("Unintelligible, or mute/anarthric.")),
            ScoreOption(score: nil, label: tr("UN"), detail: tr("Intubated or other physical barrier."))
        ], guide: HelpGuide(howToElicit: [tr("Read or repeat the NIHSS word list.")], whatCounts: [tr("Grade articulation, not language.")], referenceIDs: ref)),
        OrdinalItem(id: "nihss.11", title: tr("11. Extinction and inattention (neglect)"), options: [
            ScoreOption(score: 0, label: tr("No abnormality"), detail: ""),
            ScoreOption(score: 1, label: tr("Inattention in one modality"), detail: tr("Visual, tactile, auditory, spatial or personal; or extinction to bilateral simultaneous stimulation.")),
            ScoreOption(score: 2, label: tr("Profound hemi-inattention"), detail: tr("More than one modality; does not recognise own hand."))
        ], guide: HelpGuide(howToElicit: [tr("Use information from the previous items; test double simultaneous visual and tactile stimulation.")], whatCounts: [tr("Aphasic patients who attend to both sides score 0.")], referenceIDs: ref))
    ]

    /// Total of scored items (UN items excluded), or nil if any item is still unanswered.
    public static func total(_ scores: [String: ScoreOption]) -> Int? {
        guard items.allSatisfy({ scores[$0.id] != nil }) else { return nil }
        return items.compactMap { scores[$0.id]?.score }.reduce(0, +)
    }

    /// Severity bands from the Italian form (secondary source: Hage 2011). Not a validated classification.
    public static func severity(_ total: Int) -> String {
        switch total {
        case 0: return tr("No stroke symptoms")
        case 1...4: return tr("Minor stroke")
        case 5...15: return tr("Moderate stroke")
        case 16...20: return tr("Moderate to severe stroke")
        default: return tr("Severe stroke")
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
    /// C for ABC/2 (cm), Kothari 1996: each slice is compared with the slice where the bleed is largest.
    /// ≥ 75% of that area counts as 1 slice, 25–75% as 0.5, < 25% is not counted. C = weighted count × slice thickness.
    public static func cFromSlices(full: Int, half: Int, thicknessMM: Double) -> Double? {
        guard full >= 0, half >= 0, full + half > 0, thicknessMM > 0 else { return nil }
        return (Double(full) + 0.5 * Double(half)) * thicknessMM / 10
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
        status: .partiallyVerified,
        note: "PubMed 8711791 abstract: C = number of CT slices with haemorrhage × slice thickness. Slice weighting (≥ 75% = 1, 25–75% = 0.5, < 25% = 0, compared with the largest slice) taken from a secondary description citing Kothari 1996 (PMC2697964); full text not re-checked.")
    public static let huttner2006 = Reference(
        id: "huttner2006",
        citation: "Huttner HB, et al. Comparison of ABC/2 estimation technique to computer-assisted planimetric analysis in warfarin-related intracerebral parenchymal hemorrhage. Stroke. 2006;37(2):404-408.",
        doi: "10.1161/01.STR.0000198806.67472.5c",
        status: .partiallyVerified,
        note: "PubMed 16373654: ABC/2 overestimates irregular (+14.9%) and separated/multinodular (+32.1%) anticoagulant-related bleeds. Author list not re-checked.")
    public static let greenberg2022 = Reference(
        id: "greenberg2022",
        citation: "Greenberg SM, Ziai WC, Cordonnier C, et al. 2022 Guideline for the management of patients with spontaneous intracerebral hemorrhage: a guideline from the AHA/ASA. Stroke. 2022;53(7):e282-e361.",
        doi: "10.1161/STR.0000000000000407",
        status: .partiallyVerified,
        note: "PubMed 35579034. Cautions against using prognostic scores alone to limit care (self-fulfilling prophecy).")

    public static let all = [brott1989, nihssItalian, hemphill2001, kothari1996, huttner2006, greenberg2022]
}
