import Foundation

/// Every evaluation the app offers is an "assessment module". New modules (e.g. TCCD) are added by
/// registering a descriptor here and adding one SwiftUI entry view; stored assessments keep the module id
/// and a versioned JSON payload, so no data-model migration is needed for a new module.
public enum AssessmentModuleID: String, Codable, CaseIterable, Sendable {
    case gcs
    case four
    case crsrFast
    case nihss
    case ichScore
    case sedationDelirium
    case postAnoxic
    /// Transcranial colour-coded duplex/Doppler. Reserved, not implemented yet.
    case tccd
}

public enum ModuleSection: String, Sendable, CaseIterable {
    case consciousness = "Consciousness"
    case pathology = "Pathology scores"
    case future = "Coming later"
}

public struct AssessmentModuleDescriptor: Identifiable, Sendable {
    public let id: AssessmentModuleID
    public var section: ModuleSection {
        switch id {
        case .gcs, .four, .crsrFast, .sedationDelirium: return .consciousness
        case .nihss, .ichScore, .postAnoxic: return .pathology
        case .tccd: return .future
        }
    }
    public let title: String
    public let subtitle: String
    public let isAvailable: Bool
    public let payloadVersion: Int
    public let referenceIDs: [String]
}

public enum ModuleRegistry {
    public static let modules: [AssessmentModuleDescriptor] = [
        .init(id: .crsrFast, title: "CRS-R FAST", subtitle: "Is the patient conscious? (~6–10 min)", isAvailable: true, payloadVersion: 1, referenceIDs: ["bodien2023"]),
        .init(id: .gcs, title: "Glasgow Coma Scale", subtitle: "E, V, M with NT and GCS-P", isAvailable: true, payloadVersion: 1, referenceIDs: ["teasdale2014"]),
        .init(id: .four, title: "FOUR Score", subtitle: "Eye, Motor, Brainstem, Respiration", isAvailable: true, payloadVersion: 1, referenceIDs: ["wijdicks2005"]),
        .init(id: .sedationDelirium, title: "RASS + CAM-ICU", subtitle: "Sedation and delirium – confounder check", isAvailable: true, payloadVersion: 1, referenceIDs: ["sessler2002", "ely2001"]),
        .init(id: .nihss, title: "NIHSS", subtitle: "NIH Stroke Scale, 0–42", isAvailable: true, payloadVersion: 1, referenceIDs: ["brott1989", "nihssItalian"]),
        .init(id: .ichScore, title: "ICH score", subtitle: "Intracerebral haemorrhage grading, 0–6", isAvailable: true, payloadVersion: 1, referenceIDs: ["hemphill2001"]),
        .init(id: .postAnoxic, title: "Post-anoxic coma", subtitle: "ERC-ESICM 2025 prognostication checklist", isAvailable: true, payloadVersion: 1, referenceIDs: ["nolan2025"]),
        .init(id: .tccd, title: "TCCD", subtitle: "Transcranial colour-coded Doppler – coming later", isAvailable: false, payloadVersion: 0, referenceIDs: [])
    ]
}

// MARK: - Payloads (stored as JSON in the local database)

public struct GCSPayload: Codable, Sendable, Equatable {
    public var eye: Int?
    public var verbal: Int?
    public var motor: Int?
    public var pupils: GCS.PupilReactivity?
    public init(eye: Int? = nil, verbal: Int? = nil, motor: Int? = nil, pupils: GCS.PupilReactivity? = nil) {
        self.eye = eye; self.verbal = verbal; self.motor = motor; self.pupils = pupils
    }
    public var total: Int? { GCS.total(eye: eye, verbal: verbal, motor: motor) }
    public var summary: String {
        var s = GCS.notation(eye: eye, verbal: verbal, motor: motor)
        if let t = total { s += " = \(t)" }
        if let p = GCS.gcsP(total: total, pupils: pupils) { s += " · GCS-P \(p)" }
        return s
    }
}

