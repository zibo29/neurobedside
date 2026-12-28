import Foundation

// MARK: - Transcranial colour-coded Doppler

/// Vessels, windows, normal values and calculators for transcranial colour-coded Doppler (TCCD).
/// Colours assume the usual setting: red = flow toward the probe, blue = flow away. See docs/CLINICAL_LOGIC.md.
public enum TCCD {
    public enum Side: String, Codable, CaseIterable, Sendable, Identifiable {
        case right, left
        public var id: String { rawValue }
        public var other: Side { self == .right ? .left : .right }
        public var title: String { self == .right ? tr("Right side") : tr("Left side") }
        public var towardTitle: String { self == .right ? tr("toward the right") : tr("toward the left") }
        public var mcaTitle: String { self == .right ? tr("Right MCA") : tr("Left MCA") }
    }

    public enum Window: String, Codable, CaseIterable, Sendable, Identifiable {
        case temporal, orbital, suboccipital, submandibular
        public var id: String { rawValue }
        public var title: String {
            switch self {
            case .temporal: return tr("Temporal")
            case .orbital: return tr("Orbital")
            case .suboccipital: return tr("Suboccipital")
            case .submandibular: return tr("Submandibular")
            }
        }
        /// The suboccipital window is on the midline and shows both sides.
        public var hasSide: Bool { self != .suboccipital }
        public var probePosition: String {
            switch self {
            case .temporal: return tr("Above the cheekbone, between the outer corner of the eye and the ear, marker toward the eye (cardiac preset: toward the occiput). Landmark: the butterfly-shaped midbrain.")
            case .orbital: return tr("On the closed eyelid, with gel and without pressing. Reduce the output power first.")
            case .suboccipital: return tr("Below the occiput on the midline, neck flexed if allowed, beam toward the bridge of the nose. The vertebral arteries join in a Y to form the basilar.")
            case .submandibular: return tr("Below the angle of the jaw, same cardiac probe, beam upward. The internal carotid has a low-resistance flow and no branches in the neck.")
            }
        }
    }

    public enum Flow: String, Sendable {
        case toward, away
        /// Both colours in the same segment (bend).
        case both
        public var inverted: Flow {
            switch self {
            case .toward: return .away
            case .away: return .toward
            case .both: return .both
            }
        }
        public var title: String {
            switch self {
            case .toward: return tr("Red: flow toward the probe")
            case .away: return tr("Blue: flow away from the probe")
            case .both: return tr("Red and blue: flow in both directions")
            }
        }
    }

    public enum Vessel: String, Codable, CaseIterable, Sendable, Identifiable {
        case mca, mcaM2, aca, acaA2, pcaP1, pcaP2, icaTerminal, icaSiphon, ophthalmic, vaV4, vaV3, basilar, icaNeck
        public var id: String { rawValue }
        public var isPaired: Bool { self != .basilar }

        public var title: String {
            switch self {
            case .mca: return tr("Middle cerebral artery (M1)")
            case .mcaM2: return tr("Middle cerebral artery (M2)")
            case .aca: return tr("Anterior cerebral artery (A1)")
            case .acaA2: return tr("Anterior cerebral artery (A2)")
            case .pcaP1: return tr("Posterior cerebral artery (P1)")
            case .pcaP2: return tr("Posterior cerebral artery (P2)")
            case .icaTerminal: return tr("Internal carotid artery, bifurcation")
            case .icaSiphon: return tr("Internal carotid artery, siphon")
            case .ophthalmic: return tr("Ophthalmic artery")
            case .vaV4: return tr("Vertebral artery, intracranial (V4)")
            case .vaV3: return tr("Vertebral artery, extracranial (V3)")
            case .basilar: return tr("Basilar artery")
            case .icaNeck: return tr("Internal carotid artery in the neck")
            }
        }
        public var window: Window {
            switch self {
            case .mca, .mcaM2, .aca, .acaA2, .pcaP1, .pcaP2, .icaTerminal: return .temporal
            case .icaSiphon, .ophthalmic: return .orbital
            case .vaV4, .vaV3, .basilar: return .suboccipital
            case .icaNeck: return .submandibular
            }
        }
        /// Expected colour from the vessel's own side.
        public var flow: Flow {
            switch self {
            case .mca, .pcaP1, .icaTerminal, .ophthalmic, .vaV3: return .toward
            case .aca, .acaA2, .vaV4, .basilar, .icaNeck: return .away
            case .mcaM2, .pcaP2, .icaSiphon: return .both
            }
        }
        /// Depth from the vessel's own side, mm.
        public var depth: ClosedRange<Int>? {
            switch self {
            case .mca: return 40...65
            case .aca: return 60...75
            case .pcaP1, .pcaP2: return 60...65
            case .icaTerminal: return 60...67
            case .icaSiphon: return 60...65
            case .ophthalmic: return 50...60
            case .vaV4: return 45...80
            case .vaV3: return 45...55
            case .basilar: return 80...100
            case .icaNeck: return 40...60
            case .mcaM2, .acaA2: return nil
            }
        }
        /// Normal adult mean velocity, cm/s: at least the lower value and below the upper one.
        /// Upper limits: NICU 2025 table (vol. 1 p. 36), except the ophthalmic artery (Schiro 2022). Lower values: Schiro 2022, Siró 2026.
        public var normalMean: Range<Int>? {
            switch self {
            case .mca: return 46..<80
            case .aca: return 41..<80
            case .pcaP1, .pcaP2: return 33..<60
            case .icaSiphon: return 37..<70
            case .ophthalmic: return 16..<27
            case .vaV4: return 27..<50
            case .basilar: return 30..<60
            case .mcaM2, .acaA2, .icaTerminal, .vaV3, .icaNeck: return nil
            }
        }
        /// What the opposite colour, or another vessel nearby, can mean.
        public var hint: String {
            switch self {
            case .mca: return tr("Blue at this depth is often a vein (deep middle cerebral or cortical), not the artery.")
            case .aca: return tr("Red A1: reversed flow, a collateral through the anterior communicating artery. Look for carotid stenosis or occlusion.")
            case .mcaM2: return tr("Less deep than M1. Red at first, then blue as the branches curve away: this is the shape of the vessel, not reversed flow.")
            case .acaA2: return tr("Runs forward and upward near the midline: tilt the probe forward. Hard to see in many patients.")
            case .pcaP1: return tr("Curves around the midbrain and continues as P2, still toward the probe at first.")
            case .pcaP2: return tr("Red at first, then blue as it turns behind the midbrain. At the turn the colour disappears for a short stretch because flow is perpendicular to the beam: this is normal. The vein of Rosenthal runs next to the blue part and is also blue: check the arterial waveform.")
            case .icaTerminal: return tr("Red up to where it divides; from there the MCA is red and the ACA blue, so at the bifurcation you see both. Normal mean velocity about 40–50 cm/s.")
            case .icaSiphon: return tr("A curved vessel: the colour changes along the bend, red in the first part and blue in the last.")
            case .ophthalmic: return tr("High-resistance waveform is normal here. Blue: reversed flow, a collateral from the external carotid. Look for severe carotid stenosis or occlusion.")
            case .vaV4: return tr("Red V4: reversed flow, as in subclavian steal.")
            case .vaV3: return tr("Red loop before the artery enters the skull; it turns blue in V4. Use this segment for the Sviri ratio.")
            case .basilar: return tr("Follow the Y upward from the junction of the vertebral arteries.")
            case .icaNeck: return tr("Do not confuse it with the external carotid, which has branches and a high-resistance waveform. Use the internal carotid for the Lindegaard ratio.")
            }
        }
    }

