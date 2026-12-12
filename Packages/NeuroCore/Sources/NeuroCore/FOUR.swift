import Foundation

/// FOUR score (Full Outline of UnResponsiveness), Wijdicks et al., Ann Neurol 2005.
/// Four components, each 0–4, total 0–16. Usable in intubated patients (no verbal component).
public enum FOUR {
    public static let eye = OrdinalItem(
        id: "four.eye",
        title: tr("Eye response (E)"),
        options: [
            ScoreOption(score: 4, label: tr("Tracking / blinking to command"), detail: tr("Eyelids open or opened; tracks or blinks to command.")),
            ScoreOption(score: 3, label: tr("Open, not tracking"), detail: tr("Eyelids open but not tracking.")),
            ScoreOption(score: 2, label: tr("Open to loud voice"), detail: tr("Eyelids closed but open to loud voice.")),
            ScoreOption(score: 1, label: tr("Open to pain"), detail: tr("Eyelids closed but open to pain.")),
            ScoreOption(score: 0, label: tr("Closed with pain"), detail: tr("Eyelids remain closed with pain."))
        ],
        guide: HelpGuide(
            howToElicit: [
                tr("Grade the best response after at least three trials."),
                tr("If the eyelids are closed, open them and examine tracking of a finger or object. With eyelid oedema or facial trauma, opening one eyelid is enough."),
                tr("If horizontal tracking is absent, test vertical tracking; alternatively ask for two blinks on command (recognises locked-in syndrome)."),
                tr("If eyes closed: call loudly (E2); if no opening, apply a painful stimulus (E1).")
            ],
            whatCounts: [tr("E4 = at least three voluntary excursions (tracking) or blinking to command."), tr("E3 = eyes open but no voluntary tracking.")],
            pitfalls: [
                tr("Always test vertical eye movement and blinking to command: a locked-in patient can score E4 while all other motor output is absent.")
            ],
            referenceIDs: ["wijdicks2005"]))

    public static let motor = OrdinalItem(
        id: "four.motor",
        title: tr("Motor response (M)"),
        options: [
            ScoreOption(score: 4, label: tr("Thumbs-up, fist or peace sign"), detail: tr("Performs hand position to command.")),
            ScoreOption(score: 3, label: tr("Localising to pain"), detail: tr("Localises to painful stimulus.")),
            ScoreOption(score: 2, label: tr("Flexion to pain"), detail: tr("Flexion response to pain.")),
            ScoreOption(score: 1, label: tr("Extension to pain"), detail: tr("Extension posturing to pain.")),
            ScoreOption(score: 0, label: tr("None / myoclonus status"), detail: tr("No response to pain or generalised myoclonus status."))
        ],
        guide: HelpGuide(
            howToElicit: [
                tr("Grade the best response of the arms."),
                tr("Ask for thumbs-up, a fist, then a 'V' (peace) sign, with either hand."),
                tr("If no response, apply a painful stimulus by compressing the temporomandibular joint or the supraorbital nerve.")
            ],
            whatCounts: [
                tr("M4: at least one of the three hand positions, either hand."),
                tr("M3 (localising): the patient touches the examiner's hand after the painful stimulus."),
                tr("M2: any flexion movement of the upper limbs (withdrawal and decorticate flexion are combined).")
            ],
            pitfalls: [tr("Myoclonus status epilepticus (persistent, multisegmental, arrhythmic jerks) scores 0.")],
            referenceIDs: ["wijdicks2005"]))

    public static let brainstem = OrdinalItem(
        id: "four.brainstem",
        title: tr("Brainstem reflexes (B)"),
        options: [
            ScoreOption(score: 4, label: tr("Pupil and corneal reflexes present"), detail: ""),
            ScoreOption(score: 3, label: tr("One pupil wide and fixed"), detail: ""),
            ScoreOption(score: 2, label: tr("Pupil OR corneal reflexes absent"), detail: ""),
            ScoreOption(score: 1, label: tr("Pupil AND corneal reflexes absent"), detail: ""),
            ScoreOption(score: 0, label: tr("Pupil, corneal and cough reflexes absent"), detail: "")
        ],
        guide: HelpGuide(
            materials: [tr("Pen light"), tr("Sterile saline drops or cotton tip for corneal reflex")],
            howToElicit: [
                tr("Pupillary light reflex in both eyes."),
                trf("Corneal reflex in both eyes, preferably with 2–3 drops of sterile saline from %@ to limit corneal trauma; sterile cotton swabs can also be used.", Units.nearDistance()),
                tr("Test the cough reflex (tracheal suctioning) only when both pupil and corneal reflexes are absent.")
            ],
            whatCounts: [tr("Grade the best possible response according to the definitions.")],
            pitfalls: [tr("Prior eye surgery, mydriatics, high-dose opioids or paralysis confound pupils.")],
            referenceIDs: ["wijdicks2005"]))

    public static let respiration = OrdinalItem(
        id: "four.respiration",
        title: tr("Respiration (R)"),
        options: [
            ScoreOption(score: 4, label: tr("Not intubated, regular breathing"), detail: ""),
            ScoreOption(score: 3, label: tr("Not intubated, Cheyne-Stokes"), detail: ""),
            ScoreOption(score: 2, label: tr("Not intubated, irregular breathing"), detail: ""),
            ScoreOption(score: 1, label: tr("Breathes above ventilator rate"), detail: tr("Triggers the ventilator.")),
            ScoreOption(score: 0, label: tr("Breathes at ventilator rate or apnoea"), detail: "")
        ],
        guide: HelpGuide(
            howToElicit: [
                tr("Non-intubated: observe the breathing pattern for about a minute."),
                tr("Intubated: look at the pressure waveform / ventilator monitor for patient-triggered breaths above the set rate."),
                tr("Do not change ventilator settings while grading; grade preferably with PaCO2 within normal limits.")
            ],
            whatCounts: [tr("R1: patient triggers breaths above the ventilator rate."), tr("R0: breathes at ventilator rate or apnoea – an apnoea test may be needed to confirm.")],
            pitfalls: [tr("Pressure-support or high sedation change the respiratory pattern: document ventilator mode.")],
            referenceIDs: ["wijdicks2005"]))

    public static let items = [eye, motor, brainstem, respiration]

    public static func total(e: Int?, m: Int?, b: Int?, r: Int?) -> Int? {
        guard let e, let m, let b, let r else { return nil }
        return e + m + b + r
    }
}
