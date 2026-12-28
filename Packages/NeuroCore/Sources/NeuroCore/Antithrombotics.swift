import Foundation

// MARK: - Anticoagulants and antiplatelets around neurosurgery

/// Urgent reversal and elective stop times for neurosurgery, a high-bleeding-risk surgery.
/// Backbone: NICU 2025 vol. 1, session 15, and the references it cites; gaps filled from other guidelines.
/// Sources and choices: docs/CLINICAL_LOGIC.md.
public enum Antithrombotics {
    public enum Setting: String, Codable, CaseIterable, Sendable, Identifiable {
        case urgent, elective
        public var id: String { rawValue }
        public var title: String { self == .urgent ? tr("Urgent surgery") : tr("Elective surgery") }
    }

    public enum Group: String, CaseIterable, Sendable, Identifiable {
        case anticoagulants, antiplatelets, thrombolytics
        public var id: String { rawValue }
        public var title: String {
            switch self {
            case .anticoagulants: return tr("Anticoagulants")
            case .antiplatelets: return tr("Antiplatelets")
            case .thrombolytics: return tr("Thrombolytics")
            }
        }
    }

    public enum Drug: String, Codable, CaseIterable, Sendable, Identifiable {
        case vka, dabigatran, xaInhibitor, heparin, lmwh, fondaparinux
        case aspirin, clopidogrel, prasugrel, ticagrelor, gpInhibitor
        case thrombolytic
        public var id: String { rawValue }
        public var group: Group {
            switch self {
            case .vka, .dabigatran, .xaInhibitor, .heparin, .lmwh, .fondaparinux: return .anticoagulants
            case .aspirin, .clopidogrel, .prasugrel, .ticagrelor, .gpInhibitor: return .antiplatelets
            case .thrombolytic: return .thrombolytics
            }
        }
        public var title: String {
            switch self {
            case .vka: return tr("Warfarin")
            case .dabigatran: return tr("Dabigatran")
            case .xaInhibitor: return tr("Xa inhibitor")
            case .heparin: return tr("Heparin infusion")
            case .lmwh: return tr("LMWH")
            case .fondaparinux: return tr("Fondaparinux")
            case .aspirin: return tr("Aspirin")
            case .clopidogrel: return tr("Clopidogrel")
            case .prasugrel: return tr("Prasugrel")
            case .ticagrelor: return tr("Ticagrelor")
            case .gpInhibitor: return tr("Tirofiban, eptifibatide")
            case .thrombolytic: return tr("Alteplase, tenecteplase")
            }
        }
        public var examples: String? {
            switch self {
            case .vka: return tr("or acenocoumarol")
            case .xaInhibitor: return tr("apixaban, rivaroxaban, edoxaban")
            case .lmwh: return tr("enoxaparin, nadroparin, dalteparin")
            case .thrombolytic: return tr("in the last 24 h")
            default: return nil
            }
        }
    }

    public enum LMWHTime: String, Codable, CaseIterable, Sendable, Identifiable {
        case under8, from8to12, over12
        public var id: String { rawValue }
        public var title: String {
            switch self {
            case .under8: return "< 8 h"
            case .from8to12: return "8–12 h"
            case .over12: return "> 12 h"
            }
        }
    }

    public struct Step: Equatable, Sendable, Identifiable {
        public enum Kind: Sendable { case give, check, avoid, note }
        public let kind: Kind
        public let title: String
        /// The dose for this patient.
        public var amount: String? = nil
        public var detail: String? = nil
        public var id: String { title }
    }

    public struct Interval: Equatable, Sendable {
        public let stop: String
        public let restart: String
        public let notes: [String]
    }

    // MARK: Doses

    public static let adultWeights = 40.0...250.0
    /// PCC doses are calculated on no more than 100 kg.
    public static let pccMaxWeight = 100.0
    public static let protamineMax = 50.0
    public static let plausibleINR = 0.8...20.0

    /// Four-factor PCC for warfarin, IU/kg. nil when the INR needs no PCC. Without an INR the whole range is returned.
    public static func pccPerKg(inr: Double?) -> ClosedRange<Double>? {
        guard let inr else { return 25...50 }
        switch inr {
        case ..<1.3: return nil
        case ..<2: return 10...20
        case ..<4: return 25...25
        case ...6: return 35...35
        default: return 50...50
        }
    }