    /// Colour expected in a normal subject for a vessel seen from a window with the probe on `probeSide`.
    /// nil = not seen from there. Through the opposite temporal window all directions invert.
    public static func expectedFlow(_ vessel: Vessel, side: Side?, window: Window, probeSide: Side) -> Flow? {
        guard vessel.window == window else { return nil }
        guard window.hasSide, let side, side != probeSide else { return vessel.flow }
        if vessel == .acaA2 || vessel == .icaTerminal { return nil }      // direction not described in the sources
        return window == .temporal ? vessel.flow.inverted : nil
    }

    /// One vessel on one side; side is nil for the basilar artery.
    public struct Site: Hashable, Codable, Sendable, Identifiable {
        public let vessel: Vessel
        public let side: Side?
        public init(_ vessel: Vessel, _ side: Side? = nil) {
            self.vessel = vessel
            self.side = vessel.isPaired ? side : nil
        }
        public var id: String { side.map { "\(vessel.rawValue)-\($0.rawValue)" } ?? vessel.rawValue }
        public static let all: [Site] = Vessel.allCases.flatMap { v in
            v.isPaired ? Side.allCases.map { Site(v, $0) } : [Site(v)]
        }
    }

    public struct Measurement: Codable, Sendable, Equatable {
        public var psv: Double?
        public var edv: Double?
        /// Mean velocity read on the machine. When it is missing the app calculates it.
        public var machineMean: Double?
        public init(psv: Double? = nil, edv: Double? = nil, machineMean: Double? = nil) {
            self.psv = psv; self.edv = edv; self.machineMean = machineMean
        }
        public var isEmpty: Bool { psv == nil && edv == nil && machineMean == nil }
        /// Above any velocity seen in practice: typing error.
        public var isImplausible: Bool { [psv, edv, machineMean].contains { ($0 ?? 0) > 500 } }
        /// True when the values contradict each other (typing error, or a mean measured at another time).
        public var isInconsistent: Bool {
            if let psv, let edv, psv <= edv { return true }
            guard let machineMean else { return false }
            if let psv, machineMean > psv { return true }
            if let edv, machineMean < edv { return true }
            return false
        }
        /// (PSV + 2 × EDV) / 3
        public var calculatedMean: Double? {
            guard let psv, let edv, psv > edv else { return nil }
            return (psv + 2 * edv) / 3
        }
        /// The typed mean counts even if PSV and EDV do not match it, so the ratios still work.
        public var mean: Double? {
            guard !isImplausible, let m = machineMean ?? calculatedMean, m > 0 else { return nil }
            return m
        }
        /// Gosling pulsatility index: (PSV − EDV) / mean
        public var pulsatilityIndex: Double? {
            guard !isInconsistent, let psv, let edv, let mean else { return nil }
            return (psv - edv) / mean
        }
    }

    public enum Level: Sendable { case low, normal, high }
    public static func level(_ mean: Double, in vessel: Vessel) -> Level? {
        guard let r = vessel.normalMean else { return nil }
        let m = mean.rounded()
        return m < Double(r.lowerBound) ? .low : m >= Double(r.upperBound) ? .high : .normal
    }

    // MARK: Vasospasm

    public enum Spasm: Int, Sendable, Comparable {
        // In order of attention needed, so that the worst of several vessels can be shown.
        case unlikely
        case hyperaemia
        /// Velocity under the cut-off but ratio in the spasm range.
        case ratioOnly
        /// High velocity, neck vessel not measured yet.
        case needsNeckVessel
        /// Above the arteriovenous index cut-off: likely, without a grade.
        case suspected
        case mild, moderate, severe
        public static func < (a: Spasm, b: Spasm) -> Bool { a.rawValue < b.rawValue }

        public var title: String {
            switch self {
            case .unlikely: return tr("Velocity below the vasospasm range")
            case .ratioOnly: return tr("High ratio with velocity below the cut-off: repeat soon")
            case .needsNeckVessel: return tr("High velocity: measure the neck artery")
            case .hyperaemia: return tr("Hyperaemia more likely than vasospasm")
            case .suspected: return tr("Vasospasm likely (grade not available)")
            case .mild: return tr("Mild vasospasm")
            case .moderate: return tr("Moderate vasospasm")
            case .severe: return tr("Severe vasospasm")
            }
        }
    }

