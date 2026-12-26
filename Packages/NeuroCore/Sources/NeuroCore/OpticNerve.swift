import Foundation

// MARK: - Optic nerve sheath and screening for high ICP

/// Optic nerve sheath diameter (ONSD), and its combination with nICP and pulsatility.
/// Both are indirect signs: they raise or lower the suspicion of high ICP and guide the next step (CT, invasive monitoring).
extension TCCD {
    /// Above this value the sheath is enlarged (B-ICONIC, statement 28).
    public static let sheathCutoff = 6.0
    /// Published cut-offs start from about 5 mm: between 5 and 6 mm the result is neither positive nor negative.
    public static let sheathGrey = 5.0
    /// Increase from the first measurement that counts as abnormal (B-ICONIC, statement 32).
    public static let sheathRise = 0.5
    /// Limits for typing errors, not clinical.
    static let sheathPlausible = 2.0...10.0

    public enum SheathFinding: Int, Sendable, Comparable {
        case normal, borderline, widened, enlarged
        public static func < (a: SheathFinding, b: SheathFinding) -> Bool { a.rawValue < b.rawValue }
        public var isAbnormal: Bool { self >= .widened }
        public var title: String {
            switch self {
            case .normal: return tr("Not enlarged")
            case .borderline: return tr("Borderline")
            case .widened: return tr("Wider than at the first measurement")
            case .enlarged: return tr("Enlarged")
            }
        }
    }
    public static func sheath(_ mm: Double, baseline: Double? = nil) -> SheathFinding? {
        guard sheathPlausible.contains(mm) else { return nil }
        if mm > sheathCutoff { return .enlarged }
        // The small margin absorbs binary rounding (5.6 − 5.1 is just under 0.5).
        if let baseline, mm - baseline >= sheathRise - 1e-6 { return .widened }
        return mm < sheathGrey ? .normal : .borderline
    }

    /// The three bedside signs combined at the end of the optic nerve page.
    public enum ICPSign: String, CaseIterable, Sendable, Identifiable {
        case sheath, nicp, pulsatility
        public var id: String { rawValue }
        public var title: String {
            switch self {
            case .sheath: return tr("Optic nerve")
            case .nicp: return tr("nICP")
            case .pulsatility: return tr("Pulsatility")
            }
        }
    }
    public enum SignState: Int, Sendable, Comparable {
        case negative, borderline, abnormal
        public static func < (a: SignState, b: SignState) -> Bool { a.rawValue < b.rawValue }
    }

    public enum ICPScreen: Sendable {
        case incomplete, unlikely, uncertain, suspected
        public var title: String {
            switch self {
            case .incomplete: return tr("Measure at least two signs")
            case .unlikely: return tr("High ICP unlikely")
            case .uncertain: return tr("Uncertain: high ICP not excluded")
            case .suspected: return tr("High ICP suspected")
            }
        }
        public var nextStep: String {
            switch self {
            case .incomplete: return tr("One sign alone is not enough, in either direction.")
            case .unlikely: return tr("Repeat every 2–4 h if GCS is below 9, every 4–6 h if it is 9–12. If the examination worsens, do a CT anyway.")
            case .uncertain: return tr("Add another sign or repeat soon. CT if doubt remains or the examination worsens.")
            case .suspected: return tr("Urgent CT if there is no recent one, and consider invasive ICP monitoring.")
            }
        }
    }

    public static let opticNerveGuide = HelpGuide(
        howToElicit: [
            tr("Patient supine, eyes closed, gaze straight ahead. Plenty of gel, no pressure on the eye: rest the hand on the forehead or cheek."),
            tr("Linear probe across the closed upper eyelid. Tilt it until the nerve leaves the globe in the centre of the screen, sharp along its whole length."),
            tr("Start from the retina and go 3 mm deeper along the nerve."),
            tr("There, measure at 90° to the nerve: bright band and nerve together, between the inner edges of the two dark lines (dura). Leave the dark lines out."),
            tr("Record each eye separately. Repeat the measurement, always with the same technique and position.")
        ],
        whatCounts: [
            tr("Above 6 mm in either eye: enlarged, high ICP possible."),
            tr("5–6 mm: borderline. Published cut-offs range from 4.8 to 6 mm."),
            tr("Below 5 mm: high ICP less likely."),
            tr("An increase of 0.5 mm or more from the first measurement is abnormal even below 6 mm.")
        ],
        pitfalls: [
            tr("Do not use it with a skull-base fracture or an eye injury. Never press on an injured globe."),
            tr("Including the dark lines gives a larger value (median 6.7 instead of 5.2 mm in one study): do not mix the two methods."),
            tr("Between the inner edges, 5.3 mm was the best cut-off for ICP of 20 mmHg or more in 100 ICU patients, but with sensitivity 60% and specificity 68%: the sheath alone does not decide."),
            tr("After subarachnoid haemorrhage the sheath can stay enlarged after ICP has fallen."),
            tr("Shadows from the lens or the retina and the central retinal artery can look like the edge of the sheath: change the angle slightly, and check with a brief colour Doppler."),
            tr("At 5.9 mm sensitivity and specificity are about 83%: about one patient in six is misclassified."),
            tr("The overall result needs two abnormal signs among optic nerve, nICP and pulsatility. nICP and pulsatility come from the same Doppler trace, so the optic nerve adds more information. B-ICONIC also uses pupillometry (NPi below 3) and was written for head injury."),
            tr("Adult values only. In children the upper limit is about 4.5 mm, 4.0 mm under one year.")
        ],
        referenceIDs: ["robba2025", "hirzallah2024", "robba2018", "robba2026", "melo2025", "aspide2020", "pansell2023", "sonic2025"])