    static func whole(_ v: Double, step: Double = 1) -> String { "\(Int(((v / step).rounded() * step)))" }
    static func text(_ r: ClosedRange<Double>, step: Double = 1) -> String {
        let a = whole(r.lowerBound, step: step), b = whole(r.upperBound, step: step)
        return a == b ? a : "\(a)–\(b)"
    }
    static func units(_ perKg: ClosedRange<Double>, weight: Double?, cap: Double = .infinity) -> String? {
        guard let w = weight, adultWeights.contains(w) else { return nil }
        let k = min(w, cap)
        return "\(text(perKg.lowerBound * k...perKg.upperBound * k, step: 10)) \(tr("IU"))"
    }

    /// Protamine for heparin given in the last 2–3 h, mg.
    public static func protamine(heparinUnits: Double) -> Double { min(heparinUnits / 100, protamineMax) }
    /// Protamine for the last dose of LMWH (100 IU = 1 mg of enoxaparin), mg. nil when it is not useful.
    public static func protamine(lmwhUnits: Double, time: LMWHTime) -> Double? {
        switch time {
        case .under8: return min(lmwhUnits / 100, protamineMax)
        case .from8to12: return min(lmwhUnits / 200, protamineMax)
        case .over12: return nil
        }
    }

    // MARK: Urgent

    private static func desmopressin(_ weight: Double?) -> Step {
        let amount = weight.flatMap { w in adultWeights.contains(w) ? "\(whole(0.3 * w)) µg" : nil }
        return Step(kind: .give, title: tr("Desmopressin: consider it"), amount: amount,
                    detail: tr("0.3 µg/kg IV once, over 15–30 min, with or without tranexamic acid. Uncertain benefit. Watch sodium."))
    }

