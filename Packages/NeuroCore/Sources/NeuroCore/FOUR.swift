import Foundation

/// FOUR score (Full Outline of UnResponsiveness), Wijdicks et al., Ann Neurol 2005.
/// Four components, each 0–4, total 0–16. Usable in intubated patients (no verbal component).
public enum FOUR {
    public static let eye = OrdinalItem(
        id: "four.eye",
        title: "Eye response (E)",
        options: [
            ScoreOption(score: 4, label: "Tracking / blinking to command", detail: "Eyelids open or opened; tracks or blinks to command."),
            ScoreOption(score: 3, label: "Open, not tracking", detail: "Eyelids open but not tracking."),
            ScoreOption(score: 2, label: "Open to loud voice", detail: "Eyelids closed but open to loud voice."),
            ScoreOption(score: 1, label: "Open to pain", detail: "Eyelids closed but open to pain."),
            ScoreOption(score: 0, label: "Closed with pain", detail: "Eyelids remain closed with pain.")
        ],
        guide: HelpGuide(
            howToElicit: [
                "If eyes are closed, open them (or call loudly) and ask the patient to track your finger horizontally and vertically.",
                "If no tracking, ask to blink twice (screens for locked-in syndrome: vertical eye movements / blinking may be the only output).",
                "If eyes closed, call loudly; then apply a painful stimulus."
            ],
            whatCounts: ["E4 needs at least 3 consistent tracking movements or blinking to command."],
            pitfalls: [
                "Always test vertical eye movement and blinking to command: a locked-in patient can score E4 while all other motor output is absent."
            ],
            referenceIDs: ["wijdicks2005"]))

    public static let motor = OrdinalItem(
        id: "four.motor",
        title: "Motor response (M)",
        options: [
            ScoreOption(score: 4, label: "Thumbs-up, fist or peace sign", detail: "Performs hand position to command."),
            ScoreOption(score: 3, label: "Localising to pain", detail: "Localises to painful stimulus."),
            ScoreOption(score: 2, label: "Flexion to pain", detail: "Flexion response to pain."),
            ScoreOption(score: 1, label: "Extension to pain", detail: "Extension posturing to pain."),
            ScoreOption(score: 0, label: "None / myoclonus status", detail: "No response to pain or generalised myoclonus status.")
        ],
        guide: HelpGuide(
            howToElicit: [
                "Ask for thumbs-up, a fist, then a 'V' (peace) sign, with either hand.",
                "If no response, apply pressure to the temporomandibular joint or supraorbital nerve; then nail-bed pressure in all limbs."
            ],
            whatCounts: ["M4 needs at least one of the three hand positions to command."],
            pitfalls: ["Generalised myoclonus status epilepticus scores 0."],
            referenceIDs: ["wijdicks2005"]))

    public static let brainstem = OrdinalItem(
        id: "four.brainstem",
        title: "Brainstem reflexes (B)",
        options: [
            ScoreOption(score: 4, label: "Pupil and corneal reflexes present", detail: ""),
            ScoreOption(score: 3, label: "One pupil wide and fixed", detail: ""),
            ScoreOption(score: 2, label: "Pupil OR corneal reflexes absent", detail: ""),
            ScoreOption(score: 1, label: "Pupil AND corneal reflexes absent", detail: ""),
            ScoreOption(score: 0, label: "Pupil, corneal and cough reflexes absent", detail: "")
        ],
        guide: HelpGuide(
            materials: ["Pen light", "Sterile saline drops or cotton tip for corneal reflex"],
            howToElicit: [
                "Pupillary light reflex in both eyes.",
                "Corneal reflex in both eyes (saline drops from 4–6 inches can be used to reduce corneal trauma).",
                "Cough reflex with tracheal suctioning only when B would otherwise be 0–1."
            ],
            whatCounts: ["Score the worst finding as per the definitions."],
            pitfalls: ["Prior eye surgery, mydriatics, high-dose opioids or paralysis confound pupils."],
            referenceIDs: ["wijdicks2005"]))

    public static let respiration = OrdinalItem(
        id: "four.respiration",
        title: "Respiration (R)",
        options: [
            ScoreOption(score: 4, label: "Not intubated, regular breathing", detail: ""),
            ScoreOption(score: 3, label: "Not intubated, Cheyne-Stokes", detail: ""),
            ScoreOption(score: 2, label: "Not intubated, irregular breathing", detail: ""),
            ScoreOption(score: 1, label: "Breathes above ventilator rate", detail: "Triggers the ventilator."),
            ScoreOption(score: 0, label: "Breathes at ventilator rate or apnoea", detail: "")
        ],
        guide: HelpGuide(
            howToElicit: [
                "Non-intubated: observe the breathing pattern for about a minute.",
                "Intubated: look at the ventilator for patient-triggered breaths above the set rate."
            ],
            whatCounts: ["R1: spontaneous triggering above the set rate."],
            pitfalls: ["Pressure-support or high sedation change the respiratory pattern: document ventilator mode."],
            referenceIDs: ["wijdicks2005"]))

    public static let items = [eye, motor, brainstem, respiration]

    public static func total(e: Int?, m: Int?, b: Int?, r: Int?) -> Int? {
        guard let e, let m, let b, let r else { return nil }
        return e + m + b + r
    }
}
