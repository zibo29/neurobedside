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
    /// Like `index`, with "INT" (intact) below S4-5.
    public static func rank(_ level: String) -> Int { level == "INT" ? levels.count : index(level) }
    /// Levels where a non-key muscle can be recorded (worksheet box "lowest non-key muscle with motor function").
    public static let nonKeyLevels: [String] = Array(levels[ISNCSCI.index("C5")...ISNCSCI.index("S1")])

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
    /// Lowest non-key muscle with motor function, per side ("R"/"L"): a level, or "none". Missing = not assessed.
    /// Used for AIS B vs C, and for the motor ZPP when it determines AIS C (ISNCSCI 2019).
    public var nonKeyLevel: [String: String] = [:]
    public var notes = ""
    public init() {}

    private enum CodingKeys: String, CodingKey { case motor, lightTouch, pinPrick, vac, dap, nonKeyLevel, notes }
    /// Tolerant decoding: records saved by earlier builds still open.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        motor = try c.decodeIfPresent([String: Int].self, forKey: .motor) ?? [:]
        lightTouch = try c.decodeIfPresent([String: Int].self, forKey: .lightTouch) ?? [:]
        pinPrick = try c.decodeIfPresent([String: Int].self, forKey: .pinPrick) ?? [:]
        vac = try c.decodeIfPresent(Bool.self, forKey: .vac)
        dap = try c.decodeIfPresent(Bool.self, forKey: .dap)
        nonKeyLevel = try c.decodeIfPresent([String: String].self, forKey: .nonKeyLevel) ?? [:]
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
    }

    /// Lowest non-key muscle level with function on a side, as an index (nil = none or not assessed).
    private func nonKeyIndex(_ side: ISNCSCI.Side) -> Int? {
        guard let l = nonKeyLevel[side.rawValue], l != "none", ISNCSCI.levels.contains(l) else { return nil }
        return ISNCSCI.index(l)
    }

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

    // MARK: Not-tested values (NT)

    /// Copy with every NT value filled: normal (motor 5, sensation 2) or absent (0). Sensory and motor levels and the NLI
    /// only move caudally when values rise, so if both fillings give the same answer, the answer is certain despite NT.
    /// Validated against the Rick Hansen Institute ISNCSCI test cases (see docs/CLINICAL_LOGIC.md).
    public func filled(normal: Bool) -> ISNCSCIPayload {
        var q = self
        for side in ISNCSCI.Side.allCases {
            for d in ISNCSCI.dermatomes {
                let k = Self.key(side, d)
                if q.lightTouch[k] == nil { q.lightTouch[k] = normal ? 2 : 0 }
                if q.pinPrick[k] == nil { q.pinPrick[k] = normal ? 2 : 0 }
            }
            for m in ISNCSCI.keyMuscles where q.motor[Self.key(side, m)] == nil {
                q.motor[Self.key(side, m)] = normal ? 5 : 0
            }
        }
        return q
    }

    /// (most rostral, most caudal) possible value; equal when certain.
    private func bounds(_ side: ISNCSCI.Side, _ f: (ISNCSCIPayload, ISNCSCI.Side) -> String?) -> (lo: String, hi: String)? {
        if let v = f(self, side) { return (v, v) }
        guard let lo = f(filled(normal: false), side), let hi = f(filled(normal: true), side) else { return nil }
        return (lo, hi)
    }

    // MARK: Step 1 – sensory level

    /// Most caudal dermatome intact (2) for both LT and PP, with all dermatomes above intact. nil = ND.
    public func sensoryLevel(_ side: ISNCSCI.Side) -> String? {
        guard let b = bounds(side, { $0.directSensoryLevel($1) }), b.lo == b.hi else { return nil }
        return b.lo
    }

    private func directSensoryLevel(_ side: ISNCSCI.Side) -> String? {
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
        guard let b = bounds(side, { $0.directMotorLevel($1) }), b.lo == b.hi else { return nil }
        return b.lo
    }

    private func directMotorLevel(_ side: ISNCSCI.Side) -> String? {
        guard let sl = directSensoryLevel(side) else { return nil }
        let slIndex = ISNCSCI.rank(sl)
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

    // MARK: Step 3 – NLI

    private func directNLI() -> String? {
        var ranks: [Int] = []
        for s in ISNCSCI.Side.allCases {
            guard let sl = directSensoryLevel(s), let ml = directMotorLevel(s) else { return nil }
            ranks += [ISNCSCI.rank(sl), ISNCSCI.rank(ml)]
        }
        let r = ranks.min()!
        return r >= ISNCSCI.levels.count ? "INT" : ISNCSCI.levels[r]
    }

    private var nliBounds: (lo: String, hi: String)? {
        if let v = directNLI() { return (v, v) }
        guard let lo = filled(normal: false).directNLI(), let hi = filled(normal: true).directNLI() else { return nil }
        return (lo, hi)
    }

    // MARK: Steps 4–6 – completeness, AIS, ZPP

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
        if let b = nliBounds, b.lo == b.hi { r.nli = b.lo }

        // Step 4: complete = no VAC, no DAP and S4-5 LT and PP = 0 on both sides.
        let sacral = ISNCSCI.Side.allCases.flatMap { [lt($0, "S4-5"), pp($0, "S4-5")] }
        let sacralSensation: Bool? = sacral.contains(where: { ($0 ?? 0) > 0 }) ? true
            : (sacral.contains(where: { $0 == nil }) ? nil : false)
        if vac == true || dap == true || sacralSensation == true {
            r.complete = false
        } else if vac == false && dap == false && sacralSensation == false {
            r.complete = true
        }

        r.ais = ais(complete: r.complete)

        // Step 6: ZPP only when sacral function is absent (motor: no VAC; sensory: no DAP and no S4-5 sensation).
        for s in ISNCSCI.Side.allCases {
            if vac != true {
                let b = vac == false ? bounds(s, { $0.directMotorLevel($1) }) : nil
                if b?.lo != "INT" {
                    // A non-key muscle is the motor ZPP only when it determines AIS C, so never in a complete injury
                    // (Kirshblum 2021, case 4).
                    var extra: Int?
                    if r.complete == false, let nk = nonKeyIndex(s), let b, nk > ISNCSCI.rank(b.hi) + 3 { extra = nk }
                    r.motorZPP[s] = zpp(b, levels: ISNCSCI.keyMuscles, extra: extra) { [m(s, $0)] }
                }
            }
            let sideSacral = [lt(s, "S4-5"), pp(s, "S4-5")]
            if dap != true, !sideSacral.contains(where: { ($0 ?? 0) > 0 }) {
                let applicable = dap == false && !sideSacral.contains(where: { $0 == nil })
                let b = applicable ? bounds(s, { $0.directSensoryLevel($1) }) : nil
                r.sensoryZPP[s] = zpp(b, levels: ISNCSCI.dermatomes, extra: nil) { [lt(s, $0), pp(s, $0)] }
            }
        }
        return r
    }

    /// Most caudal level with any function, not above the (motor or sensory) level.
    /// "ND" if the level is unknown and could be below that function, or if a value further down was not tested.
    private func zpp(_ b: (lo: String, hi: String)?, levels: [String], extra: Int?, values: (String) -> [Int?]) -> String {
        guard let b else { return "ND" }
        var lowest = levels.filter { values($0).contains(where: { ($0 ?? 0) > 0 }) }.map(ISNCSCI.index).max() ?? 0
        if let extra { lowest = max(lowest, extra) }
        let hi = ISNCSCI.rank(b.hi)
        if b.lo != b.hi && lowest < hi { return "ND" }
        let end = max(lowest, hi)
        if levels.contains(where: { ISNCSCI.index($0) > end && values($0).contains(where: { $0 == nil }) }) { return "ND" }
        return ISNCSCI.levels[end]
    }

    private func ais(complete: Bool?) -> ISNCSCI.AIS? {
        guard let complete else { return nil }
        if complete { return .a }
        guard let nli = nliBounds else { return nil }
        if nli.lo == "INT" && nli.hi == "INT" { return vac == true ? .e : nil }
        if nli.hi == "INT" { return nil }

        // Motor incomplete: VAC, or motor function (key or non-key) more than 3 levels below the motor level on either side.
        if vac != true {
            var definite = false, possible = false
            for s in ISNCSCI.Side.allCases {
                guard let ml = bounds(s, { $0.directMotorLevel($1) }) else { return nil }
                let lo = ISNCSCI.rank(ml.lo) + 3, hi = ISNCSCI.rank(ml.hi) + 3
                for k in ISNCSCI.keyMuscles {
                    let g = m(s, k), i = ISNCSCI.index(k)
                    if i > hi && (g ?? 0) > 0 { definite = true }
                    if i > lo && (g == nil || g! > 0) { possible = true }
                }
                if let nk = nonKeyIndex(s) {
                    if nk > hi { definite = true }
                    if nk > lo { possible = true }
                }
            }
            if !definite {
                // An untested VAC or key muscle could still turn B into C or D.
                return (!possible && vac == false) ? .b : nil
            }
        }

        // C vs D: at least half of the key muscles below the single NLI with grade ≥ 3 (every possible NLI must agree).
        var grades = Set<ISNCSCI.AIS>()
        for n in ISNCSCI.rank(nli.lo)...ISNCSCI.rank(nli.hi) {
            var total = 0, low = 0, high = 0
            for s in ISNCSCI.Side.allCases {
                for k in ISNCSCI.keyMuscles where ISNCSCI.index(k) > n {
                    total += 1
                    if let g = m(s, k) {
                        if g >= 3 { low += 1; high += 1 }
                    } else {
                        high += 1
                    }
                }
            }
            if total == 0 { grades.insert(.d); continue }
            grades.insert(low * 2 >= total ? .d : .c)
            grades.insert(high * 2 >= total ? .d : .c)
        }
        return grades.count == 1 ? grades.first : nil
    }

    public var summary: String {
        let r = result
        let nli = r.nli ?? "ND"
        let ais = r.ais?.rawValue ?? "ND"
        return trf("ISNCSCI: NLI %@, AIS %@", nli, ais)
    }
}
