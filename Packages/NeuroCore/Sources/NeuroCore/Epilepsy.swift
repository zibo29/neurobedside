import Foundation

// MARK: - Seizure and status epilepticus

/// Timeline and drug doses for convulsive status epilepticus in adults.
/// Sources and choices: docs/CLINICAL_LOGIC.md.
public enum Seizure {
    public enum Phase: String, Codable, CaseIterable, Sendable, Identifiable {
        case checks, first, second, third
        public var id: String { rawValue }
        /// Minutes from the start of the seizure.
        public var startMinute: Int {
            switch self {
            case .checks: return 0
            case .first: return 5
            case .second: return 20
            case .third: return 40
            }
        }
        public var window: String {
            switch self {
            case .checks: return "0–5 min"
            case .first: return "5–20 min"
            case .second: return "20–40 min"
            case .third: return "> 40 min"
            }
        }
        public var title: String {
            switch self {
            case .checks: return tr("First checks")
            case .first: return tr("Benzodiazepine")
            case .second: return tr("Second drug")
            case .third: return tr("Anaesthetic")
            }
        }
        public var advice: String {
            switch self {
            case .checks: return tr("Most seizures stop on their own within 5 minutes. Prepare the benzodiazepine now.")
            case .first: return tr("Status epilepticus. Give one benzodiazepine, at full dose.")
            case .second: return tr("Give one of these at full dose. No drug has proved better than the others.")
            case .third: return tr("Refractory status: airway secured, continuous infusion, continuous EEG.")
            }
        }
        public static func at(minutes: Double) -> Phase { allCases.last { minutes >= Double($0.startMinute) } ?? .checks }
    }

    public enum Check: String, Codable, CaseIterable, Sendable, Identifiable {
        case airway, monitor, glucose, access, bloods, cause
        public var id: String { rawValue }
        public var title: String {
            switch self {
            case .airway: return tr("Airway and oxygen")
            case .monitor: return tr("ECG, SpO2, blood pressure")
            case .glucose: return tr("Capillary glucose")
            case .access: return tr("Venous access")
            case .bloods: return tr("Blood tests")
            case .cause: return tr("Look for the cause")
            }
        }
        public var detail: String {
            switch self {
            case .airway: return tr("Lateral position, suction, oxygen. Intubate if ventilation is inadequate.")
            case .monitor: return tr("Start before giving drugs.")
            case .glucose: return tr("Below 60 mg/dL: thiamine 100 mg IV, then 50 mL of 50% glucose IV.")
            case .access: return tr("No vein: midazolam IM, do not wait.")
            case .bloods: return tr("Electrolytes, blood count, toxicology, levels of antiseizure drugs.")
            case .cause: return tr("Missed drugs, stroke, trauma, infection, metabolic, withdrawal. Brain CT when stable.")
            }
        }
    }

    public enum DrugID: String, Codable, CaseIterable, Sendable {
        case midazolamIM, midazolamIV, lorazepam, diazepam, midazolamMucosal, diazepamRectal
        case levetiracetam, valproate, phenytoin, fosphenytoin, lacosamide, brivaracetam, phenobarbital
        case propofol, midazolam, ketamine, thiopental
    }

    public enum Dose: Equatable, Sendable {
        case fixed(ClosedRange<Double>)
        /// mg/kg, with the maximum single dose in mg.
        case perKg(ClosedRange<Double>, max: Double?)
    }

    public struct Drug: Identifiable, Sendable {
        public let id: DrugID
        public let phase: Phase
        public let name: String
        public let route: String
        public let dose: Dose
        /// mg/kg/h, anaesthetics only.
        public var infusion: ClosedRange<Double>? = nil
        /// How fast to give it.
        public let rate: String
        public var maxDoses = 1
        /// Used when the others are not available or not suitable.
        public var isAlternative = false
        public let cautions: [String]
        /// "mg", or "mg PE" for fosphenytoin.
        public var unit = "mg"

        /// The dose as written in the sources, e.g. "60 mg/kg, max 4500 mg".
        public var rule: String {
            switch dose {
            case .fixed: return tr("Fixed dose")
            case .perKg(let r, let max):
                let perKg = "\(Seizure.range(r)) \(unit)/kg"
                return max.map { trf("%@, max %@ %@", perKg, Seizure.number($0), unit) } ?? perKg
            }
        }
        public var infusionRule: String? { infusion.map { "\(Seizure.range($0)) mg/kg/h" } }

