import Foundation

/// Glasgow Coma Scale, following the 2014 "structured approach" (Teasdale 2014; glasgowcomascale.org):
/// stimuli are "sound" and "pressure", and any component that cannot be assessed is recorded as NT
/// (not testable) instead of being forced to 1. A total is only reported when all three are testable.
public enum GCS {
    public static let eye = OrdinalItem(
        id: "gcs.eye",
        title: tr("Eye opening (E)"),
        options: [
            ScoreOption(score: 4, label: tr("Spontaneous"), detail: tr("Eyes open before any stimulus.")),
            ScoreOption(score: 3, label: tr("To sound"), detail: tr("Opens after spoken or shouted request.")),
            ScoreOption(score: 2, label: tr("To pressure"), detail: tr("Opens after fingertip pressure.")),
            ScoreOption(score: 1, label: tr("None"), detail: tr("No eye opening at any time, no interfering factor.")),
            ScoreOption(score: nil, label: "NT", detail: tr("Not testable: eyes closed by a local factor (e.g. swelling)."))
        ],
        guide: HelpGuide(
            howToElicit: [
                tr("Check for factors that interfere with communication or response (sedation, eye swelling, deafness, language)."),
                tr("Observe first: are the eyes open before you do anything? → 4."),
                tr("Speak normally, then loudly, at the bedside (e.g. call the name). → 3 if eyes open."),
                tr("Apply fingertip pressure (nail-bed of a finger, ~10 s, increasing). → 2 if eyes open.")
            ],
            whatCounts: [
                tr("Score the best response."),
                tr("Eye opening to sound: any eye opening after the verbal stimulus, not just a flicker.")
            ],
            pitfalls: [
                tr("Bilateral periorbital swelling → NT, not 1."),
                tr("Do not use supraorbital or trapezius pressure for eye opening: it causes grimacing and closure.")
            ],
            referenceIDs: ["teasdale2014", "gcsOrg", "teasdale1974"]))

    public static let verbal = OrdinalItem(
        id: "gcs.verbal",
        title: tr("Verbal response (V)"),
        options: [
            ScoreOption(score: 5, label: tr("Oriented"), detail: tr("Correctly gives name, place and month.")),
            ScoreOption(score: 4, label: tr("Confused"), detail: tr("Not oriented but communicates coherently.")),
            ScoreOption(score: 3, label: tr("Words"), detail: tr("Intelligible single words.")),
            ScoreOption(score: 2, label: tr("Sounds"), detail: tr("Only moans or groans.")),
            ScoreOption(score: 1, label: tr("None"), detail: tr("No audible response, no interfering factor.")),
            ScoreOption(score: nil, label: "NT", detail: tr("Not testable: intubated / tracheostomy (record as 'VT' / NT)."))
        ],
        guide: HelpGuide(
            howToElicit: [
                tr("Ask: 'What is your name?', 'Where are you?', 'What month is it?'"),
                tr("If no answer, use pressure stimuli and listen for words or sounds.")
            ],
            whatCounts: [
                tr("Oriented = all three correct."),
                tr("Confused = sentences/phrases, but disoriented."),
                tr("Words = recognisable words, not in conversation.")
            ],
            pitfalls: [
                tr("Endotracheal tube or tracheostomy: NT. Never score 1 because of the tube."),
                tr("Aphasia: document it, the verbal score underestimates consciousness.")
            ],
            referenceIDs: ["teasdale2014", "gcsOrg"]))

    public static let motor = OrdinalItem(
        id: "gcs.motor",
        title: tr("Motor response (M)"),
        options: [
            ScoreOption(score: 6, label: tr("Obeys commands"), detail: tr("Follows a 2-part request (e.g. squeeze AND release).")),
            ScoreOption(score: 5, label: tr("Localising"), detail: tr("Brings hand above clavicle to a stimulus on head/neck.")),
            ScoreOption(score: 4, label: tr("Normal flexion"), detail: tr("Rapid bending at elbow, features predominantly normal.")),
            ScoreOption(score: 3, label: tr("Abnormal flexion"), detail: tr("Slow, stereotyped flexion, features clearly atypical.")),
            ScoreOption(score: 2, label: tr("Extension"), detail: tr("Extension at the elbow.")),
            ScoreOption(score: 1, label: tr("None"), detail: tr("No movement in arms/legs, no interfering factor.")),
            ScoreOption(score: nil, label: "NT", detail: tr("Not testable: paralysed (e.g. neuromuscular blockade) or other limiting factor."))
        ],
        guide: HelpGuide(
            howToElicit: [
                tr("Ask to squeeze and then RELEASE your fingers, or to show two fingers. Avoid grasp-reflex confounding."),
                tr("If no command following: apply trapezius pinch or supraorbital notch pressure (central stimulus)."),
                tr("Watch the arm that gives the best response.")
            ],
            whatCounts: [
                tr("Best response of the best arm."),
                tr("Localising: hand crosses midline / rises above the clavicle towards the stimulus.")
            ],
            pitfalls: [
                tr("Grasp alone is not obeying: ask to release."),
                tr("Neuromuscular blockade or high cord injury → NT.")
            ],
            referenceIDs: ["teasdale2014", "gcsOrg"]))

    public static let items = [eye, verbal, motor]

    /// GCS total, or nil if any component is NT (structured approach: report components instead).
    public static func total(eye: Int?, verbal: Int?, motor: Int?) -> Int? {
        guard let e = eye, let v = verbal, let m = motor else { return nil }
        return e + v + m
    }

    /// Component notation, e.g. "E3 VT M5".
    public static func notation(eye: Int?, verbal: Int?, motor: Int?) -> String {
        func c(_ prefix: String, _ v: Int?) -> String { v.map { "\(prefix)\($0)" } ?? "\(prefix)NT" }
        return [c("E", eye), c("V", verbal), c("M", motor)].joined(separator: " ")
    }

    /// Pupil reactivity score for GCS-P (Brennan 2018): 0 = both react, 1 = one unreactive, 2 = both unreactive.
    public enum PupilReactivity: Int, CaseIterable, Codable, Sendable {
        case bothReact = 0, oneUnreactive = 1, bothUnreactive = 2
        public var label: String {
            switch self {
            case .bothReact: return tr("Both pupils react to light")
            case .oneUnreactive: return tr("One pupil unreactive")
            case .bothUnreactive: return tr("Both pupils unreactive")
            }
        }
    }

    /// GCS-P = GCS total − pupil reactivity score (range 1–15). Brennan 2018.
    public static func gcsP(total: Int?, pupils: PupilReactivity?) -> Int? {
        guard let t = total, let p = pupils else { return nil }
        return t - p.rawValue
    }
}
