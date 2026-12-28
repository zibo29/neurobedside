import Foundation

// MARK: - High ICP: bedside signs together

/// Optic nerve sheath, nICP, pulsatility and pupils are indirect signs: together they raise or lower the suspicion
/// of high ICP and guide the next step (CT, invasive monitoring). Sources and choices: docs/CLINICAL_LOGIC.md.
extension TCCD {
    public enum ICPSign: String, CaseIterable, Sendable, Identifiable {
        case sheath, nicp, pulsatility, pupils
        public var id: String { rawValue }
        public var title: String {
            switch self {
            case .sheath: return tr("Optic nerve")
            case .nicp: return tr("nICP")
            case .pulsatility: return tr("Pulsatility")
            case .pupils: return "NPi"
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

    // MARK: Pupils

    /// Neurological Pupil index: abnormal below 3, normal from 4 (B-ICONIC, statement 27).
    public static let lowNPi = 3.0
    public static let normalNPi = 4.0
    /// Fall from the first measurement that counts as abnormal (B-ICONIC, statement 31).
    public static let npiFall = 1.0
    static let npiScale = 0.0...5.0

    public enum NPiFinding: Int, Sendable, Comparable {
        case normal, borderline, fallen, low, absent
        public static func < (a: NPiFinding, b: NPiFinding) -> Bool { a.rawValue < b.rawValue }
        public var state: SignState {
            switch self {
            case .normal: return .negative
            case .borderline: return .borderline
            case .fallen, .low, .absent: return .abnormal
            }
        }
        public var title: String {
            switch self {
            case .normal: return tr("Normal reactivity")
            case .borderline: return tr("Borderline")
            case .fallen: return tr("Lower than at the first measurement")
            case .low: return tr("Reduced reactivity")
            case .absent: return tr("Pupil fixed to light")
            }
        }
        public var advice: String {
            switch self {
            case .normal: return tr("On its own it does not exclude high ICP.")
            case .borderline: return tr("Repeat it and follow the trend.")
            case .fallen, .low: return tr("Repeat the measurement straight away. CT if it stays abnormal, falls further or concerns one eye only.")
            case .absent: return tr("Repeat the measurement straight away. If confirmed and new: urgent CT.")
            }
        }
    }
    public static func npi(_ value: Double, baseline: Double? = nil) -> NPiFinding? {
        guard npiScale.contains(value) else { return nil }
        if value == 0 { return .absent }
        if value < lowNPi { return .low }
        // The small margin absorbs binary rounding (4.7 − 3.7 is just under 1).
        if let baseline, baseline - value >= npiFall - 1e-6 { return .fallen }
        return value < normalNPi ? .borderline : .normal
    }

    public static let highICPGuide = HelpGuide(
        howToElicit: [
            tr("Optic nerve, nICP and pulsatility come from the previous pages. Tap a sign to measure it."),
            tr("NPi: pupillometer on each eye, lids well open, device centred. Repeat every abnormal value."),
            tr("Use at least two signs, better if of different kinds: nICP and pulsatility come from the same Doppler trace.")
        ],
        whatCounts: [
            tr("Two abnormal signs: high ICP suspected."),
            tr("At least two signs, all normal: high ICP unlikely."),
            tr("One abnormal or borderline sign, or a midline shift of 5 mm or more: uncertain."),
            tr("NPi: below 3 abnormal, 3–3.9 borderline, 4 or more normal. 0 means that the pupil does not react to light."),
            tr("A fall in NPi of 1 or more from the first measurement is abnormal even above 3.")
        ],
        pitfalls: [
            tr("NPi does not measure ICP. In 318 patients of the ORANGE study the two were not associated; in another 65 patients a high NPi made high ICP unlikely (negative predictive value 97%). Read it only together with another sign."),
            tr("NPi can be low with normal ICP: eye or optic nerve injury, eye surgery, eye drops, posterior fossa lesions."),
            tr("The rule of two signs comes from B-ICONIC, a consensus for head injury when invasive monitoring is not available."),
            tr("These signs do not replace invasive monitoring when it is indicated.")
        ],
        referenceIDs: ["robba2025", "petrosino2025", "citerio2026", "pansell2022", "robba2026"])
}

extension TCCDPayload {
    public func npiValue(_ side: TCCD.Side) -> Double? { side == .right ? npiRight : npiLeft }
    public func npiBaseline(_ side: TCCD.Side) -> Double? { side == .right ? npiBaselineRight : npiBaselineLeft }
    public func npi(_ side: TCCD.Side) -> TCCD.NPiFinding? {
        npiValue(side).flatMap { TCCD.npi($0, baseline: npiBaseline(side)) }
    }
    /// The worse eye counts. With a typing error in one eye, the other one gives a result only if it is abnormal.
    public var worstNPi: TCCD.NPiFinding? {
        let worst = TCCD.Side.allCases.compactMap { npi($0) }.max()
        let hasError = TCCD.Side.allCases.contains { npiValue($0) != nil && npi($0) == nil }
        return hasError && worst?.state != .abnormal ? nil : worst
    }

    /// MCA pulsatility index of each side, where the velocities can be used.
    private var usablePulsatility: [(pi: Double, state: TCCD.SignState)] {
        TCCD.Side.allCases.compactMap { side -> (pi: Double, state: TCCD.SignState)? in
            let m = self[.init(.mca, side)]
            guard !m.isInconsistent, !m.isImplausible, let pi = m.pulsatilityIndex, let edv = m.edv else { return nil }
            switch TCCD.piFinding(pi, edv: edv) {
            case .low, .normal: return (pi, .negative)       // low resistance is not a sign of high ICP
            case .raised: return (pi, .borderline)
            case .lowFlow: return (pi, .abnormal)
            }
        }
    }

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
        case .pulsatility: return usablePulsatility.map { $0.state }.max()
        case .pupils: return worstNPi?.state
        }
    }

    /// The worse of the two sides, as shown on the tile of the sign.
    public func valueText(_ sign: TCCD.ICPSign) -> String? {
        guard state(sign) != nil else { return nil }
        func decimals(_ v: Double, _ n: Int) -> String { v.formatted(.number.precision(.fractionLength(n))) }
        let sides = TCCD.Side.allCases
        switch sign {
        case .sheath: return sides.filter { sheath($0) != nil }.compactMap { sheathValue($0) }.max().map { decimals($0, 1) + " mm" }
        case .nicp: return worstPressure.map { "\(Int($0.icp.rounded())) mmHg" }
        case .pulsatility: return usablePulsatility.map { $0.pi }.max().map { decimals($0, 2) }
        case .pupils: return sides.filter { npi($0) != nil }.compactMap { npiValue($0) }.min().map { decimals($0, 1) }
        }
    }

    public var measuredICPSigns: Int { TCCD.ICPSign.allCases.filter { state($0) != nil }.count }

    /// Two abnormal signs raise the suspicion (B-ICONIC, statements 4 and 22); two or more signs, all negative, lower it.
    /// A significant midline shift is never compatible with "unlikely".
    public var icpScreen: TCCD.ICPScreen {
        let states = TCCD.ICPSign.allCases.compactMap { state($0) }
        if states.filter({ $0 == .abnormal }).count >= 2 { return .suspected }
        if (midlineShift ?? 0) >= TCCD.significantShift || states.contains(where: { $0 != .negative }) { return .uncertain }
        return states.count >= 2 ? .unlikely : .incomplete
    }
}
