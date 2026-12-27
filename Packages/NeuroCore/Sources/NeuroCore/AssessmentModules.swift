import Foundation

/// Every evaluation the app offers is an "assessment module". New modules are added by
/// registering a descriptor here and adding one SwiftUI entry view; stored assessments keep the module id
/// and a versioned JSON payload, so no data-model migration is needed for a new module.
public enum AssessmentModuleID: String, Codable, CaseIterable, Sendable {
    case gcs
    case four
    case crsrFast
    case nihss
    case strokeBP
    case ichScore
    case sedationDelirium
    case postAnoxic
    case modifiedFisher
    case isncsci
    case brainDeath
    /// Transcranial colour-coded Doppler.
    case tccd
    case seizure
    case twoHelps2b
    case ceeg
    case esus
    case antithrombotics
}

public enum ModuleSection: String, Sendable, CaseIterable {
    case consciousness = "Consciousness"
    case pathology = "Pathologies"
    case doppler = "Transcranial Doppler"
    case brainDeath = "Brain death"
    case surgery = "Surgery"
    public var title: String { tr(rawValue) }
    /// What the tile on the main page contains.
    public var subtitle: String {
        switch self {
        case .consciousness: return tr("CRS-R FAST, GCS, FOUR, RASS + CAM-ICU")
        case .pathology: return tr("Stroke, haemorrhage, spinal cord, post-anoxic coma, epilepsy")
        case .doppler: return tr("Arteries, vasospasm, nICP, optic nerve")
        case .brainDeath: return tr("International or Italy (DM 11/04/2008)")
        case .surgery: return tr("Anticoagulants and antiplatelets: reverse or stop")
        }
    }
}

/// Tiles of the "Pathologies" submenu: named by disease, with the score underneath.
/// A pathology with more than one module opens a submenu.
public enum Pathology: String, Sendable, CaseIterable, Identifiable {
    case stroke, intracerebralHaemorrhage, subarachnoidHaemorrhage, spinalCordInjury, postAnoxicComa, epilepsy
    public var id: String { rawValue }
    public var modules: [AssessmentModuleID] {
        switch self {
        case .stroke: return [.nihss, .strokeBP, .esus]
        case .intracerebralHaemorrhage: return [.ichScore]
        case .subarachnoidHaemorrhage: return [.modifiedFisher]
        case .spinalCordInjury: return [.isncsci]
        case .postAnoxicComa: return [.postAnoxic]
        case .epilepsy: return [.seizure, .twoHelps2b, .ceeg]
        }
    }
    public var title: String {
        switch self {
        case .stroke: return tr("Stroke")
        case .intracerebralHaemorrhage: return tr("Intracerebral haemorrhage")
        case .subarachnoidHaemorrhage: return tr("Subarachnoid haemorrhage")
        case .spinalCordInjury: return tr("Spinal cord injury")
        case .postAnoxicComa: return tr("Post-anoxic coma")
        case .epilepsy: return tr("Epilepsy")
        }
    }
    public var subtitle: String {
        switch self {
        case .stroke: return tr("NIHSS, blood pressure, ESUS and RoPE")
        case .intracerebralHaemorrhage: return tr("ICH score, 0–6")
        case .subarachnoidHaemorrhage: return tr("Modified Fisher scale, 0–4")
        case .spinalCordInjury: return tr("ASIA / ISNCSCI: levels and AIS A–E")
        case .postAnoxicComa: return tr("ERC-ESICM 2025 prognostication checklist")
        case .epilepsy: return tr("Status epilepticus, 2HELPS2B, continuous EEG")
        }
    }
}

public struct AssessmentModuleDescriptor: Identifiable, Sendable {
    public let id: AssessmentModuleID
    public var section: ModuleSection {
        switch id {
        case .gcs, .four, .crsrFast, .sedationDelirium: return .consciousness
        case .nihss, .strokeBP, .ichScore, .modifiedFisher, .isncsci, .postAnoxic, .seizure, .twoHelps2b, .ceeg, .esus: return .pathology
        case .brainDeath: return .brainDeath
        case .tccd: return .doppler
        case .antithrombotics: return .surgery
        }
    }
    public let title: String
    public let subtitle: String
    public let isAvailable: Bool
    public let payloadVersion: Int
    public let referenceIDs: [String]
}

public enum ModuleRegistry {
    public static func descriptor(_ id: AssessmentModuleID) -> AssessmentModuleDescriptor? { modules.first { $0.id == id } }

