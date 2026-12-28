import Foundation

// MARK: - Blood pressure in acute ischaemic stroke

/// Blood pressure limits in the first 24 h (72 h without reperfusion) of acute ischaemic stroke, by treatment.
/// Sources: ESO 2025 update (Sandset 2026) and AHA/ASA 2026 (Prabhakaran 2026). See docs/CLINICAL_LOGIC.md.
public enum StrokeBP {
    public enum Thrombolysis: String, Codable, CaseIterable, Sendable, Identifiable {
        case no, planned, given
        public var id: String { rawValue }
        public var title: String {
            switch self {
            case .no: return tr("Not done")
            case .planned: return tr("About to start")
            case .given: return tr("Done")
            }
        }
    }

    public enum Thrombectomy: String, Codable, CaseIterable, Sendable, Identifiable {
        case no, planned, done
        public var id: String { rawValue }
        public var title: String {
            switch self {
            case .no: return tr("Not done")
            case .planned: return tr("Planned / ongoing")
            case .done: return tr("Done")
            }
        }
    }

    /// Final reperfusion grade (modified TICI, with 2c).
    public enum TICI: String, Codable, CaseIterable, Sendable, Identifiable {
        case t0 = "0", t1 = "1", t2a = "2a", t2b = "2b", t2c = "2c", t3 = "3"
        public var id: String { rawValue }
        /// 2b or better, the definition used by the guidelines.
        public var isSuccessful: Bool { [.t2b, .t2c, .t3].contains(self) }
        public var detail: String {
            switch self {
            case .t0: return tr("No perfusion")
            case .t1: return tr("Minimal flow past the occlusion")
            case .t2a: return tr("Less than half of the territory reperfused")
            case .t2b: return tr("Half or more of the territory reperfused")
            case .t2c: return tr("Near-complete: only slow flow or small distal emboli")
            case .t3: return tr("Complete reperfusion")
            }
        }
    }

    public enum Scenario: String, Codable, CaseIterable, Sendable {
        case noReperfusion, beforeThrombolysis, afterThrombolysis, duringThrombectomy, reperfused, notReperfused

        public var title: String {
            switch self {
            case .noReperfusion: return tr("No reperfusion treatment")
            case .beforeThrombolysis: return tr("Before thrombolysis")
            case .afterThrombolysis: return tr("After thrombolysis")
            case .duringThrombectomy: return tr("Before and during thrombectomy")
            case .reperfused: return tr("After thrombectomy, vessel reopened (TICI 2b–3)")
            case .notReperfused: return tr("After thrombectomy, incomplete reperfusion (TICI 0–2a)")
            }
        }
        /// Limits: the pressure must stay BELOW both values.
        public var limit: (sbp: Int, dbp: Int) {
            switch self {
            case .noReperfusion: return (220, 120)
            case .beforeThrombolysis: return (185, 110)
            case .afterThrombolysis, .duringThrombectomy, .reperfused, .notReperfused: return (180, 105)
            }
        }
        /// Do not use drugs to bring the systolic pressure below this value.
        public var doNotLowerBelow: Int? {
            switch self {
            case .afterThrombolysis, .reperfused: return 140
            default: return nil
            }
        }
        public var period: String {
            switch self {
            case .noReperfusion: return tr("First 48–72 h")
            case .beforeThrombolysis: return tr("Until the bolus")
            case .afterThrombolysis: return tr("For 24 h after thrombolysis")
            case .duringThrombectomy: return tr("Until the end of the procedure")
            case .reperfused, .notReperfused: return tr("For 24 h after thrombectomy")
            }
        }
        public var notes: [String] {
            switch self {
            case .noReperfusion:
                return [tr("Permissive hypertension: below this limit, starting blood pressure drugs brings no benefit."),
                        tr("Above 220/120 the benefit of treatment is uncertain; if you treat, lower the systolic pressure by less than 15% in 24 h."),
                        tr("Treat early if another condition requires it: acute coronary syndrome, acute heart failure, aortic dissection, pre-eclampsia.")]
            case .beforeThrombolysis:
                return [tr("Lower the pressure below this limit before giving the bolus, then keep it < 180/105 mmHg for 24 h.")]
            case .afterThrombolysis:
                return [tr("Lowering the systolic pressure below 140 mmHg brings no benefit.")]
            case .duringThrombectomy:
                return [tr("AHA/ASA 2026 accepts up to 185/110 mmHg before the procedure. Avoid drops in pressure.")]
            case .reperfused:
                return [tr("Lowering the systolic pressure below 140 mmHg worsens the outcome (AHA/ASA 2026: harmful for 72 h).")]
            case .notReperfused:
                return [tr("No trial gives a specific target after incomplete reperfusion: avoid drops in pressure and set the lower limit with the stroke team.")]
            }
        }
    }