    /// Lindegaard ratio with the MCA mean velocity.
    /// Velocity bands 120 / 150 / 200 cm/s; ratio < 3 hyperaemia, > 6 severe.
    public static func mcaSpasm(mean: Double, ratio: Double?) -> Spasm {
        guard mean >= 120 else { return (ratio ?? 0) >= 3 ? .ratioOnly : .unlikely }
        guard let ratio else { return .needsNeckVessel }
        guard ratio >= 3 else { return .hyperaemia }
        if mean >= 200 || ratio > 6 { return .severe }
        return mean >= 150 ? .moderate : .mild
    }

    /// Arteriovenous index: MCA mean / mean of the basal vein of Rosenthal. Above this value vasospasm is likely (Connolly 2018).
    public static let highArteriovenousIndex = 10.0
    /// Above any velocity expected in this vein: typing error.
    public static let implausibleVein = 100.0
    /// The index separates vasospasm from hyperaemia but gives no grade.
    public static func mcaSpasm(mean: Double, arteriovenousIndex index: Double) -> Spasm {
        let high = index > highArteriovenousIndex
        return mean >= 120 ? (high ? .suspected : .hyperaemia) : (high ? .ratioOnly : .unlikely)
    }

    /// Sviri ratio (basilar / extracranial vertebral) with the basilar mean velocity.
    /// > 70 cm/s and > 2 vasospasm; > 85 and > 2.5 moderate; > 85 and > 3 severe.
    public static func basilarSpasm(mean: Double, ratio: Double?) -> Spasm {
        guard mean > 70 else { return (ratio ?? 0) > 2 ? .ratioOnly : .unlikely }
        guard let ratio else { return .needsNeckVessel }
        guard ratio > 2 else { return .hyperaemia }
        if mean > 85 {
            if ratio > 3 { return .severe }
            if ratio > 2.5 { return .moderate }
        }
        return .mild
    }

    // MARK: Pressure

    /// Lower limit of the normal pulsatility index (Siró 2026).
    public static let lowPI = 0.7
    /// Upper limit of the normal pulsatility index.
    public static let highPI = 1.2
    /// PI above this value with a diastolic velocity below 20 cm/s suggests low flow, possibly from high ICP (B-ICONIC).
    public static let alarmPI = 1.3
    public static let lowDiastolic = 20.0
    /// Estimated ICP, mmHg: 20–22 is the band used by B-ICONIC to raise or exclude the suspicion of high ICP.
    public static let nicpBand = 20.0...22.0

    public enum ICPSuspicion: Sendable {
        case unlikely, borderline, suspected
        public var title: String {
            switch self {
            case .unlikely: return tr("Intracranial hypertension unlikely")
            case .borderline: return tr("Borderline: repeat and look at the other signs")
            case .suspected: return tr("Suspected intracranial hypertension: confirm")
            }
        }
    }
    public enum PIFinding: Sendable {
        case low, normal, raised, lowFlow
        public var title: String {
            switch self {
            case .low: return tr("Pulsatility low")
            case .normal: return tr("Pulsatility within normal limits")
            case .raised: return tr("Pulsatility raised")
            case .lowFlow: return tr("Low flow: possible high ICP")
            }
        }
        /// What the number means.
        public func meaning(in vessel: Vessel) -> String {
            switch self {
            case .low: return tr("Low resistance downstream: dilated vessels, as with high PaCO2 or hyperaemia. Below 0.5 look for a narrowing upstream.")
            case .normal: return tr("Normal resistance downstream. On its own it does not exclude high ICP.")
            case .raised: return vessel == .basilar      // one midline artery: no side to compare
                ? tr("More resistance downstream: rising ICP, low PaCO2, or a narrowing further along the artery.")
                : tr("More resistance downstream: rising ICP, low PaCO2, or a narrowing further along the artery. If only one side is high, think of a local cause.")
            case .lowFlow: return tr("Very little flow in diastole: perfusion may be at risk because of high ICP. Check the optic nerve and the other signs now.")
            }
        }
    }
    public static let piNormalRange = tr("Normal 0.7–1.2.")
    public static let piCutoffs = tr("Normal 0.7–1.2. Low flow: above 1.3 with EDV below 20 cm/s.")
    public static func piFinding(_ pi: Double, edv: Double) -> PIFinding {
        if pi > alarmPI && edv < lowDiastolic { return .lowFlow }
        return pi > highPI ? .raised : pi < lowPI ? .low : .normal
    }

    /// The cut-offs hold for the intracranial arteries. The ophthalmic, extracranial vertebral and neck carotid arteries have
    /// a different resistance: no judgement. "Low flow" is a criterion of the MCA only (B-ICONIC).
    public static func piFinding(_ pi: Double, edv: Double, in vessel: Vessel) -> PIFinding? {
        switch vessel {
        case .ophthalmic, .vaV3, .icaNeck: return nil
        case .mca: return piFinding(pi, edv: edv)
        default: return pi > highPI ? .raised : pi < lowPI ? .low : .normal
        }
    }

    public struct PressureEstimate: Equatable, Sendable {
        public let cpp: Double
        public let icp: Double
        public var suspicion: ICPSuspicion {
            icp < TCCD.nicpBand.lowerBound ? .unlikely : icp > TCCD.nicpBand.upperBound ? .suspected : .borderline
        }
    }
    /// nCPP = MAP × EDV / mean + 14 (Czosnyka 1998); nICP = MAP − nCPP.
    public static func pressure(map: Double, edv: Double, mean: Double) -> PressureEstimate? {
        guard (20...250).contains(map), mean > 0, edv >= 0, edv <= mean else { return nil }
        let cpp = map * edv / mean + 14
        return PressureEstimate(cpp: cpp, icp: map - cpp)
    }

    /// Midline shift, mm: half the difference between the distances skull–third ventricle from the two sides.
    public static func midlineShift(right: Double, left: Double) -> Double { abs(right - left) / 2 }
    public static let significantShift = 5.0

    // MARK: Circulatory arrest

    public enum ArrestSite: String, Codable, CaseIterable, Sendable, Identifiable {
        case mcaRight, mcaLeft, basilar
        public var id: String { rawValue }
        public var title: String {
            switch self {
            case .mcaRight: return Side.right.mcaTitle
            case .mcaLeft: return Side.left.mcaTitle
            case .basilar: return tr("Basilar or vertebral artery")
            }
        }
    }

