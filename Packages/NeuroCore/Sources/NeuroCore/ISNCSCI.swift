import Foundation

// MARK: - ISNCSCI / ASIA Impairment Scale

/// International Standards for Neurological Classification of SCI (ISNCSCI, revised 2019; Rupp 2021).
/// Classification steps 1–6 of the worksheet: sensory levels, motor levels, NLI, complete/incomplete, AIS, ZPP.
/// Only key muscles are scored; non-key muscle function more than 3 levels below the motor level can be flagged per side
/// (used for AIS B vs C, as the 2019 worksheet allows). Values not tested (NT) make dependent results "ND".
public enum ISNCSCI {
    public enum Side: String, Codable, CaseIterable, Sendable, Identifiable {
        case right = "R", left = "L"
        public var id: String { rawValue }
        public var title: String { self == .right ? tr("Right") : tr("Left") }
    }

    /// Levels in rostro-caudal order. Index 0 = C1 (only used as a result: C2 already abnormal).
    public static let levels: [String] = ["C1", "C2", "C3", "C4", "C5", "C6", "C7", "C8",
                                          "T1", "T2", "T3", "T4", "T5", "T6", "T7", "T8", "T9", "T10", "T11", "T12",
                                          "L1", "L2", "L3", "L4", "L5", "S1", "S2", "S3", "S4-5"]
    /// The 28 key sensory points (C2 … S4-5).
    public static let dermatomes: [String] = Array(levels.dropFirst())
    public static let upperKeyMuscles = ["C5", "C6", "C7", "C8", "T1"]
    public static let lowerKeyMuscles = ["L2", "L3", "L4", "L5", "S1"]
    public static let keyMuscles = upperKeyMuscles + lowerKeyMuscles

    public static func index(_ level: String) -> Int { levels.firstIndex(of: level) ?? 0 }

    public static func muscleName(_ level: String) -> String {
        switch level {
        case "C5": return tr("Elbow flexors")
        case "C6": return tr("Wrist extensors")
        case "C7": return tr("Elbow extensors")
        case "C8": return tr("Finger flexors")
        case "T1": return tr("Finger abductors (little finger)")
        case "L2": return tr("Hip flexors")
        case "L3": return tr("Knee extensors")
        case "L4": return tr("Ankle dorsiflexors")
        case "L5": return tr("Long toe extensors")
        case "S1": return tr("Ankle plantar flexors")
        default: return ""
        }
    }

    /// Key sensory point landmark (ISNCSCI 2019 worksheet).
    public static func landmark(_ level: String) -> String {
        switch level {
        case "C2": return tr("At least 1 cm lateral to the occipital protuberance")
        case "C3": return tr("Supraclavicular fossa, midclavicular line")
        case "C4": return tr("Over the acromioclavicular joint")
        case "C5": return tr("Lateral antecubital fossa")
        case "C6": return tr("Thumb, dorsal proximal phalanx")
        case "C7": return tr("Middle finger, dorsal proximal phalanx")
        case "C8": return tr("Little finger, dorsal proximal phalanx")
        case "T1": return tr("Medial antecubital fossa")
        case "T2": return tr("Apex of the axilla")
        case "T3": return tr("3rd intercostal space, midclavicular line")
        case "T4": return tr("4th intercostal space (nipple line)")
        case "T5": return tr("5th intercostal space (between T4 and T6)")
        case "T6": return tr("Xiphisternum")
        case "T7": return tr("Between T6 and T8")
        case "T8": return tr("Halfway between T6 and T10")
        case "T9": return tr("Between T8 and T10")
        case "T10": return tr("Umbilicus")
        case "T11": return tr("Between T10 and T12")
        case "T12": return tr("Inguinal ligament, midpoint")
        case "L1": return tr("Halfway between T12 and L2")
        case "L2": return tr("Anteromedial thigh, halfway between T12 and the medial femoral condyle")
        case "L3": return tr("Medial femoral condyle")
        case "L4": return tr("Medial malleolus")
        case "L5": return tr("Dorsum of the foot, 3rd metatarsophalangeal joint")
        case "S1": return tr("Lateral heel")
        case "S2": return tr("Popliteal fossa, midpoint")
        case "S3": return tr("Ischial tuberosity / infragluteal fold")
        case "S4-5": return tr("Perianal area, < 1 cm lateral to the mucocutaneous junction")
        default: return ""
        }
    }

