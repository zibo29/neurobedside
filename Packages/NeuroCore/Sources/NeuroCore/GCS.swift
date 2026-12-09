import Foundation

/// Glasgow Coma Scale, following the 2014 "structured approach" (Teasdale 2014; glasgowcomascale.org):
/// stimuli are "sound" and "pressure", and any component that cannot be assessed is recorded as NT
/// (not testable) instead of being forced to 1. A total is only reported when all three are testable.
public enum GCS {
    public static let eye = OrdinalItem(
        id: "gcs.eye",
        title: "Eye opening (E)",
        options: [
            ScoreOption(score: 4, label: "Spontaneous", detail: "Eyes open before any stimulus."),
            ScoreOption(score: 3, label: "To sound", detail: "Opens after spoken or shouted request."),
            ScoreOption(score: 2, label: "To pressure", detail: "Opens after fingertip pressure."),
            ScoreOption(score: 1, label: "None", detail: "No eye opening at any time, no interfering factor."),
            ScoreOption(score: nil, label: "NT", detail: "Not testable: eyes closed by a local factor (e.g. swelling).")
        ],
        guide: HelpGuide(
            howToElicit: [
                "Check for factors that interfere with communication or response (sedation, eye swelling, deafness, language).",
                "Observe first: are the eyes open before you do anything? → 4.",
                "Speak normally, then loudly, at the bedside (e.g. call the name). → 3 if eyes open.",
                "Apply fingertip pressure (nail-bed of a finger, ~10 s, increasing). → 2 if eyes open."
            ],
            whatCounts: [
                "Score the best response.",
                "Eye opening to sound: any eye opening after the verbal stimulus, not just a flicker."
            ],
            pitfalls: [
                "Bilateral periorbital swelling → NT, not 1.",
                "Do not use supraorbital or trapezius pressure for eye opening: it causes grimacing and closure."
            ],
            referenceIDs: ["teasdale2014", "gcsOrg", "teasdale1974"]))

    public static let verbal = OrdinalItem(
        id: "gcs.verbal",
        title: "Verbal response (V)",
        options: [
            ScoreOption(score: 5, label: "Oriented", detail: "Correctly gives name, place and month."),
            ScoreOption(score: 4, label: "Confused", detail: "Not oriented but communicates coherently."),
            ScoreOption(score: 3, label: "Words", detail: "Intelligible single words."),
            ScoreOption(score: 2, label: "Sounds", detail: "Only moans or groans."),
            ScoreOption(score: 1, label: "None", detail: "No audible response, no interfering factor."),
            ScoreOption(score: nil, label: "NT", detail: "Not testable: intubated / tracheostomy (record as 'VT' / NT).")
        ],
        guide: HelpGuide(
            howToElicit: [
                "Ask: 'What is your name?', 'Where are you?', 'What month is it?'",
                "If no answer, use pressure stimuli and listen for words or sounds."
            ],
            whatCounts: [
                "Oriented = all three correct.",
                "Confused = sentences/phrases, but disoriented.",
                "Words = recognisable words, not in conversation."
            ],
            pitfalls: [
                "Endotracheal tube or tracheostomy: NT. Never score 1 because of the tube.",
                "Aphasia: document it, the verbal score underestimates consciousness."
            ],
            referenceIDs: ["teasdale2014", "gcsOrg"]))

    public static let motor = OrdinalItem(
        id: "gcs.motor",
        title: "Motor response (M)",
        options: [
            ScoreOption(score: 6, label: "Obeys commands", detail: "Follows a 2-part request (e.g. squeeze AND release)."),
            ScoreOption(score: 5, label: "Localising", detail: "Brings hand above clavicle to a stimulus on head/neck."),
            ScoreOption(score: 4, label: "Normal flexion", detail: "Rapid bending at elbow, features predominantly normal."),
            ScoreOption(score: 3, label: "Abnormal flexion", detail: "Slow, stereotyped flexion, features clearly atypical."),
            ScoreOption(score: 2, label: "Extension", detail: "Extension at the elbow."),
            ScoreOption(score: 1, label: "None", detail: "No movement in arms/legs, no interfering factor."),
            ScoreOption(score: nil, label: "NT", detail: "Not testable: paralysed (e.g. neuromuscular blockade) or other limiting factor.")
        ],
        guide: HelpGuide(
            howToElicit: [
                "Ask to squeeze and then RELEASE your fingers, or to show two fingers. Avoid grasp-reflex confounding.",
                "If no command following: apply trapezius pinch or supraorbital notch pressure (central stimulus).",
                "Watch the arm that gives the best response."
            ],
            whatCounts: [
                "Best response of the best arm.",
                "Localising: hand crosses midline / rises above the clavicle towards the stimulus."
            ],
            pitfalls: [
                "Grasp alone is not obeying: ask to release.",
                "Neuromuscular blockade or high cord injury → NT."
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
            case .bothReact: return "Both pupils react to light"
            case .oneUnreactive: return "One pupil unreactive"
            case .bothUnreactive: return "Both pupils unreactive"
            }
        }
    }

    /// GCS-P = GCS total − pupil reactivity score (range 1–15). Brennan 2018.
    public static func gcsP(total: Int?, pupils: PupilReactivity?) -> Int? {
        guard let t = total, let p = pupils else { return nil }
        return t - p.rawValue
    }
}