    public enum FlowPattern: String, Codable, CaseIterable, Sendable, Identifiable {
        case forward, oscillating, spikes, noSignal
        public var id: String { rawValue }
        public var title: String {
            switch self {
            case .forward: return tr("Forward flow")
            case .oscillating: return tr("Oscillating")
            case .spikes: return tr("Systolic spikes")
            case .noSignal: return tr("No signal")
            }
        }
        public var detail: String {
            switch self {
            case .forward: return tr("Flow goes forward in diastole too, or does not reverse.")
            case .oscillating: return tr("Forward in systole, reversed in diastole, with no net flow.")
            case .spikes: return tr("Only short systolic spikes: under 200 ms and under 50 cm/s.")
            case .noSignal: return tr("Counts only if flow was seen earlier through the same window.")
            }
        }
    }

    public enum ArrestVerdict: Equatable, Sendable {
        case incomplete
        case flowPresent
        /// A vessel without signal, and no proof that its window is good.
        case windowNotProven
        case repeatNeeded
        case compatible

        public var title: String {
            switch self {
            case .incomplete: return tr("Choose the waveform in all three vessels")
            case .flowPresent: return tr("Forward flow present: pattern of circulatory arrest not met")
            case .windowNotProven: return tr("No signal without a proven window: cannot be interpreted")
            case .repeatNeeded: return tr("Pattern of circulatory arrest: repeat after 30 minutes")
            case .compatible: return tr("Pattern compatible with cerebral circulatory arrest")
            }
        }
    }
}

public struct TCCDPayload: Codable, Sendable, Equatable {
    /// Keyed by `TCCD.Site.id`.
    public var measurements: [String: TCCD.Measurement] = [:]
    public var map: Double?
    /// Mean velocity of the basal vein of Rosenthal, cm/s.
    public var rosenthalRight: Double?
    public var rosenthalLeft: Double?
    /// Distance from the skull to the third ventricle, mm.
    public var midlineRight: Double?
    public var midlineLeft: Double?
    /// Keyed by `TCCD.ArrestSite.rawValue`.
    public var arrest: [String: TCCD.FlowPattern] = [:]
    public var windowProven: Bool?
    public var repeatedAfter30Min: Bool?
    /// Optic nerve sheath diameter, mm, and the first value recorded for this patient.
    public var sheathRight: Double?
    public var sheathLeft: Double?
    public var sheathBaselineRight: Double?
    public var sheathBaselineLeft: Double?
    /// Skull-base fracture or eye injury.
    public var sheathNotUsable: Bool?
    public var notes = ""
    public init() {}

    public subscript(_ site: TCCD.Site) -> TCCD.Measurement {
        get { measurements[site.id] ?? TCCD.Measurement() }
        set { measurements[site.id] = newValue.isEmpty ? nil : newValue }
    }

    public var isEmpty: Bool {
        measurements.isEmpty && midlineShift == nil && arrest.isEmpty && sheathRight == nil && sheathLeft == nil
            && rosenthalRight == nil && rosenthalLeft == nil
    }

    // MARK: Vasospasm

    public func lindegaard(_ side: TCCD.Side) -> Double? {
        guard let mca = self[.init(.mca, side)].mean, let ica = self[.init(.icaNeck, side)].mean else { return nil }
        return mca / ica
    }
    public func mcaSpasm(_ side: TCCD.Side) -> TCCD.Spasm? {
        guard let mean = self[.init(.mca, side)].mean else { return nil }
        // Lindegaard first, because it grades the vasospasm; the index only when the neck carotid is missing.
        if lindegaard(side) == nil, let byVein = veinSpasm(side) { return byVein }
        return TCCD.mcaSpasm(mean: mean, ratio: lindegaard(side))
    }
    public func rosenthal(_ side: TCCD.Side) -> Double? { side == .right ? rosenthalRight : rosenthalLeft }
    public func arteriovenousIndex(_ side: TCCD.Side) -> Double? {
        guard let mca = self[.init(.mca, side)].mean, let vein = rosenthal(side), vein > 0, vein <= TCCD.implausibleVein else { return nil }
        return mca / vein
    }
    public func veinSpasm(_ side: TCCD.Side) -> TCCD.Spasm? {
        guard let mean = self[.init(.mca, side)].mean, let index = arteriovenousIndex(side) else { return nil }
        return TCCD.mcaSpasm(mean: mean, arteriovenousIndex: index)
    }
    /// One index points to vasospasm and the other does not.
    public func ratiosDisagree(_ side: TCCD.Side) -> Bool {
        guard lindegaard(side) != nil, let a = mcaSpasm(side), let b = veinSpasm(side) else { return false }
        return (a >= .suspected) != (b >= .suspected)
    }
    /// Mean of the two extracranial vertebral arteries, or the only one measured.
    public var extracranialVertebralMean: Double? {
        let v = TCCD.Side.allCases.compactMap { self[.init(.vaV3, $0)].mean }
        return v.isEmpty ? nil : v.reduce(0, +) / Double(v.count)
    }
    public var sviri: Double? {
        guard let ba = self[.init(.basilar)].mean, let va = extracranialVertebralMean else { return nil }
        return ba / va
    }
    public var basilarSpasm: TCCD.Spasm? {
        self[.init(.basilar)].mean.map { TCCD.basilarSpasm(mean: $0, ratio: sviri) }
    }

    /// The finding that needs most attention among the two MCAs and the basilar artery, with its ratio when known.
    public var worstSpasm: (finding: TCCD.Spasm, mean: Double, ratio: Double?)? {
        var all: [(finding: TCCD.Spasm, mean: Double, ratio: Double?)] = []
        for side in TCCD.Side.allCases {
            if let f = mcaSpasm(side), let m = self[.init(.mca, side)].mean { all.append((f, m, lindegaard(side))) }
        }
        if let f = basilarSpasm, let m = self[.init(.basilar)].mean { all.append((f, m, sviri)) }
        return all.max { $0.finding < $1.finding }
    }

    // MARK: Pressure