    public static let modules: [AssessmentModuleDescriptor] = [
        .init(id: .crsrFast, title: "CRS-R FAST", subtitle: tr("Is the patient conscious? (~6–10 min)"), isAvailable: true, payloadVersion: 1, referenceIDs: ["bodien2023"]),
        .init(id: .gcs, title: "Glasgow Coma Scale", subtitle: tr("E, V, M with NT and GCS-P"), isAvailable: true, payloadVersion: 1, referenceIDs: ["teasdale2014"]),
        .init(id: .four, title: "FOUR Score", subtitle: tr("Eye, Motor, Brainstem, Respiration"), isAvailable: true, payloadVersion: 1, referenceIDs: ["wijdicks2005"]),
        .init(id: .sedationDelirium, title: "RASS + CAM-ICU", subtitle: tr("Sedation and delirium – confounder check"), isAvailable: true, payloadVersion: 1, referenceIDs: ["sessler2002", "ely2001", "camIcuItalian"]),
        .init(id: .nihss, title: "NIHSS", subtitle: tr("NIH Stroke Scale, 0–42"), isAvailable: true, payloadVersion: 1, referenceIDs: ["brott1989", "nihssItalian"]),
        .init(id: .strokeBP, title: tr("Stroke: blood pressure"), subtitle: tr("Target by thrombolysis, thrombectomy and TICI"), isAvailable: true, payloadVersion: 1, referenceIDs: ["sandset2026", "prabhakaran2026"]),
        .init(id: .ichScore, title: "ICH score", subtitle: tr("Intracerebral haemorrhage grading, 0–6"), isAvailable: true, payloadVersion: 1, referenceIDs: ["hemphill2001"]),
        .init(id: .modifiedFisher, title: tr("Modified Fisher scale"), subtitle: tr("SAH on CT, grade 0–4 (vasospasm risk)"), isAvailable: true, payloadVersion: 1, referenceIDs: ["frontera2006"]),
        .init(id: .isncsci, title: tr("ASIA / ISNCSCI"), subtitle: tr("Spinal cord injury: levels and AIS A–E"), isAvailable: true, payloadVersion: 1, referenceIDs: ["rupp2021", "isncsciItalian"]),
        .init(id: .postAnoxic, title: tr("Post-anoxic coma"), subtitle: tr("ERC-ESICM 2025 prognostication checklist"), isAvailable: true, payloadVersion: 1, referenceIDs: ["nolan2025"]),
        .init(id: .brainDeath, title: tr("Brain death criteria"), subtitle: tr("International or Italy (DM 11/04/2008)"), isAvailable: true, payloadVersion: 1, referenceIDs: ["greer2023", "dm2008"]),
        .init(id: .tccd, title: "TCCD", subtitle: tr("Circle of Willis, vasospasm, nICP, optic nerve, circulatory arrest"), isAvailable: true, payloadVersion: 1, referenceIDs: ["siro2026", "schiro2022", "robba2025"]),
        .init(id: .seizure, title: tr("Seizure and status epilepticus"), subtitle: tr("Clock, steps and drug doses by weight"), isAvailable: true, payloadVersion: 1, referenceIDs: ["aes2016", "lice2020"]),
        .init(id: .twoHelps2b, title: "2HELPS2B", subtitle: tr("Risk of seizures from 1 hour of EEG, 0–7"), isAvailable: true, payloadVersion: 1, referenceIDs: ["struck2017", "struck2020"]),
        .init(id: .ceeg, title: tr("Continuous EEG"), subtitle: tr("Where to place the electrodes"), isAvailable: true, payloadVersion: 1, referenceIDs: ["seeck2017", "herman2015b"]),
        .init(id: .esus, title: tr("ESUS and RoPE score"), subtitle: tr("Stroke of undetermined source, patent foramen ovale"), isAvailable: true, payloadVersion: 1, referenceIDs: ["hart2014", "kent2013", "kent2021"]),
        .init(id: .antithrombotics, title: tr("Anticoagulants and antiplatelets"), subtitle: tr("Urgent reversal, or when to stop before elective surgery"), isAvailable: true, payloadVersion: 1, referenceIDs: ["nicuCoagulation2025", "rossaint2023", "frontera2016"])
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
        if let p = GCS.gcsP(total: total, pupils: pupils) { s += trf(" · GCS-P %d", p) }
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
    public var baseline = BaselineObservation()
    public var trials = FastTrials()
    public var posture: [String: LimbPosture] = [:]
    /// RASS at the time of the exam (optional), used for a sedation/arousal advisory.
    public var rass: Int?
    /// Chart checked / team asked about confounders before the exam.
    public var chartChecked = false
    /// Examiner introduced themself and the team confirmed it is a good time to examine.
    public var introduced = false
    /// After arousal facilitation at the end of baseline, the patient looked more alert.
    public var moreAlertBeforeItems: Bool?
    /// Exam start and duration (serial assessments).
    public var startedAt: Date?
    public var durationSeconds: Int?
    public var cmd: CMDStatus
    public var notes: String
    public init(session: FastSession = FastSession(), confounders: Set<Confounder> = [],
                restingPosture: [String: String] = [:], spontaneousBehaviours: [String: String] = [:],
                medications: String = "", arousalFacilitationCount: Int = 0, completionCode: CompletionCode? = nil,
                cmd: CMDStatus = .notAssessed, notes: String = "") {
        self.session = session; self.confounders = confounders; self.restingPosture = restingPosture
        self.spontaneousBehaviours = spontaneousBehaviours; self.medications = medications
        self.arousalFacilitationCount = arousalFacilitationCount; self.completionCode = completionCode
        self.rass = nil
        self.cmd = cmd; self.notes = notes
    }
    private enum CodingKeys: String, CodingKey {
        case session, confounders, restingPosture, spontaneousBehaviours, medications, arousalFacilitationCount,
             completionCode, baseline, trials, posture, rass, chartChecked, introduced, moreAlertBeforeItems, startedAt, durationSeconds, cmd, notes
    }
    /// Tolerant decoding: records saved by earlier versions (without baseline/trials/posture/rass) still open.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        session = try c.decodeIfPresent(FastSession.self, forKey: .session) ?? FastSession()
        confounders = try c.decodeIfPresent(Set<Confounder>.self, forKey: .confounders) ?? []
        restingPosture = try c.decodeIfPresent([String: String].self, forKey: .restingPosture) ?? [:]
        spontaneousBehaviours = try c.decodeIfPresent([String: String].self, forKey: .spontaneousBehaviours) ?? [:]
        medications = try c.decodeIfPresent(String.self, forKey: .medications) ?? ""
        arousalFacilitationCount = try c.decodeIfPresent(Int.self, forKey: .arousalFacilitationCount) ?? 0
        completionCode = try c.decodeIfPresent(CompletionCode.self, forKey: .completionCode)
        baseline = try c.decodeIfPresent(BaselineObservation.self, forKey: .baseline) ?? BaselineObservation()
        trials = try c.decodeIfPresent(FastTrials.self, forKey: .trials) ?? FastTrials()
        posture = try c.decodeIfPresent([String: LimbPosture].self, forKey: .posture) ?? [:]
        rass = try c.decodeIfPresent(Int.self, forKey: .rass)
        chartChecked = try c.decodeIfPresent(Bool.self, forKey: .chartChecked) ?? false
        introduced = try c.decodeIfPresent(Bool.self, forKey: .introduced) ?? false
        moreAlertBeforeItems = try c.decodeIfPresent(Bool.self, forKey: .moreAlertBeforeItems)
        startedAt = try c.decodeIfPresent(Date.self, forKey: .startedAt)
        durationSeconds = try c.decodeIfPresent(Int.self, forKey: .durationSeconds)
        cmd = try c.decodeIfPresent(CMDStatus.self, forKey: .cmd) ?? .notAssessed
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
    }
    /// Re-derives item results from the tap-recorded trials (manual criteria). "Can't test" and an
    /// explicit "not observed" (absent) are kept while trials are still undecided.
    public mutating func applyTrials() {
        for item in CRSRFast.allItems {
            let current = session.result(for: item)
            if current == .unableToTest { continue }
            if let d = trials.derived(item) {
                session.results[item.id] = d
            } else if current == .present {
                session.results[item.id] = .notTested
            }
        }
        if let eyes = baseline.eyeOpening, session.arousal == .notRecorded || session.arousal != eyes.arousal {
            session.arousal = eyes.arousal
        }
    }