    public enum AIS: String, Codable, Sendable, CaseIterable {
        case a = "A", b = "B", c = "C", d = "D", e = "E"
        public var meaning: String {
            switch self {
            case .a: return tr("Complete: no sensory or motor function in S4-5")
            case .b: return tr("Sensory incomplete: sensation but no motor function below the neurological level, including S4-5")
            case .c: return tr("Motor incomplete: less than half of key muscles below the NLI have grade ≥ 3")
            case .d: return tr("Motor incomplete: at least half of key muscles below the NLI have grade ≥ 3")
            case .e: return tr("Normal (only for a person with a previously documented SCI)")
            }
        }
    }

    public struct Result: Equatable, Sendable {
        public var sensoryLevel: [Side: String] = [:]
        public var motorLevel: [Side: String] = [:]
        public var nli: String?
        /// true = complete, false = incomplete, nil = ND.
        public var complete: Bool?
        public var ais: AIS?
        /// ZPP: a level, "ND" when an untested value could change it, missing = not applicable (NA).
        public var sensoryZPP: [Side: String] = [:]
        public var motorZPP: [Side: String] = [:]
        public var uems: [Side: Int] = [:]
        public var lems: [Side: Int] = [:]
        public var lightTouch: [Side: Int] = [:]
        public var pinPrick: [Side: Int] = [:]
    }
}

public struct ISNCSCIPayload: Codable, Sendable, Equatable {
    /// "R.C5" → 0–5 (missing = NT).
    public var motor: [String: Int] = [:]
    /// "R.C2" → 0–2 (missing = NT).
    public var lightTouch: [String: Int] = [:]
    public var pinPrick: [String: Int] = [:]
    /// Voluntary anal contraction (CAV), deep anal pressure (PAP).
    public var vac: Bool?
    public var dap: Bool?
    /// Non-key muscle function more than 3 levels below the motor level, per side ("R"/"L").
    public var nonKeyBelow: [String: Bool] = [:]
    public var notes = ""
    public init() {}

    public static func key(_ side: ISNCSCI.Side, _ level: String) -> String { "\(side.rawValue).\(level)" }

    public func m(_ side: ISNCSCI.Side, _ level: String) -> Int? { motor[Self.key(side, level)] }
    public func lt(_ side: ISNCSCI.Side, _ level: String) -> Int? { lightTouch[Self.key(side, level)] }
    public func pp(_ side: ISNCSCI.Side, _ level: String) -> Int? { pinPrick[Self.key(side, level)] }

    /// Quick fill: everything down to `level` normal (motor 5, sensation 2), on the given sides. Lower values are kept.
    public mutating func fillNormal(through level: String, sides: [ISNCSCI.Side] = ISNCSCI.Side.allCases) {
        let last = ISNCSCI.index(level)
        for side in sides {
            for d in ISNCSCI.dermatomes where ISNCSCI.index(d) <= last {
                lightTouch[Self.key(side, d)] = 2
                pinPrick[Self.key(side, d)] = 2
            }
            for k in ISNCSCI.keyMuscles where ISNCSCI.index(k) <= last {
                motor[Self.key(side, k)] = 5
            }
        }
    }
    /// Quick fill: every empty value below `level` set to absent (motor 0, sensation 0).
    public mutating func fillAbsent(below level: String, sides: [ISNCSCI.Side] = ISNCSCI.Side.allCases) {
        let first = ISNCSCI.index(level)
        for side in sides {
            for d in ISNCSCI.dermatomes where ISNCSCI.index(d) > first {
                if lightTouch[Self.key(side, d)] == nil { lightTouch[Self.key(side, d)] = 0 }
                if pinPrick[Self.key(side, d)] == nil { pinPrick[Self.key(side, d)] = 0 }
            }
            for k in ISNCSCI.keyMuscles where ISNCSCI.index(k) > first {
                if motor[Self.key(side, k)] == nil { motor[Self.key(side, k)] = 0 }
            }
        }
    }