    /// The higher estimated ICP of the two sides (B-ICONIC: use the worse one).
    public var worstPressure: TCCD.PressureEstimate? {
        TCCD.Side.allCases.compactMap { pressure($0) }.max { $0.icp < $1.icp }
    }
    public func pressure(_ side: TCCD.Side) -> TCCD.PressureEstimate? {
        let m = self[.init(.mca, side)]
        guard let map, !m.isInconsistent, let edv = m.edv, let mean = m.mean else { return nil }
        return TCCD.pressure(map: map, edv: edv, mean: mean)
    }
    public var midlineShift: Double? {
        guard let midlineRight, let midlineLeft else { return nil }
        return TCCD.midlineShift(right: midlineRight, left: midlineLeft)
    }
    /// Side toward which the third ventricle is displaced: away from the longer distance.
    public var midlineShiftToward: TCCD.Side? {
        guard let midlineRight, let midlineLeft, midlineRight != midlineLeft else { return nil }
        return midlineRight > midlineLeft ? .left : .right
    }

    // MARK: Circulatory arrest

    public var arrestVerdict: TCCD.ArrestVerdict {
        let patterns = TCCD.ArrestSite.allCases.compactMap { arrest[$0.rawValue] }
        if patterns.contains(.forward) { return .flowPresent }
        guard patterns.count == TCCD.ArrestSite.allCases.count else { return .incomplete }
        if patterns.contains(.noSignal) && windowProven != true { return .windowNotProven }
        return repeatedAfter30Min == true ? .compatible : .repeatNeeded
    }

    public var summary: String {
        var parts: [String] = []
        for side in TCCD.Side.allCases {
            let m = self[.init(.mca, side)]
            guard let mean = m.mean else { continue }
            var s = trf("%@ %d cm/s", side.mcaTitle, Int(mean.rounded()))
            if let pi = m.pulsatilityIndex { s += trf(", PI %.1f", pi) }
            if let lr = lindegaard(side) { s += trf(", Lindegaard %.1f", lr) }
            if let index = arteriovenousIndex(side) { s += trf(", AV index %.1f", index) }
            if let p = pressure(side) { s += trf(", nICP %d mmHg", Int(p.icp.rounded())) }
            parts.append(s)
        }
        if let ba = self[.init(.basilar)].mean {
            var s = trf("BA %d cm/s", Int(ba.rounded()))
            if let sviri { s += trf(", Sviri %.1f", sviri) }
            parts.append(s)
        }
        for side in TCCD.Side.allCases {
            if let mm = sheathValue(side) { parts.append(trf(side == .right ? "Right optic nerve %.1f mm" : "Left optic nerve %.1f mm", mm)) }
        }
        if icpScreen != .incomplete { parts.append(icpScreen.title) }
        if let midlineShift { parts.append([trf("Midline shift %.1f mm", midlineShift), midlineShiftToward?.towardTitle].compactMap { $0 }.joined(separator: " ")) }
        if !arrest.isEmpty { parts.append(arrestVerdict.title) }
        if parts.isEmpty { return measurements.isEmpty ? tr("TCCD: no measurements") : trf("TCCD: %d vessels measured", measurements.count) }
        return parts.joined(separator: " · ")
    }
}

// MARK: - Guides

extension TCCD {
    public static let vasospasmGuide = HelpGuide(
        howToElicit: [
            tr("Middle cerebral artery: measure the mean velocity at two or three depths and use the highest."),
            tr("Lindegaard ratio = MCA mean / mean of the internal carotid in the neck, same side."),
            tr("Arteriovenous index = MCA mean / mean of the basal vein of Rosenthal, same side."),
            tr("Basal vein of Rosenthal: same temporal window, next to P2, blue, with an almost flat waveform of about 10 cm/s."),
            tr("Sviri ratio = basilar mean / mean of the extracranial vertebral arteries (average of the two sides).")
        ],
        whatCounts: [
            tr("MCA: 120–149 cm/s mild, 150–199 moderate, 200 or more severe, only if the Lindegaard ratio is 3 or more. A ratio above 6 is severe."),
            tr("Basilar: vasospasm above 70 cm/s with ratio above 2; moderate above 85 with ratio above 2.5; severe above 85 with ratio above 3."),
            tr("ACA: suspect vasospasm above 120 cm/s, with a rise of 50% or 50 cm/s from baseline, or with an ACA / neck ICA ratio above 4 (Sloan). PCA: above 110 cm/s."),
            tr("High velocity with a low ratio: hyperaemia."),
            tr("Arteriovenous index above 10: vasospasm likely; 10 or less with a high velocity: hyperaemia (Connolly 2018, subarachnoid haemorrhage). It gives no grade: the app uses it when the neck carotid is missing."),
            tr("MCA: a rise of more than 50 cm/s or 25% in 24 h is a warning sign even below the cut-offs.")
        ],
        pitfalls: [
            tr("The trend counts more than a single value: repeat at the same depth, same side, similar blood pressure and PaCO2."),
            tr("A normal study does not exclude vasospasm of the distal branches. For ACA and PCA the test is less accurate and the app gives no grade."),
            tr("After head injury vasospasm often starts on day 2 (Oertel 2005): begin the measurements on day 1 and repeat them every day in the first week."),
            tr("High velocities without clinical signs call for closer monitoring, not automatic treatment."),
            tr("Sources differ on the grades: some call 120–159 cm/s mild, others grade the ratio 3–4.5, 4.5–6 and above 6.")
        ],
        referenceIDs: ["lindegaard1989", "sviri2006", "soustiel2002", "connolly2018", "oertel2005", "schiro2022", "ibccSono", "nicu2025", "sonic2025"])