        /// mg for this patient. nil without a usable weight.
        public func amount(weight: Double?) -> ClosedRange<Double>? {
            switch dose {
            case .fixed(let r): return r
            case .perKg(let r, let max):
                guard let w = weight, Seizure.adultWeights.contains(w) else { return nil }
                let top = max ?? .infinity
                return Swift.min(r.lowerBound * w, top)...Swift.min(r.upperBound * w, top)
            }
        }
        public func amountText(weight: Double?) -> String? {
            amount(weight: weight).map { "\(Seizure.range($0)) \(unit)" }
        }
        /// mg/h for this patient.
        public func infusionText(weight: Double?) -> String? {
            guard let infusion, let w = weight, Seizure.adultWeights.contains(w) else { return nil }
            return "\(Seizure.range(infusion.lowerBound * w...infusion.upperBound * w)) mg/h"
        }
    }

    /// The adult doses of the guidelines start at 40 kg.
    public static let adultWeights = 40.0...250.0

    /// Three significant steps: whole tens from 100, whole numbers from 10, one decimal below.
    static func number(_ v: Double) -> String {
        let r = v >= 100 ? (v / 10).rounded() * 10 : v >= 10 ? v.rounded() : (v * 100).rounded() / 100
        return r.formatted(.number.grouping(.never).precision(.fractionLength(0...2)))
    }
    static func range(_ r: ClosedRange<Double>) -> String {
        let a = number(r.lowerBound), b = number(r.upperBound)
        return a == b ? a : "\(a)–\(b)"
    }

    public static func drugs(_ phase: Phase) -> [Drug] { all.filter { $0.phase == phase } }
    public static func drug(_ id: DrugID) -> Drug? { all.first { $0.id == id } }

    private static let sedation = tr("Respiratory depression and hypotension: be ready to ventilate.")
    private static let rhythm = tr("Avoid with AV block, bradycardia or hypotension.")

    public static let all: [Drug] = [
        // 5–20 min
        Drug(id: .midazolamIM, phase: .first, name: "Midazolam", route: "IM", dose: .fixed(10...10),
             rate: tr("Single dose. First choice without venous access."), cautions: [sedation]),
        Drug(id: .midazolamIV, phase: .first, name: "Midazolam", route: tr("IV"), dose: .perKg(0.2...0.2, max: 10),
             rate: tr("Can be repeated once after 5 min."), maxDoses: 2, cautions: [sedation]),
        Drug(id: .lorazepam, phase: .first, name: "Lorazepam", route: tr("IV"), dose: .perKg(0.1...0.1, max: 4),
             rate: tr("Can be repeated once."), maxDoses: 2, cautions: [sedation]),
        Drug(id: .diazepam, phase: .first, name: "Diazepam", route: tr("IV"), dose: .perKg(0.15...0.2, max: 10),
             rate: tr("Can be repeated once."), maxDoses: 2, cautions: [sedation]),
        Drug(id: .midazolamMucosal, phase: .first, name: "Midazolam", route: tr("buccal or nasal"), dose: .fixed(10...10),
             rate: tr("Single dose."), isAlternative: true, cautions: [sedation]),
        Drug(id: .diazepamRectal, phase: .first, name: "Diazepam", route: tr("rectal"), dose: .perKg(0.2...0.5, max: 20),
             rate: tr("Single dose."), isAlternative: true, cautions: [sedation]),
        // 20–40 min
        Drug(id: .levetiracetam, phase: .second, name: "Levetiracetam", route: tr("IV"), dose: .perKg(60...60, max: 4500),
             rate: tr("In 10 min"), cautions: [tr("Kidney failure: reduce the maintenance dose. Psychiatric illness: prefer another drug.")]),
        Drug(id: .valproate, phase: .second, name: tr("Valproate"), route: tr("IV"), dose: .perKg(40...40, max: 3000),
             rate: tr("In 10 min"), cautions: [tr("Avoid with liver disease, mitochondrial disease, porphyria, pregnancy or carbapenems.")]),
        Drug(id: .phenytoin, phase: .second, name: tr("Phenytoin"), route: tr("IV"), dose: .perKg(15...20, max: nil),
             rate: tr("No faster than 50 mg/min, large vein, not in glucose"),
             cautions: [rhythm, tr("ECG and blood pressure during the infusion. Avoid in generalised genetic epilepsy.")]),
        Drug(id: .fosphenytoin, phase: .second, name: tr("Fosphenytoin"), route: tr("IV"), dose: .perKg(20...20, max: 1500),
             rate: tr("In 10 min, no faster than 150 mg PE/min"), isAlternative: true,
             cautions: [rhythm, tr("Not available everywhere: check your pharmacy.")], unit: "mg PE"),
        Drug(id: .lacosamide, phase: .second, name: "Lacosamide", route: tr("IV"), dose: .fixed(200...400),
             rate: tr("No faster than 50 mg/min"), isAlternative: true, cautions: [tr("Avoid with second or third degree AV block.")]),
        Drug(id: .brivaracetam, phase: .second, name: "Brivaracetam", route: tr("IV"), dose: .perKg(2...2, max: 300),
             rate: tr("Slow bolus"), isAlternative: true, cautions: [tr("Limited evidence. Do not add it to levetiracetam: same target.")]),
        Drug(id: .phenobarbital, phase: .second, name: tr("Phenobarbital"), route: tr("IV"), dose: .perKg(15...15, max: nil),
             rate: tr("No faster than 50 mg/min"), isAlternative: true, cautions: [sedation, tr("Avoid with porphyria or liver failure.")]),
        // > 40 min
        Drug(id: .propofol, phase: .third, name: "Propofol", route: tr("IV"), dose: .perKg(1...2, max: nil), infusion: 2...5,
             rate: tr("Bolus, can be repeated"), cautions: [tr("Hypotension. Above 4 mg/kg/h check CK and triglycerides: propofol infusion syndrome.")]),
        Drug(id: .midazolam, phase: .third, name: "Midazolam", route: tr("IV"), dose: .perKg(0.2...0.2, max: nil), infusion: 0.1...2,
             rate: tr("Bolus no faster than 4 mg/min, can be repeated"), cautions: [tr("Accumulates: slow awakening. Hypotension.")]),
        Drug(id: .ketamine, phase: .third, name: tr("Ketamine"), route: tr("IV"), dose: .perKg(0.5...4, max: nil), infusion: 0.3...5,
             rate: tr("Bolus"), cautions: [tr("Usually added to midazolam or propofol. Less hypotension. Sources differ widely on the infusion: start low.")]),
        Drug(id: .thiopental, phase: .third, name: "Thiopental", route: tr("IV"), dose: .perKg(1...3, max: nil), infusion: 3...5,
             rate: tr("Bolus, can be repeated"), isAlternative: true,
             cautions: [tr("Only when the others fail: severe hypotension, infections, very long half-life.")])
    ]