    public var classification: Classification {
        let c = DoCClassifier.classify(session: session, confounders: confounders, cmd: cmd)
        var extra: [String] = []
        if let code = completionCode, !code.isValid {
            extra.append(trf("Completion code %@: the examination is not a valid complete CRSR-FAST.", code.rawValue))
        }
        if let r = rass {
            if r <= -3 && confounders.contains(.psychoactiveNotLifted) {
                extra.append(trf("RASS %d with psychoactive drugs not lifted: low responsiveness may be drug-induced. Reduce sedation if safe and repeat.", r))
            } else if r <= -3 {
                extra.append(trf("RASS %d: check that no sedative or analgesic is contributing before interpreting the result.", r))
            }
            if r >= 2 { extra.append(trf("RASS +%d: agitation may prevent valid testing; consider delirium (CAM-ICU).", r)) }
        }
        guard !extra.isEmpty else { return c }
        return Classification(fastConscious: c.fastConscious, category: c.category, advisories: extra + c.advisories)
    }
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
        guard let t = total else { return tr("NIHSS incomplete") }
        return trf("NIHSS %d – %@", t, NIHSS.severity(t))
    }
}

public struct ICHScorePayload: Codable, Sendable, Equatable {
    public var input = ICHScoreInput()
    public init() {}
    public var summary: String { trf("ICH score %d/6", input.score) }
}