    public static func urgent(_ drug: Drug, _ p: AntithromboticsPayload) -> [Step] {
        let w = p.weight
        switch drug {
        case .vka:
            var s = [Step(kind: .give, title: tr("Vitamin K"), amount: "10 mg", detail: tr("IV over 30 min. Repeat if the INR is still 1.4 or more at 24–48 h."))]
            if p.inrIsImplausible {
                s.append(Step(kind: .check, title: tr("Check the INR you typed.")))
            } else if let perKg = pccPerKg(inr: p.inr) {
                s.append(Step(kind: .give, title: tr("Four-factor PCC"), amount: units(perKg, weight: w, cap: pccMaxWeight),
                              detail: trf("%@ IU/kg, calculated on no more than 100 kg.", text(perKg)) + (p.inr == nil ? " " + tr("Type the INR for the exact dose; do not delay the PCC to wait for it.") : "")))
            } else {
                s.append(Step(kind: .note, title: tr("INR below 1.3: PCC not needed")))
            }
            s.append(Step(kind: .check, title: tr("INR 15–60 min after the PCC"), detail: tr("Target below 1.3 in spontaneous haemorrhage, below 1.5 in head injury. Then every 6–8 h for 24–48 h.")))
            s.append(Step(kind: .note, title: tr("PCC not available: plasma"), detail: tr("10–15 mL/kg with vitamin K: slower, and a large volume.")))
            return s
        case .dabigatran:
            return [Step(kind: .give, title: tr("Idarucizumab"), amount: "5 g", detail: tr("IV, two 2.5 g vials no more than 15 min apart. Surgery can start straight after.")),
                    Step(kind: .note, title: tr("Not available: PCC or aPCC"), amount: units(50...50, weight: w, cap: pccMaxWeight), detail: tr("50 IU/kg. Consider haemodialysis if renal function is reduced.")),
                    Step(kind: .check, title: tr("Thrombin time and aPTT"), detail: tr("Normal thrombin time = no dabigatran left. Repeat at 12–24 h: the effect can return.")),
                    charcoal]
        case .xaInhibitor:
            return [Step(kind: .give, title: tr("Four-factor PCC"), amount: units(50...50, weight: w, cap: pccMaxWeight),
                         detail: tr("50 IU/kg in spontaneous haemorrhage; 25–50 in head injury or subarachnoid haemorrhage.")),
                    Step(kind: .note, title: tr("Andexanet, where available: not first choice"),
                         detail: tr("High cost and more thrombotic events than usual care, mostly PCC. It makes heparin ineffective: the European label excludes it before urgent surgery. Never combine it with PCC.")),
                    Step(kind: .check, title: tr("Anti-Xa level of the drug, if quickly available"),
                         detail: tr("Below 30 ng/mL surgery is possible without reversal. PCC does not change the level: judge the bleeding.")),
                    charcoal]
        case .heparin:
            let dose = p.heparinUnits.flatMap { p.heparinIsImplausible ? nil : "\(whole(protamine(heparinUnits: $0))) mg" }
            return [Step(kind: .give, title: tr("Stop the infusion and give protamine"), amount: dose,
                         detail: tr("1 mg for every 100 IU given in the last 2–3 h, max 50 mg, IV over 10 min. Watch for hypotension and anaphylaxis.")),
                    Step(kind: .check, title: tr("aPTT after 10–15 min"), detail: tr("Still prolonged: another 0.5 mg for every 100 IU."))]
        case .lmwh:
            var s: [Step] = []
            if p.lmwhTime == .over12 {
                s.append(Step(kind: .note, title: tr("More than 12 h: protamine is probably not useful"), detail: tr("Consider it if renal function is reduced.")))
            } else {
                var dose: String?
                if let u = p.lmwhUnits, !p.lmwhIsImplausible, let t = p.lmwhTime, let mg = protamine(lmwhUnits: u, time: t) { dose = "\(whole(mg)) mg" }
                s.append(Step(kind: .give, title: tr("Protamine"), amount: dose,
                              detail: tr("Within 8 h: 1 mg for every 100 IU (1 mg of enoxaparin). At 8–12 h: half. Max 50 mg, IV over 10 min.")))
            }
            s.append(Step(kind: .note, title: tr("Best within 4 h of the dose"), detail: tr("In head injury and subarachnoid haemorrhage the NICU notes limit it to the first 4 h.")))
            s.append(Step(kind: .note, title: tr("Partial reversal"), detail: tr("Protamine neutralises about half of the effect: anti-Xa does not return to normal. If bleeding continues, another 0.5 mg for every 100 IU.")))
            s.append(Step(kind: .note, title: tr("Prophylactic dose"), detail: tr("Reversal is not usually needed.")))
            return s
        case .fondaparinux:
            return [Step(kind: .give, title: tr("aPCC (FEIBA)"), amount: units(20...20, weight: w), detail: tr("20 IU/kg IV, for treatment doses. Little evidence.")),
                    Step(kind: .avoid, title: tr("Protamine"), detail: tr("It has no effect on fondaparinux.")),
                    Step(kind: .note, title: tr("Prophylactic dose"), detail: tr("Reversal only if the drug has accumulated, as in renal failure."))]
        case .aspirin:
            return [Step(kind: .give, title: tr("Platelets"), amount: tr("1 apheresis unit"),
                         detail: tr("Only if emergency neurosurgery cannot be avoided. Very low certainty. Repeat only if bleeding continues.")),
                    desmopressin(w), noPlatelets]
        case .clopidogrel, .prasugrel:
            return [Step(kind: .give, title: tr("Platelets: consider them"), amount: tr("1–2 apheresis units"),
                         detail: tr("Only if emergency neurosurgery cannot be avoided. Little data: NCS/SCCM starts with 1 unit, other protocols give twice the aspirin dose. Within 6 h of the last dose they work less, because the drug is still circulating.")),
                    desmopressin(w), noPlatelets]
        case .ticagrelor:
            return ticagrelorSteps + [desmopressin(w)]
        case .gpInhibitor:
            return [Step(kind: .give, title: tr("Stop the infusion"), detail: tr("The effect wears off in 4–8 h, longer if renal function is reduced.")),
                    Step(kind: .avoid, title: tr("Platelets"), detail: tr("Not recommended for these drugs, even before surgery."))]
        case .thrombolytic:
            return [Step(kind: .give, title: tr("Stop the infusion and give cryoprecipitate"), amount: tr("10 units"),
                         detail: tr("IV over 10–30 min, without waiting for the fibrinogen result. For symptomatic haemorrhage within 24 h of the drug.")),
                    Step(kind: .give, title: tr("No cryoprecipitate: fibrinogen concentrate"), amount: "2 g",
                         detail: tr("Most European hospitals have no cryoprecipitate. 2 g is about the fibrinogen of 10 units. Little evidence: one series of 24 patients.")),
                    Step(kind: .give, title: tr("Neither available quickly: tranexamic acid"),
                         amount: w.flatMap { adultWeights.contains($0) ? "\(text(10 * $0...15 * $0, step: 10)) mg" : nil }, detail: tr("10–15 mg/kg IV over 20 min.")),
                    Step(kind: .check, title: tr("Fibrinogen"), detail: tr("Send it at once and repeat it 30–60 min after the dose. Below 150 mg/dL: another dose.")),
                    Step(kind: .note, title: tr("Tenecteplase: fibrinogen is often normal"),
                         detail: tr("In one study it fell in 4 patients in 10 after alteplase and in none of 35 after tenecteplase. A normal value does not exclude the effect of the drug."))]
        }
    }