    /// What to do during the anaesthetic infusion.
    public static let infusionSteps = [
        tr("Titrate on continuous EEG: seizures stopped. Burst suppression is an option, its benefit is not proven."),
        tr("Keep the seizures controlled for 24–48 h."),
        tr("Then reduce slowly, for example halving the rate every 1–2 h."),
        tr("Continue the second-line drugs at full maintenance dose."),
        tr("Continue the EEG for at least 24 h after stopping the infusion.")
    ]
    public static let afterStop = tr("If the patient does not wake up, do not assume it is only sedation: seizures often continue on EEG without convulsions. EEG as soon as possible.")

    public static let guide = HelpGuide(
        howToElicit: [
            tr("Set the start of the seizure: the clock shows the step you should be at."),
            tr("Enter the weight to see the doses in mg."),
            tr("Record each drug when you give it: the time is saved.")
        ],
        whatCounts: [
            tr("Status epilepticus: a convulsive seizure of 5 minutes or more, or repeated seizures without recovery in between. Lasting damage is possible after 30 minutes."),
            tr("Refractory: continues after a benzodiazepine and one second-line drug at full dose."),
            tr("Super-refractory: continues or returns after 24 h of anaesthetic.")
        ],
        pitfalls: [
            tr("The most common error is a benzodiazepine dose that is too low."),
            tr("Focal seizures with preserved consciousness: avoid anaesthetics, add another non-sedating drug."),
            tr("Neuromuscular blockers hide the convulsions, not the seizure: EEG needed."),
            tr("The doses are for adults of 40 kg or more. Check the local protocol."),
            tr("In Italy several of these drugs are used off label for status epilepticus.")
        ],
        referenceIDs: ["aes2016", "lice2020", "rossetti2024", "kapur2019", "mullhi2025", "trinka2015", "silbergleit2012", "delorenzo1998", "dgn2022"])
}

public struct SeizurePayload: Codable, Sendable, Equatable {
    public struct Given: Codable, Sendable, Equatable, Identifiable {
        public var id = UUID()
        public var drug: Seizure.DrugID
        public var at: Date
        /// As shown when it was recorded, e.g. "4 mg".
        public var amount: String
        public init(drug: Seizure.DrugID, at: Date, amount: String) { self.drug = drug; self.at = at; self.amount = amount }
    }
    public var weight: Double?
    public var startedAt: Date?
    public var stoppedAt: Date?
    public var checks: Set<Seizure.Check> = []
    public var given: [Given] = []
    public init() {}

    public var isEmpty: Bool { self == SeizurePayload() }
    public var isWeightUnusable: Bool { weight.map { !Seizure.adultWeights.contains($0) } ?? false }

