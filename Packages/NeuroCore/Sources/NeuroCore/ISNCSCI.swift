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

    public enum Score: String, Codable, CaseIterable, Sendable {
        case motor = "M", lightTouch = "LT", pinPrick = "PP"
        /// Normal value.
        public var top: Int { self == .motor ? 5 : 2 }
    }
    /// "*" = abnormal or untestable for a reason other than the SCI. The examiner decides how it is classified.
    public enum NonSCI: String, Codable, Sendable {
        /// Replaced by a normal score for classification (e.g. above the level of injury).
        case normal
        /// Any grade from the examined one up to just below normal is possible (e.g. on top of an SCI deficit).
        case notNormal
    }
    /// Results that can carry a "*".
    public enum Field: Hashable, Sendable {
        case sensoryLevel(Side), motorLevel(Side), nli, ais, sensoryZPP(Side), motorZPP(Side)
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
        /// Results that changed because of "*"-tagged scores: they are written with a "*" too.
        public var starred: Set<Field> = []

        /// As written on the worksheet: level, "ND" or "NA", with "*" when it depends on tagged scores.
        public func text(_ f: Field) -> String { raw(f) + (starred.contains(f) ? "*" : "") }
        func raw(_ f: Field) -> String {
            switch f {
            case .sensoryLevel(let s): return sensoryLevel[s] ?? "ND"
            case .motorLevel(let s): return motorLevel[s] ?? "ND"
            case .nli: return nli ?? "ND"
            case .ais: return ais?.rawValue ?? "ND"
            case .sensoryZPP(let s): return sensoryZPP[s] ?? "NA"
            case .motorZPP(let s): return motorZPP[s] ?? "NA"
            }
        }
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
    /// "*" tags, "M.R.C5" / "LT.R.C5" / "PP.R.C5". The examined value stays in `motor`, `lightTouch`, `pinPrick`.
    public var nonSCI: [String: ISNCSCI.NonSCI] = [:]
    public var notes = ""
    public init() {}

    private enum CodingKeys: String, CodingKey { case motor, lightTouch, pinPrick, vac, dap, nonKeyLevel, nonSCI, notes }
    /// Tolerant decoding: records saved by earlier builds still open.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        motor = try c.decodeIfPresent([String: Int].self, forKey: .motor) ?? [:]
        lightTouch = try c.decodeIfPresent([String: Int].self, forKey: .lightTouch) ?? [:]
        pinPrick = try c.decodeIfPresent([String: Int].self, forKey: .pinPrick) ?? [:]
        vac = try c.decodeIfPresent(Bool.self, forKey: .vac)
        dap = try c.decodeIfPresent(Bool.self, forKey: .dap)
        nonKeyLevel = try c.decodeIfPresent([String: String].self, forKey: .nonKeyLevel) ?? [:]
        nonSCI = try c.decodeIfPresent([String: ISNCSCI.NonSCI].self, forKey: .nonSCI) ?? [:]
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

    // MARK: Values and "*" tags

    public func value(_ score: ISNCSCI.Score, _ side: ISNCSCI.Side, _ level: String) -> Int? {
        switch score {
        case .motor: return m(side, level)
        case .lightTouch: return lt(side, level)
        case .pinPrick: return pp(side, level)
        }
    }
    public static func tagKey(_ score: ISNCSCI.Score, _ side: ISNCSCI.Side, _ level: String) -> String { "\(score.rawValue).\(key(side, level))" }

    /// Only abnormal or untested scores can carry a tag (0*–4*, 0*, 1*, NT*); a normal score never does.
    public func tag(_ score: ISNCSCI.Score, _ side: ISNCSCI.Side, _ level: String) -> ISNCSCI.NonSCI? {
        guard value(score, side, level) != score.top else { return nil }
        return nonSCI[Self.tagKey(score, side, level)]
    }
    public mutating func setTag(_ tag: ISNCSCI.NonSCI?, _ score: ISNCSCI.Score, _ side: ISNCSCI.Side, _ level: String) {
        nonSCI[Self.tagKey(score, side, level)] = value(score, side, level) == score.top ? nil : tag
    }
    /// Sets a score; a normal score drops the tag.
    public mutating func set(_ v: Int?, _ score: ISNCSCI.Score, _ side: ISNCSCI.Side, _ level: String) {
        let k = Self.key(side, level)
        switch score {
        case .motor: motor[k] = v
        case .lightTouch: lightTouch[k] = v
        case .pinPrick: pinPrick[k] = v
        }
        if v == score.top { nonSCI[Self.tagKey(score, side, level)] = nil }
    }

    public struct TaggedScore: Identifiable, Equatable, Sendable {
        public let score: ISNCSCI.Score, side: ISNCSCI.Side, level: String, value: Int?, tag: ISNCSCI.NonSCI
        public var id: String { ISNCSCIPayload.tagKey(score, side, level) }
    }
    /// All tagged scores, right side first, rostral to caudal.
    public var taggedScores: [TaggedScore] {
        guard !nonSCI.isEmpty else { return [] }
        return ISNCSCI.Side.allCases.flatMap { s in
            ISNCSCI.dermatomes.flatMap { l in
                ISNCSCI.Score.allCases.compactMap { c in
                    tag(c, s, l).map { TaggedScore(score: c, side: s, level: l, value: value(c, s, l), tag: $0) }
                }
            }
        }
    }

    /// Quick fill: everything down to `level` normal (motor 5, sensation 2), on the given sides. Lower values and
    /// "*"-tagged scores are kept.
    public mutating func fillNormal(through level: String, sides: [ISNCSCI.Side] = ISNCSCI.Side.allCases) {
        let last = ISNCSCI.index(level)
        for side in sides {
            for d in ISNCSCI.dermatomes where ISNCSCI.index(d) <= last {
                if tag(.lightTouch, side, d) == nil { set(2, .lightTouch, side, d) }
                if tag(.pinPrick, side, d) == nil { set(2, .pinPrick, side, d) }
            }
            for k in ISNCSCI.keyMuscles where ISNCSCI.index(k) <= last {
                if tag(.motor, side, k) == nil { set(5, .motor, side, k) }
            }
        }
    }
    /// Quick fill: every empty value below `level` set to absent (motor 0, sensation 0). NT* is kept.
    public mutating func fillAbsent(below level: String, sides: [ISNCSCI.Side] = ISNCSCI.Side.allCases) {
        let first = ISNCSCI.index(level)
        for side in sides {
            for d in ISNCSCI.dermatomes where ISNCSCI.index(d) > first {
                if lt(side, d) == nil, tag(.lightTouch, side, d) == nil { lightTouch[Self.key(side, d)] = 0 }
                if pp(side, d) == nil, tag(.pinPrick, side, d) == nil { pinPrick[Self.key(side, d)] = 0 }
            }
            for k in ISNCSCI.keyMuscles where ISNCSCI.index(k) > first {
                if m(side, k) == nil, tag(.motor, side, k) == nil { motor[Self.key(side, k)] = 0 }
            }
        }
    }

    /// Values entered so far, out of `totalCount` (20 muscles, 112 sensory points, VAC, DAP).
    public var enteredCount: Int { motor.count + lightTouch.count + pinPrick.count + (vac == nil ? 0 : 1) + (dap == nil ? 0 : 1) }
    public static let totalCount = 2 * (ISNCSCI.keyMuscles.count + 2 * ISNCSCI.dermatomes.count) + 2

    // MARK: Uncertain values (NT and "*")

    /// Copy with every score at its lowest or highest possible value for classification. Untested: 0 … normal.
    /// Tagged "*": normal, or (not normal) from the examined grade to just below normal. Sensory and motor levels and the
    /// NLI only move caudally when scores rise, so if both copies give the same answer, the answer is certain.
    /// Validated against the Rick Hansen Institute ISNCSCI test cases (see docs/CLINICAL_LOGIC.md).
    private func extreme(high: Bool) -> ISNCSCIPayload {
        var q = self
        q.nonSCI = [:]
        func bound(_ c: ISNCSCI.Score, _ s: ISNCSCI.Side, _ l: String) -> Int {
            let v = value(c, s, l)
            switch tag(c, s, l) {
            case .normal: return c.top
            case .notNormal: return high ? c.top - 1 : v ?? 0
            case nil: return v ?? (high ? c.top : 0)
            }
        }
        for s in ISNCSCI.Side.allCases {
            for d in ISNCSCI.dermatomes {
                q.lightTouch[Self.key(s, d)] = bound(.lightTouch, s, d)
                q.pinPrick[Self.key(s, d)] = bound(.pinPrick, s, d)
            }
            for k in ISNCSCI.keyMuscles { q.motor[Self.key(s, k)] = bound(.motor, s, k) }
        }
        return q
    }

    /// The two copies, so that they are made only once per result.
    private struct Range {
        let lo, hi: ISNCSCIPayload
        func sensory(_ s: ISNCSCI.Side) -> (lo: String, hi: String) { (lo.directSensoryLevel(s), hi.directSensoryLevel(s)) }
        func motor(_ s: ISNCSCI.Side) -> (lo: String, hi: String) { (lo.directMotorLevel(s), hi.directMotorLevel(s)) }
        var nli: (lo: String, hi: String) { (lo.directNLI(), hi.directNLI()) }
        static func certain(_ b: (lo: String, hi: String)) -> String? { b.lo == b.hi ? b.lo : nil }
    }
    private var range: Range { Range(lo: extreme(high: false), hi: extreme(high: true)) }

    // MARK: Step 1 – sensory level

    /// Most caudal dermatome intact (2) for both LT and PP, with all dermatomes above intact. nil = ND.
    public func sensoryLevel(_ side: ISNCSCI.Side) -> String? { Range.certain(range.sensory(side)) }

    /// The direct functions work on complete copies (see `extreme`): every score is present.
    private func directSensoryLevel(_ side: ISNCSCI.Side) -> String {
        var last = "C1"
        for d in ISNCSCI.dermatomes {
            if (lt(side, d) ?? 0) < 2 || (pp(side, d) ?? 0) < 2 { return last }
            last = d
        }
        return "INT"
    }

    // MARK: Step 2 – motor level

    /// Most caudal key muscle ≥ 3 with all key muscles above = 5. Where there is no myotome (C1–C4, T2–L1,
    /// S2–S5) the motor level follows the sensory level if testable motor function above is normal. nil = ND.
    public func motorLevel(_ side: ISNCSCI.Side) -> String? { Range.certain(range.motor(side)) }

    private func directMotorLevel(_ side: ISNCSCI.Side) -> String {
        let sl = directSensoryLevel(side)
        let slIndex = ISNCSCI.rank(sl)
        if slIndex < ISNCSCI.index("C4") { return sl }
        var candidate = "C4"
        for k in ISNCSCI.upperKeyMuscles {
            let g = m(side, k) ?? 0
            if g < 3 { return candidate }
            candidate = k
            if g < 5 { return k }
        }
        // T1 normal: thoracic levels follow the sensory level.
        if slIndex < ISNCSCI.index("L1") { return slIndex <= ISNCSCI.index("T1") ? "T1" : sl }
        candidate = "L1"
        for k in ISNCSCI.lowerKeyMuscles {
            let g = m(side, k) ?? 0
            if g < 3 { return candidate }
            candidate = k
            if g < 5 { return k }
        }
        if sl == "INT" { return "INT" }
        return slIndex <= ISNCSCI.index("S1") ? "S1" : sl
    }

    // MARK: Step 3 – NLI

    private func directNLI() -> String {
        let r = ISNCSCI.Side.allCases.flatMap { [ISNCSCI.rank(directSensoryLevel($0)), ISNCSCI.rank(directMotorLevel($0))] }.min()!
        return r >= ISNCSCI.levels.count ? "INT" : ISNCSCI.levels[r]
    }

    // MARK: Steps 4–6 – completeness, AIS, ZPP

    public var result: ISNCSCI.Result {
        var r = classified
        guard !taggedScores.isEmpty else { return r }
        // A result gets a "*" when the tagged scores changed it compared with the examined scores.
        var examined = self
        examined.nonSCI = [:]
        let e = examined.classified
        let sides = ISNCSCI.Side.allCases
        let fields: [ISNCSCI.Field] = [.nli, .ais] + sides.flatMap { [.sensoryLevel($0), .motorLevel($0), .sensoryZPP($0), .motorZPP($0)] }
        r.starred = Set(fields.filter { r.raw($0) != e.raw($0) })
        if sides.contains(where: { r.starred.contains(.sensoryLevel($0)) || r.starred.contains(.motorLevel($0)) }) { r.starred.insert(.nli) }
        return r
    }

    private var classified: ISNCSCI.Result {
        var r = ISNCSCI.Result()
        let range = self.range, lo = range.lo, hi = range.hi
        for s in ISNCSCI.Side.allCases {
            r.sensoryLevel[s] = Range.certain(range.sensory(s))
            r.motorLevel[s] = Range.certain(range.motor(s))
            // Sum scores always use the examined scores, also when tagged "*".
            let ue = ISNCSCI.upperKeyMuscles.map { m(s, $0) }
            if !ue.contains(where: { $0 == nil }) { r.uems[s] = ue.compactMap { $0 }.reduce(0, +) }
            let le = ISNCSCI.lowerKeyMuscles.map { m(s, $0) }
            if !le.contains(where: { $0 == nil }) { r.lems[s] = le.compactMap { $0 }.reduce(0, +) }
            let lts = ISNCSCI.dermatomes.map { lt(s, $0) }
            if !lts.contains(where: { $0 == nil }) { r.lightTouch[s] = lts.compactMap { $0 }.reduce(0, +) }
            let pps = ISNCSCI.dermatomes.map { pp(s, $0) }
            if !pps.contains(where: { $0 == nil }) { r.pinPrick[s] = pps.compactMap { $0 }.reduce(0, +) }
        }
        r.nli = Range.certain(range.nli)

        // Step 4: complete = no VAC, no DAP and S4-5 LT and PP = 0 on both sides.
        func sacral(_ p: ISNCSCIPayload, _ s: ISNCSCI.Side) -> Bool { (p.lt(s, "S4-5") ?? 0) > 0 || (p.pp(s, "S4-5") ?? 0) > 0 }
        let sacralSensation: Bool? = ISNCSCI.Side.allCases.contains { sacral(lo, $0) } ? true
            : (ISNCSCI.Side.allCases.contains { sacral(hi, $0) } ? nil : false)
        if vac == true || dap == true || sacralSensation == true {
            r.complete = false
        } else if vac == false && dap == false && sacralSensation == false {
            r.complete = true
        }

        r.ais = ais(complete: r.complete, range)

        // Step 6: ZPP only when sacral function is absent (motor: no VAC; sensory: no DAP and no S4-5 sensation).
        for s in ISNCSCI.Side.allCases {
            if vac != true {
                let b = vac == false ? range.motor(s) : nil
                if b?.lo != "INT" {
                    // A non-key muscle is the motor ZPP only when it determines AIS C, so never in a complete injury
                    // (Kirshblum 2021, case 4).
                    var extra: Int?
                    if r.complete == false, let nk = nonKeyIndex(s), let b, nk > ISNCSCI.rank(b.hi) + 3 { extra = nk }
                    r.motorZPP[s] = zpp(b, levels: ISNCSCI.keyMuscles, extra: extra,
                                         certain: { (lo.m(s, $0) ?? 0) > 0 }, possible: { (hi.m(s, $0) ?? 0) > 0 })
                }
            }
            if dap != true, !sacral(lo, s) {
                let b = dap == false && !sacral(hi, s) ? range.sensory(s) : nil
                r.sensoryZPP[s] = zpp(b, levels: ISNCSCI.dermatomes, extra: nil,
                                      certain: { (lo.lt(s, $0) ?? 0) > 0 || (lo.pp(s, $0) ?? 0) > 0 },
                                      possible: { (hi.lt(s, $0) ?? 0) > 0 || (hi.pp(s, $0) ?? 0) > 0 })
            }
        }
        return r
    }

    /// Most caudal level with any function, not above the (motor or sensory) level.
    /// "ND" if the level is unknown and could be below that function, or if an uncertain score further down could have function.
    private func zpp(_ b: (lo: String, hi: String)?, levels: [String], extra: Int?,
                     certain: (String) -> Bool, possible: (String) -> Bool) -> String {
        guard let b else { return "ND" }
        var lowest = levels.filter(certain).map(ISNCSCI.index).max() ?? 0
        if let extra { lowest = max(lowest, extra) }
        let hi = ISNCSCI.rank(b.hi)
        if b.lo != b.hi && lowest < hi { return "ND" }
        let end = max(lowest, hi)
        if levels.contains(where: { ISNCSCI.index($0) > end && possible($0) }) { return "ND" }
        return ISNCSCI.levels[end]
    }

    private func ais(complete: Bool?, _ range: Range) -> ISNCSCI.AIS? {
        guard let complete else { return nil }
        if complete { return .a }
        let nli = range.nli
        if nli.lo == "INT" && nli.hi == "INT" { return vac == true ? .e : nil }
        if nli.hi == "INT" { return nil }

        // Motor incomplete: VAC, or motor function (key or non-key) more than 3 levels below the motor level on either side.
        if vac != true {
            var definite = false, possible = false
            for s in ISNCSCI.Side.allCases {
                let ml = range.motor(s)
                let lo = ISNCSCI.rank(ml.lo) + 3, hi = ISNCSCI.rank(ml.hi) + 3
                for k in ISNCSCI.keyMuscles {
                    let i = ISNCSCI.index(k)
                    if i > hi && (range.lo.m(s, k) ?? 0) > 0 { definite = true }
                    if i > lo && (range.hi.m(s, k) ?? 0) > 0 { possible = true }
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
                    if (range.lo.m(s, k) ?? 0) >= 3 { low += 1 }
                    if (range.hi.m(s, k) ?? 0) >= 3 { high += 1 }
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
        return trf("ISNCSCI: NLI %@, AIS %@", r.text(.nli), r.text(.ais))
    }
}