    private static var ticagrelorSteps: [Step] {
        [Step(kind: .avoid, title: tr("Do not rely on platelets"), detail: tr("Ticagrelor still in the blood also blocks the transfused platelets: no useful effect within 24 h of the last dose, partial later.")),
         Step(kind: .note, title: tr("Time is the main treatment"), detail: tr("The effect wears off in 3–5 days. If surgery can wait, agree on the delay with the neurosurgeon."))]
    }

    // MARK: Dual antiplatelet therapy

    private static let p2y12Inhibitors: [Drug] = [.clopidogrel, .prasugrel, .ticagrelor]

    /// The steps for one drug, or for aspirin with a P2Y12 inhibitor together: platelets and desmopressin are given once, not once per drug.
    public struct UrgentCard: Identifiable, Sendable {
        public let drugs: [Drug]
        public let steps: [Step]
        public var id: String { drugs.map(\.rawValue).joined(separator: "+") }
        public var isDual: Bool { drugs.count > 1 }
        public var title: String { isDual ? tr("Dual antiplatelet therapy") : drugs.map(\.title).joined() }
        public var subtitle: String? { isDual ? drugs.map(\.title).joined(separator: " + ") : nil }
    }

    public static func urgentCards(_ p: AntithromboticsPayload) -> [UrgentCard] {
        let partners = p.shown.filter(p2y12Inhibitors.contains)
        guard p.shown.contains(.aspirin), !partners.isEmpty else {
            return p.shown.map { UrgentCard(drugs: [$0], steps: urgent($0, p)) }
        }
        return p.shown.filter { !partners.contains($0) }.map { d in
            d == .aspirin ? UrgentCard(drugs: [d] + partners, steps: dualSteps(partners, p.weight)) : UrgentCard(drugs: [d], steps: urgent(d, p))
        }
    }

    private static func dualSteps(_ partners: [Drug], _ weight: Double?) -> [Step] {
        let platelets = partners.contains(.ticagrelor) ? ticagrelorSteps : [
            Step(kind: .give, title: tr("Platelets: consider them"), amount: tr("2 apheresis units"),
                 detail: tr("Only if emergency neurosurgery cannot be avoided. One dose for both drugs, twice the aspirin dose. The best dose is not known. Within 6 h of the last dose they work less."))]
        return platelets + [
            desmopressin(weight),
            Step(kind: .avoid, title: tr("No surgery: no platelets"),
                 detail: tr("In spontaneous haemorrhage they worsened the outcome (PATCH, mostly on aspirin alone). In head injury there is no recommendation for or against.")),
            Step(kind: .note, title: tr("Recent stent: high risk of thrombosis"),
                 detail: tr("Decide with the cardiologist or the interventional radiologist when to restart, and with which drug."))]
    }

    private static var charcoal: Step {
        Step(kind: .note, title: tr("Last tablet within 2 h: activated charcoal"), amount: "50 g", detail: tr("Only with a protected airway."))
    }
    private static var noPlatelets: Step {
        Step(kind: .avoid, title: tr("No surgery: no platelets"), detail: tr("In spontaneous haemorrhage on antiplatelets they worsened the outcome (PATCH)."))
    }

    /// Restarting anticoagulants after an intracranial haemorrhage: indication and interval.
    public static var restartAfterHaemorrhage: [(title: String, interval: String)] {
        [(tr("Mechanical valve or LVAD"), tr("7–14 days")),
         (tr("Venous thromboembolism"), tr("10–14 days")),
         (tr("Atrial fibrillation"), tr("4–8 weeks")),
         (tr("Warfarin after emergency neurosurgery"), tr("7–14 days, with bridging if the risk of thrombosis is high")),
         (tr("Moderate or severe head injury"), tr("At least 2 weeks")),
         (tr("Aspirin after head injury"), tr("3–5 days")),
         (tr("Aneurysmal haemorrhage"), tr("Case by case, once the aneurysm is secured"))]
    }

    // MARK: Elective