    /// Minutes from the start to the end of the seizure, or to `now`.
    public func minutes(at now: Date) -> Double? {
        startedAt.map { max(0, (stoppedAt ?? now).timeIntervalSince($0) / 60) }
    }
    public func phase(at now: Date) -> Seizure.Phase? { minutes(at: now).map(Seizure.Phase.at) }
    public func doses(_ id: Seizure.DrugID) -> [Given] { given.filter { $0.drug == id } }
    public func hasGiven(_ phase: Seizure.Phase) -> Bool { given.contains { Seizure.drug($0.drug)?.phase == phase } }
    public func canRecord(_ drug: Seizure.Drug) -> Bool { doses(drug.id).count < drug.maxDoses }
    /// A benzodiazepine and a second-line drug were given and the seizure goes on.
    public var isRefractory: Bool { stoppedAt == nil && hasGiven(.first) && hasGiven(.second) }

    public var summary: String {
        var parts: [String] = []
        if let startedAt, let stoppedAt {
            parts.append(trf("Seizure stopped after %d min", Int(max(0, stoppedAt.timeIntervalSince(startedAt) / 60).rounded())))
        } else {
            parts.append(tr(isRefractory ? "Refractory status epilepticus" : "Seizure in progress"))
        }
        if let weight, !isWeightUnusable { parts.append("\(weight.formatted(.number.precision(.fractionLength(0...1)))) kg") }
        parts += given.sorted { $0.at < $1.at }.map { g in
            // Time of day and minutes from the start of the seizure.
            let after = startedAt.map { Int((g.at.timeIntervalSince($0) / 60).rounded(.down)) }.flatMap { $0 >= 0 ? " (+\($0) min)" : nil } ?? ""
            // With the route: midazolam and diazepam can be given in more than one way.
            let drug = Seizure.drug(g.drug)
            let name = [drug?.name ?? g.drug.rawValue, drug?.route].compactMap { $0 }.joined(separator: " ")
            return "\(name) \(g.amount) \(g.at.formatted(date: .omitted, time: .shortened))\(after)"
        }
        return parts.joined(separator: " · ")
    }
}

// MARK: - 2HELPS2B

/// Risk of seizures from the first hour of EEG (Struck 2017, 2020).
public enum TwoHelps2B {
    public enum Item: String, Codable, CaseIterable, Sendable, Identifiable {
        case frequency, discharges, lateralized, plus, priorSeizure, birds
        public var id: String { rawValue }
        public var points: Int { self == .birds ? 2 : 1 }
        /// The letters of the acronym.
        public var letter: String {
            switch self {
            case .frequency: return "2H"
            case .discharges: return "E"
            case .lateralized: return "L"
            case .plus: return "P"
            case .priorSeizure: return "S"
            case .birds: return "2B"
            }
        }
        public var title: String {
            switch self {
            case .frequency: return tr("Frequency above 2 Hz")
            case .discharges: return tr("Sporadic epileptiform discharges")
            case .lateralized: return tr("LPD, BIPD or LRDA")
            case .plus: return tr("Plus features")
            case .priorSeizure: return tr("Previous seizure")
            case .birds: return tr("BIRDs")
            }
        }
        public var detail: String {
            switch self {
            case .frequency: return tr("Any rhythmic or periodic pattern faster than 2 Hz, except GRDA.")
            case .discharges: return tr("Isolated spikes or sharp waves.")
            case .lateralized: return tr("Lateralized or bilateral independent periodic discharges, or lateralized rhythmic delta.")
            case .plus: return tr("Rhythmic, fast or sharp activity on top of LPD, BIPD or LRDA.")
            case .priorSeizure: return tr("Known epilepsy, or a recent event that looked like a seizure.")
            case .birds: return tr("Brief potentially ictal rhythmic discharges.")
            }
        }
    }

    public enum Risk: Sendable {
        case low, medium, high
        public var title: String {
            switch self {
            case .low: return tr("Low risk")
            case .medium: return tr("Medium risk")
            case .high: return tr("High risk")
            }
        }
        public var monitoring: String {
            switch self {
            case .low: return tr("1 hour of EEG is enough")
            case .medium: return tr("EEG for at least 12 hours")
            case .high: return tr("EEG for at least 24 hours")
            }
        }
    }
    public static func risk(_ score: Int) -> Risk { score == 0 ? .low : score == 1 ? .medium : .high }
    /// Predicted risk of seizures, % (Struck 2017). 95 stands for "more than 95".
    public static func percent(_ score: Int) -> Int { [5, 12, 27, 50, 73, 88, 95][min(max(score, 0), 6)] }
    public static func percentText(_ score: Int) -> String {
        score <= 0 ? "< 5%" : score >= 6 ? "> 95%" : "\(percent(score))%"
    }

    public static let guide = HelpGuide(
        howToElicit: [
            tr("Record at least 1 hour of EEG."),
            tr("Have the trace read by someone trained in EEG."),
            tr("Tap what is present. If nothing is present, tap “None of these”.")
        ],
        whatCounts: Item.allCases.map { "\($0.letter) (\($0.points)): \($0.title). \($0.detail)" },
        pitfalls: [
            tr("Coma, sedation or periodic discharges: consider 48 hours or more, whatever the score."),
            tr("The score estimates the risk of seizures on EEG. It does not replace the reading of the trace."),
            tr("Seizures already seen on EEG: treat them, the score is not needed.")
        ],
        referenceIDs: ["struck2017", "struck2020", "herman2015a", "hirsch2021"])
}