    // MARK: Machine settings

    public struct Setting: Identifiable, Sendable {
        public enum Kind: String, Sendable { case probe, depth, scale, filter, gate, angle, velocity, gain, measure, colour }
        public let kind: Kind
        public let title: String
        public let value: String
        public var id: String { kind.rawValue }
    }
    public struct Setup: Sendable {
        public let settings: [Setting]
        /// Output power. Always visible, highlighted when the beam crosses the eye.
        public let power: String
        public let crossesEye: Bool
    }

    private static let eyePower = tr("Reduce the power: MI 0.23 or less, TI 1 or less. Keep the scan short.")

    public static func setup(_ window: Window) -> Setup {
        func s(_ k: Setting.Kind, _ t: String, _ v: String) -> Setting { Setting(kind: k, title: t, value: v) }
        let depth: String, velocity: String
        switch window {
        case .temporal: depth = tr("14–16 cm, then reduce"); velocity = tr("MCA, ACA < 80 · PCA < 60 cm/s")
        case .orbital: depth = tr("7–8 cm"); velocity = tr("Siphon < 70 · OA < 27 cm/s")
        case .suboccipital: depth = tr("10–12 cm"); velocity = tr("BA < 60 · V4 < 50 cm/s")
        case .submandibular: depth = tr("7–8 cm"); velocity = tr("For the Lindegaard ratio only")
        }
        return Setup(settings: [
            s(.probe, tr("Probe"), tr("Sector, 2–3 MHz")),
            s(.depth, tr("Image depth"), depth),
            s(.scale, tr("Colour scale"), tr("±30 cm/s, up to 60 if colours mix")),
            s(.gate, tr("Doppler gate"), tr("5–10 mm")),
            s(.filter, tr("Wall filter"), tr("Low, about 100 Hz")),
            s(.angle, tr("Angle correction"), tr("Off")),
            s(.velocity, tr("Normal mean velocity"), velocity)
        ], power: window == .orbital ? eyePower : tr("Power: the lowest that shows the arteries well."), crossesEye: window == .orbital)
    }

    public static let opticNerveSetup = Setup(settings: [
        Setting(kind: .probe, title: tr("Probe"), value: tr("Linear, 7.5 MHz or more")),
        Setting(kind: .depth, title: tr("Image depth"), value: tr("3–4 cm")),
        Setting(kind: .gain, title: tr("Gain"), value: tr("Low, black vitreous")),
        Setting(kind: .colour, title: tr("Colour Doppler"), value: tr("Off, brief check only")),
        Setting(kind: .measure, title: tr("Measure at"), value: tr("3 mm behind the retina"))
    ], power: eyePower, crossesEye: true)
}

extension TCCDPayload {
    public func sheathValue(_ side: TCCD.Side) -> Double? { side == .right ? sheathRight : sheathLeft }
    public func sheathBaseline(_ side: TCCD.Side) -> Double? { side == .right ? sheathBaselineRight : sheathBaselineLeft }
    public func sheath(_ side: TCCD.Side) -> TCCD.SheathFinding? {
        sheathValue(side).flatMap { TCCD.sheath($0, baseline: sheathBaseline(side)) }
    }
    /// The worse eye counts.
    public var worstSheath: TCCD.SheathFinding? { TCCD.Side.allCases.compactMap { sheath($0) }.max() }

    /// nil = not measured or not usable.
    public func state(_ sign: TCCD.ICPSign) -> TCCD.SignState? {
        switch sign {
        case .sheath:
            guard sheathNotUsable != true, let w = worstSheath else { return nil }
            return w.isAbnormal ? .abnormal : w == .borderline ? .borderline : .negative
        case .nicp:
            guard let p = worstPressure else { return nil }
            switch p.suspicion {
            case .unlikely: return .negative
            case .borderline: return .borderline
            case .suspected: return .abnormal
            }
        case .pulsatility:
            return TCCD.Side.allCases.compactMap { side -> TCCD.SignState? in
                let m = self[.init(.mca, side)]
                guard !m.isInconsistent, !m.isImplausible, let pi = m.pulsatilityIndex, let edv = m.edv else { return nil }
                switch TCCD.piFinding(pi, edv: edv) {
                case .low, .normal: return .negative       // low resistance is not a sign of high ICP
                case .raised: return .borderline
                case .lowFlow: return .abnormal
                }
            }.max()
        }
    }

    /// Two abnormal signs raise the suspicion (B-ICONIC, statements 4 and 22); two or more signs, all negative, lower it.
    /// A significant midline shift is never compatible with "unlikely".
    public var icpScreen: TCCD.ICPScreen {
        let states = TCCD.ICPSign.allCases.compactMap { state($0) }
        if states.filter({ $0 == .abnormal }).count >= 2 { return .suspected }
        if (midlineShift ?? 0) >= TCCD.significantShift || states.contains(where: { $0 != .negative }) { return .uncertain }
        return states.count >= 2 ? .unlikely : .incomplete
    }
}