    /// nil when the drug is not used in patients waiting for elective surgery.
    public static func elective(_ drug: Drug, reducedRenalFunction: Bool?) -> Interval? {
        let doacRestart = tr("48–72 h after surgery")
        switch drug {
        case .vka:
            return Interval(stop: tr("5 days before"), restart: tr("From day 3 after surgery"),
                            notes: [tr("INR the day before: below 1.5."),
                                    tr("Bridge with heparin only if the risk of thrombosis is high: mechanical mitral valve, AF with CHA2DS2-VASc of 7 or more, stroke or venous thromboembolism in the last 3 months.")])
        case .dabigatran:
            let stop = reducedRenalFunction.map { $0 ? tr("4 days before") : tr("2–3 days before") } ?? tr("2–3 days before; 4 if creatinine clearance < 50 mL/min")
            return Interval(stop: stop, restart: doacRestart, notes: [tr("No heparin bridging.")])
        case .xaInhibitor:
            let stop = reducedRenalFunction == true ? tr("3 days before") : tr("2–3 days before")
            return Interval(stop: stop, restart: doacRestart,
                            notes: [tr("No heparin bridging."), tr("If in doubt, measure the level: below 30 ng/mL.")])
        case .heparin:
            return Interval(stop: tr("4–6 h before"), restart: tr("48–72 h after surgery, full dose"), notes: [tr("Restart without a bolus.")])
        case .lmwh:
            return Interval(stop: tr("Treatment dose: 24 h before. Prophylaxis: 12 h before"),
                            restart: tr("Prophylaxis: 24–48 h after. Treatment dose: 48–72 h after"),
                            notes: [tr("Last treatment dose before surgery: half of the daily dose.")])
        case .fondaparinux:
            return Interval(stop: tr("Agree on it with the haematologist"), restart: tr("Agree on it with the haematologist"),
                            notes: [tr("The guidelines used here give no interval. Half-life 17–21 h, longer if renal function is reduced.")])
        case .aspirin:
            return Interval(stop: tr("7 days before"), restart: tr("From 48 h after surgery"),
                            notes: [tr("In most other surgery aspirin is continued. In neurosurgery weigh stopping it against the vascular risk."), stent])
        case .clopidogrel:
            return Interval(stop: tr("5–7 days before"), restart: tr("From 48 h after surgery"), notes: [stent])
        case .prasugrel:
            return Interval(stop: tr("7 days before"), restart: tr("From 48 h after surgery"), notes: [stent])
        case .ticagrelor:
            return Interval(stop: tr("5 days before"), restart: tr("From 48 h after surgery"), notes: [stent])
        case .gpInhibitor, .thrombolytic:
            return nil
        }
    }
    private static var stent: String { tr("Coronary stent in the last 3 months: postpone surgery or decide with the cardiologist.") }

    public static let guide = HelpGuide(
        howToElicit: [
            tr("Choose urgent or elective surgery."),
            tr("Tap every drug the patient takes: more than one can be active."),
            tr("Type the weight, and the INR or the last dose when asked, to see the dose for this patient."),
            tr("Ask for the time of the last dose and for renal function: they decide how much drug is left.")
        ],
        whatCounts: [
            tr("Urgent: surgery that cannot wait for the drug to wear off, such as haematoma evacuation, decompressive craniectomy or external ventricular drain."),
            tr("Reversal in haemorrhage: as early as possible, within 4 h of symptom onset."),
            tr("Head injury: platelet count above 100 × 10⁹/L."),
            tr("Elective: intracranial and spinal surgery have a high bleeding risk, so the longer intervals apply.")
        ],
        pitfalls: [
            tr("Reversal brings back the risk of thrombosis: mechanical valve, recent stent, recent venous thromboembolism."),
            tr("Two reversal drugs with the same purpose add risk, not effect."),
            tr("Most reversal data come from haemorrhage without surgery; practice varies between centres. Follow your local protocol.")
        ],
        referenceIDs: AntithromboticReferences.all.map(\.id))
}

public struct AntithromboticsPayload: Codable, Sendable, Equatable {
    public var setting = Antithrombotics.Setting.urgent
    public var drugs: [Antithrombotics.Drug] = []
    public var weight: Double?
    public var inr: Double?
    /// IU given in the last 2–3 h.
    public var heparinUnits: Double?
    /// Last dose, IU.
    public var lmwhUnits: Double?
    public var lmwhTime: Antithrombotics.LMWHTime?
    /// Creatinine clearance below 50 mL/min.
    public var reducedRenalFunction: Bool?
    public var notes = ""
    public init() {}

    public var inrIsImplausible: Bool { inr.map { !Antithrombotics.plausibleINR.contains($0) } ?? false }
    public var heparinIsImplausible: Bool { heparinUnits.map { !(100...40000).contains($0) } ?? false }
    public var lmwhIsImplausible: Bool { lmwhUnits.map { !(1000...30000).contains($0) } ?? false }
    public var weightIsImplausible: Bool { weight.map { !Antithrombotics.adultWeights.contains($0) } ?? false }

    /// Drugs offered in the current setting.
    public var available: [Antithrombotics.Drug] {
        Antithrombotics.Drug.allCases.filter { setting == .urgent || Antithrombotics.elective($0, reducedRenalFunction: nil) != nil }
    }
    /// Chosen drugs, in the order of the list.
    public var shown: [Antithrombotics.Drug] { available.filter(drugs.contains) }