    public enum Verdict: Equatable, Sendable {
        case withinLimit, aboveLimit
        /// Within the limit but systolic below the value under which drugs should not push it.
        case lowSystolic
        /// Systolic below 140 around a thrombectomy, below the range suggested during the procedure.
        case lowForThrombectomy
        /// Systolic below 120: unusual in acute stroke, look for a cause.
        case low
        case hypotension

        /// The pressure itself needs attention, whatever the treatment.
        public var needsCorrection: Bool { [.lowForThrombectomy, .low, .hypotension].contains(self) }
    }

    /// Usual bedside definition of hypotension. No stroke guideline gives a number (docs/CLINICAL_LOGIC.md).
    public static let hypotensionSBP = 90.0
    public static let hypotensionMAP = 65.0
    /// Alert threshold chosen for the app.
    public static let lowSBP = 120.0
    /// Lower end of the range suggested during thrombectomy (Talke 2014).
    public static let thrombectomySBP = 140.0

    /// What to do when the pressure is low, in order.
    public static func lowPressureSteps(_ scenario: Scenario) -> [String] {
        var s = [
            tr("Stop blood pressure drugs and reduce sedation if possible."),
            tr("Look for the cause: hypovolaemia, bleeding, arrhythmia, myocardial infarction, aortic dissection, sepsis, drugs."),
            tr("Isotonic crystalloids if the patient may be hypovolaemic; lay the patient flat if the airway allows it."),
            tr("Pressure still low: vasopressor, with continuous pressure monitoring. In severe hypotension start it straight away.")
        ]
        switch scenario {
        case .beforeThrombolysis: s.append(tr("Before the bolus, rule out aortic dissection and bleeding."))
        case .afterThrombolysis: s.append(tr("After thrombolysis, look for bleeding first."))
        case .duringThrombectomy: s.append(tr("During thrombectomy, keep the systolic pressure between 140 and 180 mmHg and avoid drops."))
        case .reperfused: s.append(tr("Vessel reopened: restore a normal pressure, without inducing hypertension."))
        case .noReperfusion, .notReperfused: s.append(tr("Neurological worsening with a low pressure: suspect a haemodynamic cause and call the stroke team."))
        }
        return s
    }
}

public struct StrokeBPPayload: Codable, Sendable, Equatable {
    public var thrombolysis: StrokeBP.Thrombolysis?
    public var thrombectomy: StrokeBP.Thrombectomy?
    public var tici: StrokeBP.TICI?
    public var sbp: Double?
    public var dbp: Double?
    public var notes = ""
    public init() {}

    /// nil until both treatments (and the TICI grade after a thrombectomy) are answered.
    public var scenario: StrokeBP.Scenario? {
        guard let thrombolysis, let thrombectomy else { return nil }
        switch thrombectomy {
        case .done:
            guard let tici else { return nil }
            return tici.isSuccessful ? .reperfused : .notReperfused
        case .planned:
            return thrombolysis == .planned ? .beforeThrombolysis : .duringThrombectomy
        case .no:
            switch thrombolysis {
            case .no: return .noReperfusion
            case .planned: return .beforeThrombolysis
            case .given: return .afterThrombolysis
            }
        }
    }

    /// Outside any pressure seen in practice: typing error.
    public var isImplausible: Bool {
        !(40...300).contains(sbp ?? 120) || !(20...200).contains(dbp ?? 80)
    }

    /// (SBP + 2 × DBP) / 3
    public var meanPressure: Double? {
        guard !isImplausible, let sbp, let dbp, sbp > dbp else { return nil }
        return (sbp + 2 * dbp) / 3
    }

    public var verdict: StrokeBP.Verdict? {
        guard !isImplausible, let scenario, let sbp else { return nil }
        guard let dbp else { return sbp < StrokeBP.hypotensionSBP ? .hypotension : nil }
        guard sbp > dbp, let meanPressure else { return nil }
        if sbp < StrokeBP.hypotensionSBP || meanPressure < StrokeBP.hypotensionMAP { return .hypotension }
        if sbp >= Double(scenario.limit.sbp) || dbp >= Double(scenario.limit.dbp) { return .aboveLimit }
        if sbp < StrokeBP.lowSBP { return .low }
        if scenario == .duringThrombectomy, sbp < StrokeBP.thrombectomySBP { return .lowForThrombectomy }
        if let floor = scenario.doNotLowerBelow, sbp < Double(floor) { return .lowSystolic }
        return .withinLimit
    }