    public static let pressureGuide = HelpGuide(
        howToElicit: [
            tr("Measure PSV and EDV of the MCA on both sides and read the invasive MAP at the same moment."),
            tr("nCPP = MAP × EDV / mean velocity + 14"),
            tr("nICP = MAP − nCPP"),
            tr("Pulsatility index = (PSV − EDV) / mean velocity"),
            tr("Midline shift: from each side measure the distance from the skull to the centre of the third ventricle; shift = half the difference.")
        ],
        whatCounts: [
            tr("nICP below 20 mmHg: intracranial hypertension unlikely. Above 22 mmHg: suspected. If the sides differ, use the worse one."),
            tr("Pulsatility index: it shows the resistance downstream of the artery. Normal 0.7–1.2. Above 1.3 with EDV below 20 cm/s: low flow, possible high ICP. Below 0.7: dilated vessels."),
            tr("High on both sides: think of raised ICP. High on one side: think of a local cause, such as stenosis or vasospasm."),
            tr("Midline shift of 5 mm or more is significant; confirm with CT.")
        ],
        pitfalls: [
            tr("It is an estimate, useful mainly to exclude high ICP. It does not replace invasive monitoring when this is indicated and available."),
            tr("The estimate tends to run a few mmHg high in some studies and low in others: use it to exclude high ICP, not to measure it."),
            tr("In the original study (Czosnyka 1998, head injury) the estimate was within 10 mmHg of the measured ICP in 68% of examinations, and within 5 mmHg in 39%."),
            tr("PaCO2, blood pressure and heart rate change the pulsatility index: check that ventilation is stable."),
            tr("Do not use it with non-pulsatile flow (V-A ECMO, LVAD). A previous craniectomy changes the measurements.")
        ],
        referenceIDs: ["robba2025", "robba2026", "siro2026", "baska2024", "rasulo2022", "czosnyka1998", "stolz1999", "pocusTCD", "nicu2025", "sonic2025"])

    public static let arrestGuide = HelpGuide(
        howToElicit: [
            tr("Before starting: systolic pressure at least 70 mmHg, stable."),
            tr("Study both middle cerebral arteries and the basilar or vertebral arteries."),
            tr("Repeat the whole study after at least 30 minutes.")
        ],
        whatCounts: [
            tr("Oscillating flow: forward in systole and reversed in diastole, with zero net flow."),
            tr("Systolic spikes: under 200 ms and under 50 cm/s, with no flow in the rest of the cycle."),
            tr("No signal: valid only if flow was seen earlier through the same window.")
        ],
        pitfalls: [
            tr("It is an ancillary test: it does not replace the clinical examination and the apnea test. Follow local law."),
            tr("Diastolic flow can persist despite brain death after craniectomy or skull-base fracture, in anoxic injury or with an intra-aortic balloon pump."),
            tr("10–20% of patients have no usable temporal window.")
        ],
        referenceIDs: ["ducrocq1998", "deana2024", "greer2023", "nicu2025"])

    public static let mapGuide = HelpGuide(
        howToElicit: [
            tr("Choose the window and the side of the probe: the map shows the colours expected in a normal subject."),
            tr("Tap an artery to see depth and normal velocity, and to enter your values."),
            tr("Pulsatility index = (PSV − EDV) / mean velocity"),
            tr("Use pulsed Doppler with a 5–10 mm gate and keep the beam as parallel to the artery as possible.")
        ],
        whatCounts: [
            tr("Red: flow toward the probe. Blue: flow away from the probe. Check that the colour scale on the machine is not inverted."),
            tr("Through the opposite temporal window the colours invert."),
            tr("Pulsatility index: it shows the resistance downstream of the artery. Normal 0.7–1.2. Above 1.3 with EDV below 20 cm/s: low flow, possible high ICP. Below 0.7: dilated vessels."),
            tr("Children: higher upper limits. MCA < 170, ACA < 150, siphon < 130, PCA and basilar < 100, vertebral < 80 cm/s. The app judges adult values only."),
            tr("Grey: segments not studied from that window. M3, A3 and P3 are drawn only for orientation.")
        ],
        pitfalls: [
            tr("The map and the 3D model show one normal adult: variants of the circle of Willis are common. The ultrasound picture is simulated."),
            tr("In the temporal window point the marker of the probe to the patient's eye. A cardiac preset mirrors the image: point the marker to the occiput, or change preset."),
            tr("Normal velocities are without angle correction. They fall with age and rise with PaCO2, anaemia and blood pressure."),
            tr("Healthy young adults can have an MCA mean just above 80 cm/s; over 60 years about 60 cm/s is expected."),
            tr("Angle correction: leave it off, because the normal values are uncorrected. If you use it, only with a clear stretch of vessel and never above 60°."),
            tr("If no window is found on one side, try the other.")
        ],
        referenceIDs: ["nedelmann2009", "siro2026", "schiro2022", "pocusTCD", "nicu2025", "grittiTCCD", "sonic2025", "bartels2024", "fda2023", "robba2025", "baska2024", "erdogmus2007", "mitsuhashi2009"])
}

