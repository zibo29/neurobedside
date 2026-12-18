import Foundation

/// Practical tips for the ISNCSCI / ASIA exam, in our own words.
/// Usability tips only, from three educational videos (NeuroTraumaReferences.asiaVideos, NOT VERIFIED).
/// Scoring rules stay those of ISNCSCI 2019.
public enum ISNCSCITips {
    private static let refs = ["rupp2021", "isncsciItalian", "asiaVideos"]

    public static let sensory = HelpGuide(
        materials: [tr("Cotton wisp for light touch"), tr("Safety pin for pin prick: sharp and dull end")],
        howToElicit: [
            tr("Patient supine. Let them feel the stimulus on the face first: the face is the normal reference."),
            tr("Pin prick, question 1: is it sharp or dull?"),
            tr("Pin prick, question 2: does it feel the same as on your face?"),
            tr("Not sure? Repeat the same point 10 times.")
        ],
        whatCounts: [
            tr("2 = the same as on the face"),
            tr("1 = felt, but not the same as on the face"),
            tr("0 = not felt; for pin prick also: cannot tell sharp from dull")
        ],
        pitfalls: [
            tr("Fewer than 8 correct sharp/dull answers out of 10 = 0."),
            tr("Light touch and pin prick can stop at different levels: test both everywhere.")
        ],
        referenceIDs: refs)

    public static let motor = HelpGuide(
        howToElicit: [
            tr("Always test supine, also at follow-up: it is safe if the spine is unstable and keeps exams comparable."),
            tr("Put the limb in the right starting position and support it."),
            tr("Score 0–5 only: no plus, minus or half points.")
        ],
        whatCounts: [
            tr("Grade 2 or more needs the full range of movement."),
            tr("Movement without the full range, even with gravity eliminated = 1.")
        ],
        pitfalls: [
            tr("C7: shoulder rotation with a relaxing biceps can imitate elbow extension. Support the elbow and feel the triceps."),
            tr("S1: the calf can look strong with the leg flat on the bed. Check it in the grade 3 position."),
            tr("Cannot be tested (e.g. amputation, cast) = NT, not 0."),
            tr("Weak for another reason (e.g. recent knee surgery): write it in the notes.")
        ],
        referenceIDs: refs)

    public static let sacral = HelpGuide(
        howToElicit: [
            tr("Ask the patient to squeeze your finger as if holding back a bowel movement."),
            tr("If inserting the finger starts a reflex contraction, keep still and wait until it fades."),
            tr("Not sure? Squeeze, relax, squeeze again: feel the difference.")
        ],
        whatCounts: [
            tr("Any anal sensation or voluntary contraction = incomplete injury."),
            tr("Do not skip it: it decides between complete and incomplete.")
        ],
        pitfalls: [
            tr("False yes: resting tone, anal reflex, or squeezing the buttocks."),
            tr("False no: a tense patient who is already squeezing. Ask them to relax first.")
        ],
        referenceIDs: refs)

    /// Steps the app does automatically, explained.
    public static let levels = HelpGuide(
        howToElicit: [
            tr("Sensory level: the lowest level with 2 for both light touch and pin prick, and everything above normal."),
            tr("Motor level: the lowest key muscle with at least 3, if all the muscles above are 5."),
            tr("NLI: the highest of the four levels (sensory and motor, right and left)."),
            tr("Complete only if there is no VAC, no DAP and 0 for every S4-5 sensation.")
        ],
        whatCounts: [
            tr("A = complete. B = sensation only. C and D = some motor function. E = normal."),
            tr("C or D: count the key muscles below the NLI. Half or more with at least 3 = D, fewer = C.")
        ],
        pitfalls: [
            tr("Do not assume that everything above the lesion is normal: use the quick fill only for what you tested."),
            tr("No key muscle between T2 and L1: there the motor level follows the sensory level."),
            tr("ZPP: since 2019 also for incomplete injuries, when sacral motor or sensory function is absent.")
        ],
        referenceIDs: refs)

    /// One short tip for the level being tested.
    public static func tip(for level: String) -> String {
        switch level {
        case "C7": return tr("C7: shoulder rotation with a relaxing biceps can imitate elbow extension. Support the elbow and feel the triceps.")
        case "S1": return tr("S1: the calf can look strong with the leg flat on the bed. Check it in the grade 3 position.")
        case "S4-5": return tr("Wait until any reflex contraction fades, then: squeeze, relax, squeeze again.")
        case "C2", "C3", "C4": return tr("Show touch and pin on the face first: that is the normal reference.")
        default:
            return ISNCSCI.keyMuscles.contains(level)
                ? tr("Supine, limb supported. Without the full range of movement the grade is 1.")
                : tr("Pin: sharp or dull? Same as on the face? Below 8 out of 10 correct = 0.")
        }
    }
}