public struct TwoHelps2BPayload: Codable, Sendable, Equatable {
    public private(set) var items: Set<TwoHelps2B.Item> = []
    /// "None of these" was tapped: the only way to a score of 0.
    public private(set) var noneConfirmed = false
    public init() {}

    /// "Plus" describes a feature of LPD, BIPD or LRDA: without them it cannot be present.
    public func isAvailable(_ item: TwoHelps2B.Item) -> Bool { item != .plus || items.contains(.lateralized) }
    public mutating func toggle(_ item: TwoHelps2B.Item) {
        guard isAvailable(item) else { return }
        if items.remove(item) == nil { items.insert(item); noneConfirmed = false }
        if !items.contains(.lateralized) { items.remove(.plus) }
    }
    public mutating func toggleNone() {
        noneConfirmed.toggle()
        if noneConfirmed { items = [] }
    }
    /// nil until something is tapped.
    public var score: Int? { items.isEmpty && !noneConfirmed ? nil : items.reduce(0) { $0 + $1.points } }
    public var summary: String {
        guard let s = score else { return tr("2HELPS2B incomplete") }
        return "2HELPS2B \(s) · \(TwoHelps2B.percentText(s)) · \(TwoHelps2B.risk(s).monitoring)"
    }
}

// MARK: - Continuous EEG: electrode placement

public enum CEEG {
    /// 10–20 system, current names.
    public enum Electrode: String, Codable, CaseIterable, Sendable, Identifiable {
        case fp1 = "Fp1", fp2 = "Fp2", f7 = "F7", f3 = "F3", fz = "Fz", f4 = "F4", f8 = "F8"
        case t7 = "T7", c3 = "C3", cz = "Cz", c4 = "C4", t8 = "T8"
        case p7 = "P7", p3 = "P3", pz = "Pz", p4 = "P4", p8 = "P8", o1 = "O1", o2 = "O2"
        public var id: String { rawValue }

        /// Name in the older version of the system, still printed on many caps.
        public var oldName: String? {
            switch self {
            case .t7: return "T3"
            case .t8: return "T4"
            case .p7: return "T5"
            case .p8: return "T6"
            default: return nil
            }
        }
        public var step: Step {
            switch self {
            case .fz, .cz, .pz: return .midline
            case .t7, .c3, .c4, .t8: return .earToEar
            case .fp1, .fp2, .f7, .f8, .p7, .p8, .o1, .o2: return .circumference
            case .f3, .f4, .p3, .p4: return .between
            }
        }
        public var region: String {
            switch self {
            case .fp1, .fp2: return tr("Frontopolar")
            case .f7, .f8, .f3, .f4, .fz: return tr("Frontal")
            case .t7, .t8, .p7, .p8: return tr("Temporal")
            case .c3, .c4, .cz: return tr("Central")
            case .p3, .p4, .pz: return tr("Parietal")
            case .o1, .o2: return tr("Occipital")
            }
        }
        /// Odd numbers on the left, even on the right, z on the midline.
        public var side: TCCD.Side? {
            guard let n = rawValue.last?.wholeNumberValue else { return nil }
            return n.isMultiple(of: 2) ? .right : .left
        }
        /// Head seen from above: centre 0,0; nasion at y = 1; the patient's left is at x < 0, as on every EEG diagram
        /// (the opposite of CT and of the Doppler map).
        public var position: (x: Double, y: Double) {
            func ring(_ degrees: Double) -> (x: Double, y: Double) {
                let a = degrees * .pi / 180
                return (0.8 * sin(a), 0.8 * cos(a))
            }
            let at: (x: Double, y: Double)
            switch self {
            case .fp1, .fp2: at = ring(18)
            case .f7, .f8: at = ring(54)
            case .t7, .t8: at = ring(90)
            case .p7, .p8: at = ring(126)
            case .o1, .o2: at = ring(162)
            case .f3, .f4: at = (0.34, 0.42)
            case .c3, .c4: at = (0.4, 0)
            case .p3, .p4: at = (0.34, -0.42)
            case .fz: at = (0, 0.4)
            case .cz: at = (0, 0)
            case .pz: at = (0, -0.4)
            }
            return side == .left ? (-at.x, at.y) : at
        }
        /// Percent of the measured line, from its start (nasion, ear, or Fpz). nil = placed halfway between neighbours.
        public var percent: Int? {
            switch self {
            case .fz: return 30
            case .cz: return 50
            case .pz: return 70
            case .t7, .t8: return 10
            case .c3, .c4: return 30
            case .fp1, .fp2: return 5
            case .f7, .f8: return 15
            case .p7, .p8: return 35
            case .o1, .o2: return 45
            case .f3, .f4, .p3, .p4: return nil
            }
        }
        public var place: String {
            switch self {
            case .fz, .cz, .pz: return trf("%d%% of the line from nasion to inion", percent ?? 0)
            case .t7, .c3: return trf("%d%% of the line from ear to ear, starting from the left ear", percent ?? 0)
            case .t8, .c4: return trf("%d%% of the line from ear to ear, starting from the right ear", percent ?? 0)
            case .fp1, .fp2, .f7, .f8, .p7, .p8, .o1, .o2:
                return trf("%d%% of the head circumference, starting from the forehead midline (Fpz)", percent ?? 0)
            case .f3: return tr("Halfway between Fp1 and C3")
            case .f4: return tr("Halfway between Fp2 and C4")
            case .p3: return tr("Halfway between O1 and C3")
            case .p4: return tr("Halfway between O2 and C4")
            }
        }
    }