    public mutating func toggle(_ d: Antithrombotics.Drug) {
        if let i = drugs.firstIndex(of: d) { drugs.remove(at: i) } else { drugs.append(d) }
    }

    public var summary: String {
        var parts = [setting.title, shown.map(\.title).joined(separator: ", ")]
        if setting == .urgent, shown.contains(.vka), let inr, !inrIsImplausible {
            parts.append("INR " + inr.formatted(.number.precision(.fractionLength(0...1))))
        }
        if setting == .urgent, let weight, !weightIsImplausible { parts.append("\(Int(weight.rounded())) kg") }
        return parts.filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

public enum AntithromboticReferences {
    public static let vallejo2026 = Reference(
        id: "vallejo2026",
        citation: "Vallejo MC, Kennedy LS, Dengler B, et al. Treatment of antithrombotic-associated intracranial hemorrhage in adults: a focused guideline update from the Neurocritical Care Society and the Society of Critical Care Medicine. Neurocrit Care. 2026;45(3):887-911.",
        doi: "10.1007/s12028-026-02601-4",
        status: .verified,
        note: "Read: open question on the platelet dose for each drug and for dual therapy; PCC rather than andexanet; platelets before surgery on aspirin (very low certainty), not without surgery; no recommendation on desmopressin.")
    public static let frontera2016 = Reference(
        id: "frontera2016",
        citation: "Frontera JA, Lewin JJ, Rabinstein AA, et al. Guideline for reversal of antithrombotics in intracranial hemorrhage. Neurocritical Care Society and Society of Critical Care Medicine. Neurocrit Care. 2016;24(1):6-46.",
        doi: "10.1007/s12028-015-0222-x",
        status: .verified,
        note: "Doses for warfarin, dabigatran, heparin, LMWH, fondaparinux and thrombolytics; antiplatelets read as quoted in the 2026 update.")
    public static let greenberg2022 = Reference(
        id: "greenberg2022",
        citation: "Greenberg SM, Ziai WC, Cordonnier C, et al. 2022 guideline for the management of patients with spontaneous intracerebral hemorrhage. AHA/ASA. Stroke. 2022;53(7):e282-e361.",
        doi: "10.1161/STR.0000000000000407",
        status: .partiallyVerified,
        note: "Read through the official AHA slides (PCC 10–20 IU/kg for INR 1.3–1.9, 25–50 from 2.0) and the NICU 2025 notes, vol. 1 pp. 80–82 (restart after haemorrhage).")
    public static let ahaReversal2019 = Reference(
        id: "ahaReversal2019",
        citation: "American Heart Association. Anticoagulation reversal guideline for adults. Hemorrhagic stroke toolkit, April 2019.",
        status: .verified,
        note: "PCC by INR: 25 IU/kg for 2–3.9, 35 for 4–6, 50 above 6; protamine for LMWH by time; duration of tirofiban and eptifibatide.")
    public static let pollack2017 = Reference(
        id: "pollack2017",
        citation: "Pollack CV, Reilly PA, van Ryn J, et al. Idarucizumab for dabigatran reversal: full cohort analysis (RE-VERSE AD). N Engl J Med. 2017;377(5):431-441.",
        doi: "10.1056/NEJMoa1707278",
        status: .verified,
        note: "Abstract read: haemostasis during urgent procedures normal in 93.4%.")
    public static let ondexxya = Reference(
        id: "ondexxya",
        citation: "European Medicines Agency. Ondexxya (andexanet alfa): product information, sections 4.4 and 4.5.",
        status: .verified,
        note: "Not suitable for pre-treatment of urgent surgery; causes unresponsiveness to heparin. Withdrawn in the United States in December 2025.")
    public static let baharoglu2016 = Reference(
        id: "baharoglu2016",
        citation: "Baharoglu MI, Cordonnier C, Al-Shahi Salman R, et al. Platelet transfusion versus standard care after acute stroke due to spontaneous cerebral haemorrhage associated with antiplatelet therapy (PATCH). Lancet. 2016;387(10038):2605-2613.",
        doi: "10.1016/S0140-6736(16)30392-0",
        status: .verified,
        note: "Abstract read: death or dependence more frequent with platelets (OR 2.05).")
    public static let douketis2022 = Reference(
        id: "douketis2022",
        citation: "Douketis JD, Spyropoulos AC, Murad MH, et al. Perioperative management of antithrombotic therapy: an American College of Chest Physicians clinical practice guideline. Chest. 2022;162(5):e207-e243.",
        doi: "10.1016/j.chest.2022.07.025",
        status: .partiallyVerified,
        note: "Intervals read in the American Family Physician summary (2023).")
    public static let vivas2026 = Reference(
        id: "vivas2026",
        citation: "Vivas D, Ferrandis R, Anguita-Sánchez M, et al. Perioperative and periprocedural management of antithrombotic therapy: 2025 consensus document. Rev Esp Cardiol (Engl Ed). 2026;79(1):68-79.",
        doi: "10.1016/j.rec.2025.09.003",
        status: .verified,
        note: "Read: DOAC level below 30 ng/mL acceptable for surgery; platelets for clopidogrel and prasugrel ideally 6 h after the last dose, little effect with ticagrelor.")
    public static let nicuCoagulation2025 = Reference(
        id: "nicuCoagulation2025",
        citation: "NICU 2025 course notes, vol. 1, session 15 (Iaquaniello): coagulation management, reverse and restart, pp. 80–83.",
        status: .partiallyVerified,
        note: "Supplied by Dave. Main source of this page: reversal tables for haemorrhage, trauma and emergency neurosurgery, elective intervals, restart, desmopressin 0.3 µg/kg.")
    public static let garwood2011 = Reference(
        id: "garwood2011",
        citation: "Garwood CL, Gortney JS, Corbett TL. Is there a role for fondaparinux in perioperative bridging? Am J Health Syst Pharm. 2011;68(1):36-42.",
        doi: "10.2146/ajhp100133",
        status: .verified,
        note: "Abstract read: half-life 17–21 h.")
    public static let farkas = Reference(
        id: "ibccReversal",
        citation: "Farkas J. Anticoagulant reversal. Internet Book of Critical Care (IBCC), emcrit.org/ibcc/reverse.",
        status: .verified,
        note: "Practical details: infusion times of vitamin K and desmopressin, aPTT timing after protamine, partial effect on LMWH.")
    public static let rossaint2023 = Reference(
        id: "rossaint2023",
        citation: "Rossaint R, Afshari A, Bouillon B, et al. The European guideline on management of major bleeding and coagulopathy following trauma: sixth edition. Crit Care. 2023;27(1):80.",
        doi: "10.1186/s13054-023-04327-7",
        status: .verified,
        note: "Read: 3–4 g of fibrinogen concentrate = 15–20 units of cryoprecipitate, which most European countries do not have. Recommendations 33–36 read: PCC with vitamin K 5–10 mg; andexanet or PCC 25–50 U/kg; idarucizumab 5 g; no routine platelets on antiplatelets; platelet count above 100 in head injury.")
    public static let iaccarino2024 = Reference(
        id: "iaccarino2024",
        citation: "Iaccarino C, Carretta A, Demetriades AK, et al. Management of antithrombotic drugs in patients with isolated traumatic brain injury: an intersociety consensus document. Neurocrit Care. 2024;40(1):314-327.",
        doi: "10.1007/s12028-023-01715-3",
        status: .partiallyVerified,
        note: "Abstract read: 28 statements, agreement on 20. Cited in the NICU 2025 chapter.")
    public static let connolly2024 = Reference(
        id: "connolly2024",
        citation: "Connolly SJ, Sharma M, Cohen AT, et al. Andexanet for factor Xa inhibitor-associated acute intracerebral hemorrhage (ANNEXA-I). N Engl J Med. 2024;390(19):1745-1755.",
        doi: "10.1056/NEJMoa2313040",
        status: .verified,
        note: "Abstract read: better haemostasis than usual care (67% vs 53%), more thrombotic events, including ischaemic stroke.")
    public static let kuramatsu2015 = Reference(
        id: "kuramatsu2015",
        citation: "Kuramatsu JB, Gerner ST, Schellinger PD, et al. Anticoagulant reversal, blood pressure levels, and anticoagulant resumption in patients with anticoagulation-related intracerebral hemorrhage. JAMA. 2015;313(8):824-836.",
        doi: "10.1001/jama.2015.0846",
        status: .verified,
        note: "Abstract read: less haematoma growth with INR below 1.3 within 4 h and systolic below 160.")
    public static let iaquaniello2026 = Reference(
        id: "iaquaniello2026",
        citation: "Iaquaniello C, Scordo E, Gemma M, et al. Perioperative management of anticoagulant and antiplatelet therapy in elective neurosurgery patients: a narrative review. J Neurosurg Anesthesiol. 2026;38(1):10-22.",
        doi: "10.1097/ANA.0000000000001047",
        status: .partiallyVerified,
        note: "By the author of the NICU 2025 chapter. Abstract read; the full text was not accessible.")
    public static let iaquanielloSurvey2026 = Reference(
        id: "iaquanielloSurvey2026",
        citation: "Iaquaniello C, Iapichino G, Citerio G, et al. Perioperative antithrombotic management in elective neurosurgery: a survey from the Lombardia Neurocritical Care Network, Italy. Minerva Anestesiol. 2026;92(10):997-1005.",
        doi: "10.23736/S0375-9393.26.19833-2",
        status: .verified,
        note: "Abstract read: 19 hospitals, marked variability; LMWH after intracranial surgery mostly started on day 2–4.")
    public static let godier2019 = Reference(
        id: "godier2019",
        citation: "Godier A, Garrigue D, Lasne D, et al. Management of antiplatelet therapy for non-elective invasive procedures or bleeding complications: proposals from the French Working Group on Perioperative Haemostasis (GIHP), in collaboration with SFAR. Anaesth Crit Care Pain Med. 2019;38(3):289-302.",
        doi: "10.1016/j.accpm.2018.10.004",
        status: .verified,
        note: "Proposals read on sfar.org: neutralise before urgent intracranial surgery; platelets 0.5–0.7 × 10¹¹ per 10 kg for aspirin, at least double for clopidogrel and prasugrel; none within 24 h of ticagrelor. It does not propose desmopressin.")
    public static let ahaICHReversal = Reference(
        id: "ahaICHReversal",
        citation: "American Heart Association. Intracranial hemorrhage: reversal of anticoagulant, antiplatelet and thrombolytic agents. Hemorrhagic stroke toolkit (file dated May 2021).",
        status: .partiallyVerified,
        note: "Unsigned summary sheet, read online: 2 units of platelets for clopidogrel, prasugrel or dual therapy; fibrinogen repeated 30 min after cryoprecipitate, more below 150 mg/dL.")
    public static let powers2018 = Reference(
        id: "powers2018",
        citation: "Powers WJ, Rabinstein AA, Ackerson T, et al. 2018 guidelines for the early management of patients with acute ischemic stroke. AHA/ASA. Stroke. 2018;49(3):e46-e110.",
        doi: "10.1161/STR.0000000000000158",
        status: .partiallyVerified,
        note: "Table 8 read: cryoprecipitate 10 units over 10–30 min, again below 200 mg/dL; tranexamic acid 1000 mg over 10 min. The app keeps the 150 mg/dL limit of NCS/SCCM.")
    public static let charbonnier2021 = Reference(
        id: "charbonnier2021",
        citation: "Charbonnier G, Bonnet L, Biondi A, Moulin T. Intracranial bleeding after reperfusion therapy in acute ischemic stroke. Front Neurol. 2021;11:629920.",
        doi: "10.3389/fneur.2020.629920",
        status: .verified,
        note: "Table 4 read, adapted from the AHA/ASA statement of 2017 (Yaghi): cryoprecipitate 10 units without waiting for the fibrinogen, target 150 mg/dL or more.")
    public static let barra2020 = Reference(
        id: "barra2020",
        citation: "Barra ME, Feske SK, Sylvester KW, et al. Fibrinogen concentrate for the treatment of thrombolysis-associated hemorrhage in adult ischemic stroke patients. Clin Appl Thromb Hemost. 2020;26:1076029620951867.",
        doi: "10.1177/1076029620951867",
        status: .verified,
        note: "Full text read: 24 patients, first dose of about 2 g without waiting for the fibrinogen, level repeated after 1 h; 3 thromboembolic events.")
    public static let theodorou2025 = Reference(
        id: "theodorou2025",
        citation: "Theodorou A, Psychogios K, Kargiotis O, et al. Fibrinogen time course in acute ischemic stroke patients treated with intravenous thrombolysis with alteplase or tenecteplase. Eur Stroke J. 2025;10(4):1364-1372.",
        doi: "10.1177/23969873251345387",
        status: .verified,
        note: "Abstract read: fibrinogen depletion at 2 h in 38% of 81 patients after alteplase and in none of 35 after tenecteplase.")
    public static let all = [nicuCoagulation2025, iaquaniello2026, iaquanielloSurvey2026, rossaint2023, iaccarino2024, godier2019, ahaICHReversal, powers2018, charbonnier2021, barra2020, theodorou2025, greenberg2022, frontera2016, vallejo2026,
                             kuramatsu2015, pollack2017, connolly2024, ondexxya, baharoglu2016, ahaReversal2019, douketis2022, vivas2026, garwood2011, farkas]
}
