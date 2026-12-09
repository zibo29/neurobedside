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
                "Grade the best response after at least three trials.",
                "If the eyelids are closed, open them and examine tracking of a finger or object. With eyelid oedema or facial trauma, opening one eyelid is enough.",
                "If horizontal tracking is absent, test vertical tracking; alternatively ask for two blinks on command (recognises locked-in syndrome).",
                "If eyes closed: call loudly (E2); if no opening, apply a painful stimulus (E1)."
            ],
            whatCounts: ["E4 = at least three voluntary excursions (tracking) or blinking to command.", "E3 = eyes open but no voluntary tracking."],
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
                "Grade the best response of the arms.",
                "Ask for thumbs-up, a fist, then a 'V' (peace) sign, with either hand.",
                "If no response, apply a painful stimulus by compressing the temporomandibular joint or the supraorbital nerve."
            ],
            whatCounts: [
                "M4: at least one of the three hand positions, either hand.",
                "M3 (localising): the patient touches the examiner's hand after the painful stimulus.",
                "M2: any flexion movement of the upper limbs (withdrawal and decorticate flexion are combined)."
            ],
            pitfalls: ["Myoclonus status epilepticus (persistent, multisegmental, arrhythmic jerks) scores 0."],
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
                "Corneal reflex in both eyes, preferably with 2–3 drops of sterile saline from 4–6 inches (10–15 cm) to limit corneal trauma; sterile cotton swabs can also be used.",
                "Test the cough reflex (tracheal suctioning) only when both pupil and corneal reflexes are absent."
            ],
            whatCounts: ["Grade the best possible response according to the definitions."],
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
                "Intubated: look at the pressure waveform / ventilator monitor for patient-triggered breaths above the set rate.",
                "Do not change ventilator settings while grading; grade preferably with PaCO2 within normal limits."
            ],
            whatCounts: ["R1: patient triggers breaths above the ventilator rate.", "R0: breathes at ventilator rate or apnoea – an apnoea test may be needed to confirm."],
            pitfalls: ["Pressure-support or high sedation change the respiratory pattern: document ventilator mode."],
            referenceIDs: ["wijdicks2005"]))

    public static let items = [eye, motor, brainstem, respiration]

    public static func total(e: Int?, m: Int?, b: Int?, r: Int?) -> Int? {
        guard let e, let m, let b, let r else { return nil }
        return e + m + b + r
    }
}