public struct FOURPayload: Codable, Sendable, Equatable {
    public var e: Int?, m: Int?, b: Int?, r: Int?
    public init(e: Int? = nil, m: Int? = nil, b: Int? = nil, r: Int? = nil) { self.e = e; self.m = m; self.b = b; self.r = r }
    public var total: Int? { FOUR.total(e: e, m: m, b: b, r: r) }
    public var summary: String {
        func c(_ p: String, _ v: Int?) -> String { "\(p)\(v.map(String.init) ?? "–")" }
        var s = [c("E", e), c("M", m), c("B", b), c("R", r)].joined(separator: " ")
        if let t = total { s += " = \(t)/16" }
        return s
    }
}

public struct CRSRFastPayload: Codable, Sendable, Equatable {
    public var session: FastSession
    public var confounders: Set<Confounder>
    /// Resting posture per limb, as on the record form (RUE, LUE, RLE, LLE).
    public var restingPosture: [String: String]
    /// Spontaneous behaviours during baseline observation (eye opening, visual tracking, active movements).
    public var spontaneousBehaviours: [String: String]
    /// Psychoactive medications / paralytics: name, dose, time given, time lifted (free text).
    public var medications: String
    public var arousalFacilitationCount: Int
    public var completionCode: CompletionCode?
    /// RASS at the time of the exam (optional), used for a sedation/arousal advisory.
    public var rass: Int?
    public var cmd: CMDStatus
    public var notes: String
    public init(session: FastSession = FastSession(), confounders: Set<Confounder> = [],
                restingPosture: [String: String] = [:], spontaneousBehaviours: [String: String] = [:],
                medications: String = "", arousalFacilitationCount: Int = 0, completionCode: CompletionCode? = nil,
                cmd: CMDStatus = .notAssessed, notes: String = "") {
        self.session = session; self.confounders = confounders; self.restingPosture = restingPosture
        self.spontaneousBehaviours = spontaneousBehaviours; self.medications = medications
        self.arousalFacilitationCount = arousalFacilitationCount; self.completionCode = completionCode
        self.cmd = cmd; self.notes = notes
    }
    public var classification: Classification {
        let c = DoCClassifier.classify(session: session, confounders: confounders, cmd: cmd)
        var extra: [String] = []
        if let code = completionCode, !code.isValid {
            extra.append("Completion code \(code.rawValue): the examination is not a valid complete CRSR-FAST.")
        }
        if let r = rass {
            if r <= -3 && confounders.contains(.psychoactiveNotLifted) {
                extra.append("RASS \(r) with psychoactive drugs not lifted: low responsiveness may be drug-induced. Reduce sedation if safe and repeat.")
            } else if r <= -3 {
                extra.append("RASS \(r): check that no sedative or analgesic is contributing before interpreting the result.")
            }
            if r >= 2 { extra.append("RASS +\(r): agitation may prevent valid testing; consider delirium (CAM-ICU).") }
        }
        guard !extra.isEmpty else { return c }
        return Classification(fastConscious: c.fastConscious, category: c.category, advisories: extra + c.advisories)
    }
}

/// Placeholder for the future TCCD module, so the storage format is defined from day one.
/// Fields are indicative only and will be specified with the clinical lead.
public struct TCCDPayload: Codable, Sendable, Equatable {
    public struct VesselMeasurement: Codable, Sendable, Equatable {
        public var vessel: String        // e.g. "MCA M1 right"
        public var psv: Double?          // cm/s
        public var edv: Double?          // cm/s
        public var mfv: Double?          // cm/s
        public var pulsatilityIndex: Double?
    }
    public var measurements: [VesselMeasurement] = []
    public var notes: String = ""
}

public struct NIHSSPayload: Codable, Sendable, Equatable {
    /// Item id → score; nil value = UN (not testable).
    public var scores: [String: Int?] = [:]
    public var notes: String = ""
    public init() {}
    public var total: Int? {
        guard NIHSS.items.allSatisfy({ scores.keys.contains($0.id) }) else { return nil }
        return scores.values.compactMap { $0 }.reduce(0, +)
    }
    public var summary: String {
        guard let t = total else { return "NIHSS incomplete" }
        return "NIHSS \(t) – \(NIHSS.severity(t))"
    }
}

public struct ICHScorePayload: Codable, Sendable, Equatable {
    public var input = ICHScoreInput()
    public init() {}
    public var summary: String { "ICH score \(input.score)/6" }
}