    public enum Montage: String, Codable, CaseIterable, Sendable, Identifiable {
        case full, reduced
        public var id: String { rawValue }
        public var title: String {
            switch self {
            case .full: return tr("Full")
            case .reduced: return tr("Reduced")
            }
        }
        public var electrodes: [Electrode] {
            switch self {
            case .full: return Electrode.allCases
            case .reduced: return [.fp1, .fp2, .f7, .f8, .t7, .t8, .p7, .p8, .o1, .o2]
            }
        }
        public var steps: [Step] { self == .full ? Step.allCases : Step.allCases.filter { $0 != .between } }
        public var note: String {
            switch self {
            case .full: return tr("Standard for continuous EEG: at least 16 electrodes.")
            case .reduced: return tr("Quick start only: it can miss midline and parasagittal seizures. Change to the full set as soon as possible.")
            }
        }
    }

    public enum Step: String, Codable, CaseIterable, Sendable, Identifiable {
        case midline, earToEar, circumference, between, finish
        public var id: String { rawValue }
        public var title: String {
            switch self {
            case .midline: return tr("Front–back")
            case .earToEar: return tr("Ear–ear")
            case .circumference: return tr("Around")
            case .between: return tr("Between")
            case .finish: return tr("Reference")
            }
        }
        public var instruction: String {
            switch self {
            case .midline: return tr("Measure from the nasion (hollow above the nose) to the inion (bump at the back of the skull), over the top of the head.")
            case .earToEar: return tr("Measure from the hollow in front of one ear to the other, passing over Cz.")
            case .circumference: return tr("Measure around the head through Fpz, T7, Oz and T8.")
            case .between: return tr("No measuring: each one is halfway between two electrodes already placed.")
            case .finish: return tr("Reference between Cz and Pz. Ground where the manufacturer indicates.")
            }
        }
        /// Tape measure, cm: outside this range it is a typing error or the wrong line.
        public var plausible: ClosedRange<Double>? {
            switch self {
            case .midline, .earToEar: return 25...45
            case .circumference: return 45...70
            case .between, .finish: return nil
            }
        }
    }

    public struct Mark: Identifiable, Sendable, Equatable {
        public let name: String
        public let percent: Int
        public var id: String { name }
        public func distance(_ total: Double) -> Double { total * Double(percent) / 100 }
    }
    /// Points along the measured line, from its start. Fpz and Oz are skin marks only.
    public static func marks(_ step: Step) -> [Mark] {
        switch step {
        case .midline: return [.init(name: "Fpz", percent: 10), .init(name: "Fz", percent: 30), .init(name: "Cz", percent: 50), .init(name: "Pz", percent: 70), .init(name: "Oz", percent: 90)]
        case .earToEar: return [.init(name: "T7", percent: 10), .init(name: "C3", percent: 30), .init(name: "Cz", percent: 50), .init(name: "C4", percent: 70), .init(name: "T8", percent: 90)]
        case .circumference: return [.init(name: "Fp1/Fp2", percent: 5), .init(name: "F7/F8", percent: 15), .init(name: "T7/T8", percent: 25), .init(name: "P7/P8", percent: 35), .init(name: "O1/O2", percent: 45)]
        case .between, .finish: return []
        }
    }

    public static let checks = [
        tr("Clean and abrade the skin gently, then fix with paste or collodion."),
        tr("Impedance below 10 kΩ and similar in all electrodes. Below 0.1 kΩ suspect a short circuit."),
        tr("Craniotomy, drain or wound: move the electrode and its twin on the other side by the same distance, and write it down."),
        tr("Every day: impedance, and skin under the electrodes, above all at the back of the head.")
    ]