public enum TCCDReferences {
    private static let pubmed = "Citation checked on Europe PMC/PubMed; abstract read."
    public static let siro2026 = Reference(
        id: "siro2026",
        citation: "Siró P, Fülesdi Z, Molnár C, Almási R, Csiba L, Fülesdi B. Point-of-care transcranial Doppler sonography at the intensive care unit: a practical review of the fundamentals. J Clin Med. 2026;15(4):1630.",
        doi: "10.3390/jcm15041630", status: .verified, note: "Full text read. Terminal carotid depth and lower value for the siphon.")
    public static let schiro2022 = Reference(
        id: "schiro2022",
        citation: "Schiro B, Hasan M, Bryce Y, Peña C. Intracranial and extracranial evaluation. Tech Vasc Interv Radiol. 2022;25(4):100862.",
        doi: "10.1016/j.tvir.2022.100862", status: .verified, note: "Tables read. Normal velocities (no angle correction), MCA and basilar vasospasm grades.")
    public static let nedelmann2009 = Reference(
        id: "nedelmann2009",
        citation: "Nedelmann M, Stolz E, Gerriets T, et al. Consensus recommendations for transcranial color-coded duplex sonography for the assessment of intracranial arteries in clinical trials on acute stroke. Stroke. 2009;40(10):3238-3244.",
        doi: "10.1161/STROKEAHA.109.555169", status: .verified, note: pubmed)
    public static let lindegaard1989 = Reference(
        id: "lindegaard1989",
        citation: "Lindegaard KF, Nornes H, Bakke SJ, Sorteberg W, Nakstad P. Cerebral vasospasm diagnosis by means of angiography and blood velocity measurements. Acta Neurochir (Wien). 1989;100(1-2):12-24.",
        doi: "10.1007/BF01405268", status: .verified, note: pubmed)
    public static let sviri2006 = Reference(
        id: "sviri2006",
        citation: "Sviri GE, Ghodke B, Britz GW, et al. Transcranial Doppler grading criteria for basilar artery vasospasm. Neurosurgery. 2006;59(2):360-366.",
        doi: "10.1227/01.NEU.0000223502.93013.6E", status: .verified, note: "Abstract read, with the grades and their sensitivity and specificity.")
    public static let soustiel2002 = Reference(
        id: "soustiel2002",
        citation: "Soustiel JF, Shik V, Shreiber R, Tavor Y, Goldsher D. Basilar vasospasm diagnosis: investigation of a modified \"Lindegaard Index\". Stroke. 2002;33(1):72-77.",
        doi: "10.1161/hs0102.100484", status: .verified, note: "Abstract read. Extracranial vertebral artery at 45–55 mm, mean of the two sides.")
    public static let baska2024 = Reference(
        id: "baska2024",
        citation: "Baska A, Sporysz-Janiec K, Figura M, Andruszkiewicz P, Zawadka M. Transcranial sonography: practical use in the intensive care unit. Anaesthesiol Intensive Ther. 2024;56(5):267-276.",
        doi: "10.5114/ait.2024.146640", status: .verified, note: "Pulsatility passages read in the full text: below 0.5 suggests a narrowing upstream, above 1.2 one downstream.")
    public static let pansell2023 = Reference(
        id: "pansell2023",
        citation: "Pansell J, Bell M, Rudberg P, Friman O, Cooray C. Optic nerve sheath diameter in intracranial hypertension: measurement external or internal of the dura mater? J Neuroimaging. 2023;33(1):58-66.",
        doi: "10.1111/jon.13062", status: .verified, note: "Full text read: median 6.7 mm outside and 5.2 mm inside the dura, not interchangeable. Best inner cut-off 5.3 mm for ICP of 20 mmHg or more, AUROC 0.64.")
    public static let connolly2018 = Reference(
        id: "connolly2018",
        citation: "Connolly F, Schreiber SJ, Leithner C, Bohner G, Vajkoczy P, Valdueza JM. Assessment of intracranial venous blood flow after subarachnoid hemorrhage: a new approach to diagnose vasospasm with transcranial color-coded duplex sonography. J Neurosurg. 2018;129(5):1136-1142.",
        doi: "10.3171/2017.5.JNS17232", status: .verified, note: pubmed)
    public static let oertel2005 = Reference(
        id: "oertel2005",
        citation: "Oertel M, Boscardin WJ, Obrist WD, et al. Posttraumatic vasospasm: the epidemiology, severity, and time course of an underestimated phenomenon: a prospective study performed in 299 patients. J Neurosurg. 2005;103(5):812-824.",
        doi: "10.3171/jns.2005.103.5.0812", status: .verified, note: pubmed)
    public static let robba2025 = Reference(
        id: "robba2025",
        citation: "Robba C, Picetti E, Vásquez-García S, et al. The Brussels consensus for non-invasive ICP monitoring when invasive systems are not available in the care of TBI patients (B-ICONIC). Intensive Care Med. 2025;51(1):4-20.",
        doi: "10.1007/s00134-024-07756-2", status: .verified, note: "Full text supplied by Dave. TBI only.")
    public static let rasulo2022 = Reference(
        id: "rasulo2022",
        citation: "Rasulo FA, Calza S, Robba C, et al. Transcranial Doppler as a screening test to exclude intracranial hypertension in brain-injured patients: the IMPRESSIT-2 study. Crit Care. 2022;26(1):110.",
        doi: "10.1186/s13054-022-03978-2", status: .verified, note: "Abstract read. Negative predictive value 91–99%, best cut-off 20.5 mmHg, mean bias −3.3 mmHg.")
    public static let czosnyka1998 = Reference(
        id: "czosnyka1998",
        citation: "Czosnyka M, Matta BF, Smielewski P, Kirkpatrick PJ, Pickard JD. Cerebral perfusion pressure in head-injured patients: a noninvasive assessment using transcranial Doppler ultrasonography. J Neurosurg. 1998;88(5):802-808.",
        doi: "10.3171/jns.1998.88.5.0802", status: .verified, note: "Full text supplied by Dave. Formula and accuracy on p. 804: eCPP = MAP × FVd / FVm + 14; eICP = MAP × (1 − FVd / FVm) − 14.")
    public static let stolz1999 = Reference(
        id: "stolz1999",
        citation: "Stolz E, Gerriets T, Fiss I, Babacan SS, Seidel G, Kaps M. Comparison of transcranial color-coded duplex sonography and cranial CT measurements for determining third ventricle midline shift in space-occupying stroke. AJNR Am J Neuroradiol. 1999;20(8):1567-1571.",
        status: .verified, note: pubmed)
    public static let ducrocq1998 = Reference(
        id: "ducrocq1998",
        citation: "Ducrocq X, Hassler W, Moritake K, et al. Consensus opinion on diagnosis of cerebral circulatory arrest using Doppler-sonography. J Neurol Sci. 1998;159(2):145-150.",
        doi: "10.1016/S0022-510X(98)00158-0", status: .partiallyVerified, note: "Abstract read; the criteria come from later reviews that cite it.")
    public static let deana2024 = Reference(
        id: "deana2024",
        citation: "Deana C, Biasucci DG, Aspide R, et al. Transcranial Doppler and color-coded Doppler use for brain death determination in adult patients: a pictorial essay. J Ultrasound Med. 2024;43(5):979-992.",
        doi: "10.1002/jum.16421", status: .verified, note: pubmed)
    public static let ibccSono = Reference(
        id: "ibccSono",
        citation: "Farkas J. Neurosonology. Internet Book of Critical Care (IBCC), emcrit.org/ibcc/sono (accessed 2026-12-26).",
        status: .partiallyVerified, note: "Secondary source, read online.")
    public static let pocusTCD = Reference(
        id: "pocusTCD",
        citation: "Show Me The POCUS. Transcranial Doppler. showmethepocus.com/transcranial-doppler (accessed 2026-12-26).",
        status: .partiallyVerified, note: "Secondary source, read online.")
    public static let nicu2025 = Reference(
        id: "nicu2025",
        citation: "NICU 2025 course notes, sessions 7 and 8 (Sarwal A): transcranial Doppler and brain ultrasound, basics and advanced; pathologies volume (subarachnoid haemorrhage, brain death).",
        status: .partiallyVerified, note: "Course notes supplied by Dave, read in full for these chapters. Unpublished.")
    public static let grittiTCCD = Reference(
        id: "grittiTCCD",
        citation: "Gritti P. TCCD, chapter from the Neuro Masterclass lecture.",
        status: .partiallyVerified, note: "Course material supplied by Dave. Colours of the contralateral arteries, M2 and P1/P2. Unpublished.")
    public static let sonic2025 = Reference(
        id: "sonic2025",
        citation: "SoNIC 2025 course slides: Del Sette (transcranial Doppler technique and normal values), Sassos (vasospasm), Non-invasive ICP.",
        status: .partiallyVerified, note: "Course slides supplied by Dave, read slide by slide. Unpublished; the papers they quote were not checked one by one.")
    public static let hirzallah2024 = Reference(
        id: "hirzallah2024",
        citation: "Hirzallah MI, Lochner P, Hafeez MU, et al. Optic nerve sheath diameter point-of-care ultrasonography quality criteria checklist: an international consensus statement. Crit Care Med. 2024;52(10):1543-1556.",
        doi: "10.1097/CCM.0000000000006345", status: .partiallyVerified, note: "Abstract read; the criteria were read in the SoNIC 2025 slides that reproduce the checklist.")
    public static let robba2018 = Reference(
        id: "robba2018",
        citation: "Robba C, Santori G, Czosnyka M, et al. Optic nerve sheath diameter measured sonographically as non-invasive estimator of intracranial pressure: a systematic review and meta-analysis. Intensive Care Med. 2018;44(8):1284-1294.",
        doi: "10.1007/s00134-018-5305-7", status: .verified, note: pubmed)
    public static let robba2026 = Reference(
        id: "robba2026",
        citation: "Robba C, Picetti E, Bertuccio A, et al. Non-invasive ICP monitoring when invasive systems are available in the care of acute brain injured patients: a clinical approach. J Anesth Analg Crit Care. 2026;6(1):27.",
        doi: "10.1186/s44158-026-00356-0", status: .verified, note: "Passages on optic nerve, Doppler and pulsatility read in the full text. Sheath at 5.9 mm: sensitivity and specificity 0.83.")
    public static let melo2025 = Reference(
        id: "melo2025",
        citation: "Melo RH, Gioli-Pereira L, Machado FS, Robba C. Optic nerve sheath diameter sonography for the diagnosis of increased intracranial pressure in nontraumatic neurocritically ill patients. Neurocrit Care. 2025;43(2):659-670.",
        doi: "10.1007/s12028-025-02249-6", status: .verified, note: pubmed)
    public static let aspide2020 = Reference(
        id: "aspide2020",
        citation: "Aspide R, Bertolini G, Albini Riccioli L, et al. A proposal for a new protocol for sonographic assessment of the optic nerve sheath diameter: the CLOSED protocol. Neurocrit Care. 2020;32(1):327-332.",
        doi: "10.1007/s12028-019-00853-x", status: .verified, note: pubmed)
    public static let bartels2024 = Reference(
        id: "bartels2024",
        citation: "Bartels E. Transcranial colour-coded duplex sonography. EFSUMB Course Book, 3rd ed., chapter 42 (2024 update).",
        status: .partiallyVerified, note: "Read online. Probe frequency, image depth, colour scale, angle correction. It asks for a 10–15 mm gate; the app shows 5–10 mm.")
    public static let fda2023 = Reference(
        id: "fda2023",
        citation: "US Food and Drug Administration. Marketing clearance of diagnostic ultrasound systems and transducers: guidance. 2023.",
        status: .partiallyVerified, note: "Table and section on ophthalmic use read: MI 0.23 or less, TI 1 or less.")
    public static let erdogmus2007 = Reference(
        id: "erdogmus2007",
        citation: "Erdogmus S, Govsa F. Accurate course and relationships of the intraorbital part of the ophthalmic artery in the sagittal plane. Minim Invasive Neurosurg. 2007;50(4):202-208.",
        doi: "10.1055/s-2007-985862",
        status: .partiallyVerified, note: "Abstract read. Course of the ophthalmic artery on the map: first part below and lateral to the optic nerve in 89%, then across it, above the nerve in 73.7%.")
    /// Credit required by the licence of the anatomical model (CC BY 4.0): keep it visible in the app.
    public static let mitsuhashi2009 = Reference(
        id: "mitsuhashi2009",
        citation: "Mitsuhashi N, Fujieda K, Tamura T, Kawamoto S, Takagi T, Okubo K. BodyParts3D: 3D structure database for anatomical concepts. Nucleic Acids Res. 2009;37(Database issue):D782-D785.",
        doi: "10.1093/nar/gkn613",
        status: .verified,
        note: "Anatomical model of the 3D view and of the maps: BodyParts3D, © The Database Center for Life Science, CC BY 4.0 (creativecommons.org/licenses/by/4.0), as prepared by Human Atlas and Dagno. Changed for this app: parts selected, simplified and recoloured, right side mirrored, ophthalmic artery redrawn.")
    public static let all = [siro2026, schiro2022, nedelmann2009, lindegaard1989, sviri2006, soustiel2002, robba2025, rasulo2022,
                             czosnyka1998, stolz1999, ducrocq1998, deana2024, ibccSono, pocusTCD, nicu2025, grittiTCCD, sonic2025,
                             hirzallah2024, robba2018, robba2026, melo2025, aspide2020, bartels2024, fda2023, connolly2018, oertel2005, baska2024, pansell2023,
                             erdogmus2007, mitsuhashi2009]
}