    /// Values entered so far, out of `totalCount` (20 muscles, 112 sensory points, VAC, DAP).
    public var enteredCount: Int { motor.count + lightTouch.count + pinPrick.count + (vac == nil ? 0 : 1) + (dap == nil ? 0 : 1) }
    public static let totalCount = 2 * (ISNCSCI.keyMuscles.count + 2 * ISNCSCI.dermatomes.count) + 2

    // MARK: Step 1 – sensory level

    /// Most caudal dermatome intact (2) for both LT and PP, with all dermatomes above intact. nil = ND.
    public func sensoryLevel(_ side: ISNCSCI.Side) -> String? {
        var last = "C1"
        for d in ISNCSCI.dermatomes {
            guard let a = lt(side, d), let b = pp(side, d) else { return nil }
            if a < 2 || b < 2 { return last }
            last = d
        }
        return "INT"
    }

    // MARK: Step 2 – motor level

    /// Most caudal key muscle ≥ 3 with all key muscles above = 5. Where there is no myotome (C1–C4, T2–L1,
    /// S2–S5) the motor level follows the sensory level if testable motor function above is normal. nil = ND.
    public func motorLevel(_ side: ISNCSCI.Side) -> String? {
        guard let sl = sensoryLevel(side) else { return nil }
        let slIndex = sl == "INT" ? ISNCSCI.levels.count : ISNCSCI.index(sl)
        if slIndex < ISNCSCI.index("C4") { return sl }
        var candidate = "C4"
        for k in ISNCSCI.upperKeyMuscles {
            guard let g = m(side, k) else { return nil }
            if g < 3 { return candidate }
            candidate = k
            if g < 5 { return k }
        }
        // T1 normal: thoracic levels follow the sensory level.
        if slIndex < ISNCSCI.index("L1") { return slIndex <= ISNCSCI.index("T1") ? "T1" : sl }
        candidate = "L1"
        for k in ISNCSCI.lowerKeyMuscles {
            guard let g = m(side, k) else { return nil }
            if g < 3 { return candidate }
            candidate = k
            if g < 5 { return k }
        }
        if sl == "INT" { return "INT" }
        return slIndex <= ISNCSCI.index("S1") ? "S1" : sl
    }

    // MARK: Step 3 – NLI, step 4 – completeness, step 5 – AIS, step 6 – ZPP

    public var result: ISNCSCI.Result {
        var r = ISNCSCI.Result()
        for s in ISNCSCI.Side.allCases {
            r.sensoryLevel[s] = sensoryLevel(s)
            r.motorLevel[s] = motorLevel(s)
            let ue = ISNCSCI.upperKeyMuscles.map { m(s, $0) }
            if !ue.contains(where: { $0 == nil }) { r.uems[s] = ue.compactMap { $0 }.reduce(0, +) }
            let le = ISNCSCI.lowerKeyMuscles.map { m(s, $0) }
            if !le.contains(where: { $0 == nil }) { r.lems[s] = le.compactMap { $0 }.reduce(0, +) }
            let lts = ISNCSCI.dermatomes.map { lt(s, $0) }
            if !lts.contains(where: { $0 == nil }) { r.lightTouch[s] = lts.compactMap { $0 }.reduce(0, +) }
            let pps = ISNCSCI.dermatomes.map { pp(s, $0) }
            if !pps.contains(where: { $0 == nil }) { r.pinPrick[s] = pps.compactMap { $0 }.reduce(0, +) }
        }
        let four = [r.sensoryLevel[.right], r.sensoryLevel[.left], r.motorLevel[.right], r.motorLevel[.left]]
        if four.allSatisfy({ $0 != nil }) {
            let idx = four.compactMap { $0 }.map { $0 == "INT" ? ISNCSCI.levels.count : ISNCSCI.index($0) }
            let minI = idx.min()!
            r.nli = minI >= ISNCSCI.levels.count ? "INT" : ISNCSCI.levels[minI]
        }

        // Step 4: complete = no VAC, no DAP and S4-5 LT and PP = 0 on both sides.
        let sacral = ISNCSCI.Side.allCases.flatMap { [lt($0, "S4-5"), pp($0, "S4-5")] }
        let sacralSensation: Bool? = sacral.contains(where: { ($0 ?? 0) > 0 }) ? true
            : (sacral.contains(where: { $0 == nil }) ? nil : false)
        if vac == true || dap == true || sacralSensation == true {
            r.complete = false
        } else if vac == false && dap == false && sacralSensation == false {
            r.complete = true
        }

        r.ais = ais(r)

        // Step 6: ZPP only when sacral function is absent (motor: no VAC; sensory: no DAP and no S4-5 sensation).
        for s in ISNCSCI.Side.allCases {
            if vac != true {
                let motorKnown = vac == false ? r.motorLevel[s] : nil
                if motorKnown != "INT" {
                    r.motorZPP[s] = zpp(from: motorKnown, levels: ISNCSCI.keyMuscles) { [m(s, $0)] }
                }
            }
            let sideSacral = [lt(s, "S4-5"), pp(s, "S4-5")]
            if dap != true, !sideSacral.contains(where: { ($0 ?? 0) > 0 }) {
                let applicable = dap == false && !sideSacral.contains(where: { $0 == nil })
                r.sensoryZPP[s] = zpp(from: applicable ? r.sensoryLevel[s] : nil, levels: ISNCSCI.dermatomes) { [lt(s, $0), pp(s, $0)] }
            }
        }
        return r
    }