    public static let guide = HelpGuide(
        howToElicit: [
            tr("Mark the points with a skin pencil before fixing the electrodes."),
            tr("Odd numbers are on the left, even numbers on the right, z on the midline."),
            tr("T7, T8, P7 and P8 are the old T3, T4, T5 and T6.")
        ],
        whatCounts: [
            tr("When: no recovery after a seizure, unexplained altered consciousness, acute brain injury with altered consciousness, neuromuscular blockade with risk of seizures, status epilepticus under anaesthetic."),
            tr("Start as soon as possible, for at least 24 hours. 48 hours or more with coma, sedation or periodic discharges. See the 2HELPS2B score."),
            tr("Reduced set: 10 electrodes detected seizures well in one study (Westover 2020). With electrodes only below the hairline about half of the patients with seizures were missed (Tanner 2014).")
        ],
        pitfalls: [
            tr("Muscle, sweat, ventilator, pumps and nursing care cause artefacts: note the time of each manoeuvre, use video if available."),
            tr("Needle electrodes are not recommended for long recordings."),
            tr("The IFCN recommends 25 electrodes, adding the lower temporal row, when possible.")
        ],
        referenceIDs: ["herman2015a", "herman2015b", "seeck2017", "sinha2016", "westover2020", "tanner2014"])
}

public struct CEEGPayload: Codable, Sendable, Equatable {
    public var montage = CEEG.Montage.full
    /// Tape measures, cm, by step.
    public var lengths: [String: Double] = [:]
    /// Displaced electrodes, skull defects.
    public var notes = ""
    public init() {}

    public subscript(_ step: CEEG.Step) -> Double? {
        get { lengths[step.rawValue] }
        set { lengths[step.rawValue] = newValue }
    }
    public func isImplausible(_ step: CEEG.Step) -> Bool {
        guard let v = self[step], let ok = step.plausible else { return false }
        return !ok.contains(v)
    }
    /// cm from the start of the line, nil without a usable measure.
    public func distance(_ mark: CEEG.Mark, _ step: CEEG.Step) -> Double? {
        guard let v = self[step], !isImplausible(step) else { return nil }
        return mark.distance(v)
    }
    public var summary: String {
        var s = trf("Continuous EEG, %d electrodes", montage.electrodes.count)
        let note = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !note.isEmpty { s += " · \(note)" }
        return s
    }
}

// MARK: - References