    public var summary: String {
        guard let scenario else { return tr("Stroke blood pressure: incomplete") }
        var s = trf("%@: BP < %d/%d mmHg", scenario.title, scenario.limit.sbp, scenario.limit.dbp)
        if let tici, thrombectomy == .done { s += " · TICI \(tici.rawValue)" }
        if !isImplausible, let sbp, let dbp { s += trf(" · measured %d/%d", Int(sbp), Int(dbp)) }
        if verdict == .hypotension { s += " · " + tr("hypotension") }
        return s
    }
}

public enum StrokeReferences {
    public static let sandset2026 = Reference(
        id: "sandset2026",
        citation: "Sandset EC, Palaiodimou L, Jahr SH, et al. 2025 update to European Stroke Organisation (ESO) guideline on blood pressure management in acute ischaemic stroke and intracerebral haemorrhage. Eur Stroke J. 2026;11(5):aakag004.",
        doi: "10.1093/esj/aakag004",
        status: .verified,
        note: "PubMed 42095756. Abstract: < 185/110 before the bolus; < 180/105 during and for 24 h after thrombolysis and/or thrombectomy; no active lowering below 140 mmHg systolic after successful thrombectomy. No reperfusion (less than 15% reduction above 220/120): expert consensus, read through a summary of the full text.")
    public static let prabhakaran2026 = Reference(
        id: "prabhakaran2026",
        citation: "Prabhakaran S, Gonzalez NR, Zachrison KS, et al. 2026 Guideline for the early management of patients with acute ischemic stroke: a guideline from the AHA/ASA. Stroke. 2026;57(8):e316-e436.",
        doi: "10.1161/STR.0000000000000513",
        status: .verified,
        note: "Full text supplied by Dave, with the correction (Stroke. 2026;57:e461-e467, doi 10.1161/STR.0000000000000530), which leaves the limits and doses used here unchanged. Read: section 4.3 (blood pressure, pp. e350-e352) and Table 5 (bleeding within 24 h of thrombolysis, p. e355).")
    public static let qaryouti2023 = Reference(
        id: "qaryouti2023",
        citation: "Qaryouti D, Greene-Chandos D. Neurocritical care aspects of ischemic stroke management. Crit Care Clin. 2023;39:55-70.",
        status: .partiallyVerified,
        note: "Source of the table supplied by Dave. Its thrombolysis rows are swapped (its own text gives < 185/110 before and < 180/105 after). It suggests SBP 120–160 after TICI 2b–3 and 120–180 after TICI ≤ 2a; not used, because the 2026 guidelines advise against lowering below 140 after successful reperfusion.")
    public static let powers2019 = Reference(
        id: "powers2019",
        citation: "Powers WJ, Rabinstein AA, Ackerson T, et al. Guidelines for the early management of patients with acute ischemic stroke: 2019 update. AHA/ASA. Stroke. 2019;50(12):e344-e418.",
        doi: "10.1161/STR.0000000000000211",
        status: .verified,
        note: "Section 3.2 read (p. e360): correct hypotension and hypovolaemia to maintain organ perfusion (class I, expert opinion). No numeric threshold; no trial on treating low pressure in stroke.")
    public static let sandset2021 = Reference(
        id: "sandset2021",
        citation: "Sandset EC, Anderson CS, Bath PM, et al. European Stroke Organisation (ESO) guidelines on blood pressure management in acute ischaemic stroke and intracerebral haemorrhage. Eur Stroke J. 2021;6(2):XLVIII-LXXXIX.",
        doi: "10.1177/23969873211012133",
        status: .verified,
        note: "Expert consensus, 10 of 10: with worsening from a haemodynamic cause, stop pressure-lowering drugs, give IV fluids, use non-drug measures, then consider vasopressors with care. Against induced hypertension after complete reperfusion.")
    public static let leonardibee2002 = Reference(
        id: "leonardibee2002",
        citation: "Leonardi-Bee J, Bath PMW, Phillips SJ, Sandercock PAG. Blood pressure and clinical outcomes in the International Stroke Trial. Stroke. 2002;33(5):1315-1320.",
        doi: "10.1161/01.STR.0000014509.11540.66",
        status: .verified,
        note: "Abstract read: early death rose by 17.9% for every 10 mmHg of systolic pressure below 150, with more coronary events.")
    public static let talke2014 = Reference(
        id: "talke2014",
        citation: "Talke PO, Sharma D, Heyer EJ, et al. SNACC expert consensus statement: anesthetic management of endovascular treatment for acute ischemic stroke. Stroke. 2014;45(8):e138-e150.",
        doi: "10.1161/STROKEAHA.113.003412",
        status: .partiallyVerified,
        note: "Systolic pressure 140–180 mmHg during the procedure, read as quoted in the ESO guidelines 2021 and 2025.")
    public static let all = [sandset2026, prabhakaran2026, qaryouti2023, powers2019, sandset2021, leonardibee2002, talke2014]
}