    /// Most caudal level with any function; "ND" if the starting level is unknown or a value further down was not tested.
    private func zpp(from level: String?, levels: [String], values: (String) -> [Int?]) -> String {
        guard let level else { return "ND" }
        let lowest = levels.filter { values($0).contains(where: { ($0 ?? 0) > 0 }) }.map(ISNCSCI.index).max() ?? 0
        let end = max(lowest, ISNCSCI.index(level))
        if levels.contains(where: { ISNCSCI.index($0) > end && values($0).contains(where: { $0 == nil }) }) { return "ND" }
        return ISNCSCI.levels[end]
    }

    private func ais(_ r: ISNCSCI.Result) -> ISNCSCI.AIS? {
        guard let complete = r.complete else { return nil }
        if complete { return .a }
        guard let nli = r.nli else { return nil }
        if nli == "INT" {
            // Everything normal: E (only meaningful at follow-up of a documented SCI).
            return vac == true ? .e : nil
        }
        // Motor incomplete: VAC, or sensory incomplete with motor function > 3 levels below the motor level on either side.
        var motorIncomplete = vac == true
        var unknown = false
        if !motorIncomplete {
            for s in ISNCSCI.Side.allCases {
                guard let ml = r.motorLevel[s] else { return nil }
                if ml == "INT" { continue }
                let limit = ISNCSCI.index(ml) + 3
                let below = ISNCSCI.keyMuscles.filter { ISNCSCI.index($0) > limit }
                if below.contains(where: { (m(s, $0) ?? 0) > 0 }) || nonKeyBelow[s.rawValue] == true {
                    motorIncomplete = true
                }
                // Untested muscles could change B into C.
                if below.contains(where: { m(s, $0) == nil }) { unknown = true }
            }
        }
        // So could an untested voluntary anal contraction.
        if !motorIncomplete { return unknown || vac == nil ? nil : .b }
        // C vs D: at least half of the key muscles below the single NLI with grade ≥ 3.
        let nliIndex = ISNCSCI.index(nli)
        var total = 0, strong = 0
        for s in ISNCSCI.Side.allCases {
            for k in ISNCSCI.keyMuscles where ISNCSCI.index(k) > nliIndex {
                guard let g = m(s, k) else { return nil }
                total += 1
                if g >= 3 { strong += 1 }
            }
        }
        if total == 0 { return .d }
        return strong * 2 >= total ? .d : .c
    }

    public var summary: String {
        let r = result
        let nli = r.nli ?? "ND"
        let ais = r.ais?.rawValue ?? "ND"
        return trf("ISNCSCI: NLI %@, AIS %@", nli, ais)
    }
}