public enum EpilepsyReferences {
    public static let all: [Reference] = [
        Reference(id: "aes2016", citation: "Glauser T, Shinnar S, Gloss D, et al. Evidence-based guideline: treatment of convulsive status epilepticus in children and adults. American Epilepsy Society. Epilepsy Curr. 2016;16(1):48-61.",
                  doi: "10.5698/1535-7597-16.1.48", status: .verified, note: "Text and treatment chart read online: time windows, doses and maximum doses."),
        Reference(id: "lice2020", citation: "Minicucci F, Ferlisi M, Brigo F, et al. Management of status epilepticus in adults. Position paper of the Italian League against Epilepsy. Epilepsy Behav. 2020;102:106675.",
                  doi: "10.1016/j.yebeh.2019.106675", status: .verified, note: "Read on the LICE website: lacosamide, phenytoin, anaesthetics, weaning, off-label use in Italy."),
        Reference(id: "kapur2019", citation: "Kapur J, Elm J, Chamberlain JM, et al. Randomized trial of three anticonvulsant medications for status epilepticus (ESETT). N Engl J Med. 2019;381(22):2103-2113.",
                  doi: "10.1056/NEJMoa1905795", status: .verified, note: "Seizures stopped in 47% with levetiracetam, 45% with fosphenytoin, 46% with valproate. Infusion in 10 minutes."),
        Reference(id: "mullhi2025", citation: "Mullhi R, Hayton T, Midgley-Hunt A, et al. Guidance for: the acute management of status epilepticus in adult patients. J Intensive Care Soc. 2025;26(2):249-262.",
                  doi: "10.1177/17511437251321338", status: .partiallyVerified, note: "Text read; the dose tables are images and were not read."),
        Reference(id: "rossetti2024", citation: "Rossetti AO, Claassen J, Gaspard N. Status epilepticus in the ICU. Intensive Care Med. 2024;50(1):1-16.",
                  doi: "10.1007/s00134-023-07263-w", status: .partiallyVerified, note: "Flowchart read as reproduced in the NICU 2025 notes: brivaracetam, phenytoin, anaesthetics. Its clonazepam dose looks like a misprint and is not used."),
        Reference(id: "delorenzo1998", citation: "DeLorenzo RJ, Waterhouse EJ, Towne AR, et al. Persistent nonconvulsive status epilepticus after the control of convulsive status epilepticus. Epilepsia. 1998;39(8):833-840.",
                  doi: "10.1111/j.1528-1157.1998.tb01177.x", status: .verified, note: "Abstract read: EEG needed after the convulsions stop."),
        Reference(id: "dgn2022", citation: "Rosenow F, Weber J, for the DGN and ÖGN. S2k guidelines: status epilepticus in adulthood [German]. Nervenarzt. 2021;92(10):1002-1030. AWMF 030-079, version 2022.",
                  doi: "10.1007/s00115-020-01036-2", status: .verified, note: "Read on awmf.org: IV midazolam 0.2 mg/kg, max 10 mg per bolus, repeated once after about 5 min; same doses as the app for lorazepam and diazepam."),
        Reference(id: "trinka2015", citation: "Trinka E, Cock H, Hesdorffer D, et al. A definition and classification of status epilepticus. Report of the ILAE Task Force. Epilepsia. 2015;56(10):1515-1523.",
                  doi: "10.1111/epi.13121", status: .verified, note: "Abstract read: 5 and 30 minutes for convulsive status."),
        Reference(id: "silbergleit2012", citation: "Silbergleit R, Durkalski V, Lowenstein D, et al. Intramuscular versus intravenous therapy for prehospital status epilepticus (RAMPART). N Engl J Med. 2012;366(7):591-600.",
                  doi: "10.1056/NEJMoa1107494", status: .verified, note: "Abstract read: IM midazolam at least as effective as IV lorazepam."),
        Reference(id: "struck2017", citation: "Struck AF, Ustun B, Ruiz AR, et al. Association of an electroencephalography-based risk score with seizure probability in hospitalized patients. JAMA Neurol. 2017;74(12):1419-1424.",
                  doi: "10.1001/jamaneurol.2017.2459", status: .verified, note: "Abstract read: items, points and risk by score."),
        Reference(id: "struck2020", citation: "Struck AF, Tabaeizadeh M, Schmitt SE, et al. Assessment of the validity of the 2HELPS2B score for inpatient seizure risk prediction. JAMA Neurol. 2020;77(4):500-507.",
                  doi: "10.1001/jamaneurol.2019.4656", status: .verified, note: "Definitions of the items and EEG duration: 1, 12 and 24 hours."),
        Reference(id: "herman2015a", citation: "Herman ST, Abend NS, Bleck TP, et al. Consensus statement on continuous EEG in critically ill adults and children, part I: indications. J Clin Neurophysiol. 2015;32(2):87-95.",
                  doi: "10.1097/WNP.0000000000000166", status: .verified, note: "Indications and duration read in the full text."),
        Reference(id: "herman2015b", citation: "Herman ST, Abend NS, Bleck TP, et al. Consensus statement on continuous EEG in critically ill adults and children, part II: personnel, technical specifications, and clinical practice. J Clin Neurophysiol. 2015;32(2):96-108.",
                  doi: "10.1097/WNP.0000000000000165", status: .verified, note: "Electrode number, impedance, skull defects and daily checks read in the full text."),
        Reference(id: "seeck2017", citation: "Seeck M, Koessler L, Bast T, et al. The standardized EEG electrode array of the IFCN. Clin Neurophysiol. 2017;128(10):2070-2077.",
                  doi: "10.1016/j.clinph.2017.06.254", status: .verified, note: "Landmarks and percentages read in the full text."),
        Reference(id: "sinha2016", citation: "Sinha SR, Sullivan L, Sabau D, et al. ACNS Guideline 1: minimum technical requirements for performing clinical electroencephalography. J Clin Neurophysiol. 2016;33(4):303-307.",
                  doi: "10.1097/WNP.0000000000000308", status: .verified, note: "Reference, ground and impedance limits read in the full text."),
        Reference(id: "westover2020", citation: "Westover MB, Gururangan K, Markert MS, et al. Diagnostic value of electroencephalography with ten electrodes in critically ill patients. Neurocrit Care. 2020;33(2):479-490.",
                  doi: "10.1007/s12028-019-00911-4", status: .verified, note: "10 electrodes around the head, compared with the full set."),
        Reference(id: "tanner2014", citation: "Tanner AE, Särkelä MO, Virtanen J, et al. Application of subhairline EEG montage in intensive care unit: comparison with full montage. J Clin Neurophysiol. 2014;31(3):181-186.",
                  doi: "10.1097/WNP.0000000000000049", status: .verified, note: "Abstract read: sensitivity 0.54 for seizures."),
        Reference(id: "hirsch2021", citation: "Hirsch LJ, Fong MWK, Leitinger M, et al. American Clinical Neurophysiology Society's standardized critical care EEG terminology: 2021 version. J Clin Neurophysiol. 2021;38(1):1-29.",
                  doi: "10.1097/WNP.0000000000000806", status: .partiallyVerified, note: "Citation checked; terms used as in Struck 2020.")
    ]
}
