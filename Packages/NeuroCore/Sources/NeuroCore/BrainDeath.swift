import Foundation

// MARK: - Brain death / death by neurological criteria

/// Checklist for the determination of death by neurological criteria (BD/DNC) in adults.
/// Two protocols:
/// - International: AAN/AAP/CNS/SCCM 2023 consensus (Greer 2023), as summarised by IBCC (Farkas 2025).
/// - Italy: DM 11 aprile 2008 (GU n. 136, 12 giugno 2008), Legge 578/1993. Text checked against the decree.
/// The app never "declares" death: it shows whether every criterion entered is met for the chosen protocol.
public enum BrainDeath {
    public enum Region: String, Codable, CaseIterable, Sendable, Identifiable {
        case international, italy
        public var id: String { rawValue }
        public var title: String {
            switch self {
            case .international: return tr("International")
            case .italy: return tr("Italy")
            }
        }
        public var source: String {
            switch self {
            case .international: return tr("AAN/AAP/CNS/SCCM 2023")
            case .italy: return tr("DM 11 April 2008 · L. 578/1993")
            }
        }
        /// Apnea test thresholds: PaCO2 at least, pH at most.
        public var apneaPaCO2: Double { 60 }
        public var apneaPH: Double { self == .italy ? 7.40 : 7.30 }
    }

    public struct Check: Identifiable, Sendable, Hashable {
        public let id: String
        public let title: String
        public let detail: String
        public let systemImage: String
        /// Brainstem reflexes can be "Not testable"; coma itself must always be assessed.
        public var canBeNotTestable: Bool { id.hasPrefix("rx.") && id != "rx.coma" }
    }

    public static func prerequisites(_ p: Region) -> [Check] {
        var list = [
            Check(id: "pre.cause", title: tr("Known cause, irreversible"),
                  detail: tr("Catastrophic brain injury of known cause, consistent with imaging. Isolated posterior fossa lesion: also needs supratentorial injury or an ancillary test."),
                  systemImage: "brain.head.profile"),
            Check(id: "pre.temp", title: tr("Core temperature ≥ 36 °C"),
                  detail: tr("Measured centrally (bladder, oesophageal, blood)."), systemImage: "thermometer.medium"),
            Check(id: "pre.bp", title: tr("SBP ≥ 100 / MAP ≥ 75 mmHg"),
                  detail: tr("Vasopressors allowed."), systemImage: "heart.fill"),
            Check(id: "pre.labs", title: tr("No severe metabolic disturbance"),
                  detail: tr("Na 130–160 mmol/L, K 3–6 mmol/L, glucose 70–300 mg/dL (3.9–16.7 mmol/L), pH 7.30–7.50; no severe endocrine, hepatic or renal derangement that could explain the coma."),
                  systemImage: "flask.fill"),
            Check(id: "pre.drugs", title: tr("No CNS-depressant drugs"),
                  detail: tr("Sedatives, opioids, antiseizure drugs and toxins cleared: ≥ 5 half-lives (longer with renal or hepatic failure or after hypothermia); check levels if available."),
                  systemImage: "pills.fill"),
            Check(id: "pre.nmb", title: tr("No neuromuscular blockade"),
                  detail: tr("Train-of-four 4/4 or deep tendon reflexes present."), systemImage: "bolt.fill"),
            Check(id: "pre.timing", title: tr("Enough time since the injury"),
                  detail: tr("After cardiac arrest or therapeutic hypothermia: wait at least 24 h (after rewarming)."),
                  systemImage: "clock.fill")
        ]
        if p == .italy {
            let note = tr("International reference value: DM 2008 sets no number.")
            list[1] = Check(id: "pre.temp", title: list[1].title, detail: list[1].detail + " " + note, systemImage: list[1].systemImage)
            list[2] = Check(id: "pre.bp", title: list[2].title, detail: list[2].detail + " " + note, systemImage: list[2].systemImage)
            list[3] = Check(id: "pre.labs", title: list[3].title, detail: list[3].detail + " " + note, systemImage: list[3].systemImage)
            list[6] = Check(id: "pre.timing", title: tr("Enough time since the injury"),
                            detail: tr("Anoxic injury: observation cannot start before 24 h from the insult, unless absent cerebral blood flow is documented (DM 2008, art. 4)."),
                            systemImage: "clock.fill")
        }
        return list
    }

    public static func reflexes(_ p: Region) -> [Check] {
        switch p {
        case .international:
            return [
                Check(id: "rx.coma", title: tr("Coma, no brain-mediated response"), detail: tr("No eye opening and no brain-mediated motor response to noxious stimuli in all limbs and the face. Spinal reflexes are allowed."), systemImage: "moon.zzz.fill"),
                Check(id: "rx.pupils", title: tr("Pupillary light reflex"), detail: tr("No reaction to bright light, both eyes; usually mid-position or dilated."), systemImage: "eye.fill"),
                Check(id: "rx.corneal", title: tr("Corneal reflex"), detail: tr("Touch the cornea with a swab or water squirt; no blink."), systemImage: "eye.slash.fill"),
                Check(id: "rx.oculocephalic", title: tr("Oculocephalic reflex"), detail: tr("Doll's eyes: only if the cervical spine is cleared."), systemImage: "arrow.left.and.right"),
                Check(id: "rx.oculovestibular", title: tr("Oculovestibular reflex"), detail: tr("Head 30°, ≥ 30 mL ice water per ear, watch ≥ 1 min; wait 5 min between ears. Check the tympanic membrane first."), systemImage: "drop.fill"),
                Check(id: "rx.facial", title: tr("Facial response to pain"), detail: tr("No grimace to supraorbital or temporomandibular pressure."), systemImage: "face.dashed"),
                Check(id: "rx.gag", title: tr("Gag reflex"), detail: tr("Stimulate the posterior pharynx."), systemImage: "mouth.fill"),
                Check(id: "rx.cough", title: tr("Cough reflex"), detail: tr("Tracheal suction catheter to the carina."), systemImage: "lungs.fill")
            ]
        case .italy:
            return [
                Check(id: "rx.coma", title: tr("Unconscious"), detail: tr("Absence of vigilance and consciousness (art. 3a)."), systemImage: "moon.zzz.fill"),
                Check(id: "rx.pupils", title: tr("Pupillary light reflex"), detail: tr("Pupillary light reflex absent (DM 2008, art. 3b)."), systemImage: "eye.fill"),
                Check(id: "rx.corneal", title: tr("Corneal reflex"), detail: tr("Corneal reflex absent."), systemImage: "eye.slash.fill"),
                Check(id: "rx.trigeminal", title: tr("Response to pain in the trigeminal area"), detail: tr("No reaction to painful stimuli in the trigeminal territory."), systemImage: "face.dashed"),
                Check(id: "rx.facial", title: tr("Facial motor response to pain"), detail: tr("No motor response in the facial nerve territory to a painful stimulus applied anywhere."), systemImage: "face.smiling.inverse"),
                Check(id: "rx.oculovestibular", title: tr("Oculovestibular reflex"), detail: tr("Oculovestibular reflex absent."), systemImage: "drop.fill"),
                Check(id: "rx.gag", title: tr("Gag reflex"), detail: tr("Gag (pharyngeal) reflex absent."), systemImage: "mouth.fill"),
                Check(id: "rx.cough", title: tr("Carinal (cough) reflex"), detail: tr("Carinal reflex absent (cough to tracheal suction)."), systemImage: "lungs.fill")
            ]
        }
    }

    public static let apneaPrerequisites: [String] = [
        tr("Pre-oxygenate with FiO2 1.0 for ≥ 10 min; target PaO2 > 200 mmHg."),
        tr("Baseline PaCO2 35–45 mmHg (unless chronic hypercapnia)."),
        tr("Disconnect or CPAP with O2 via catheter or T-piece; watch chest and abdomen for any breathing effort."),
        tr("Abort if SBP < 100 / MAP < 75 mmHg despite treatment, SpO2 < 85% for > 30 s, or arrhythmia: draw a gas, reconnect and consider an ancillary test."),
        tr("Draw an arterial gas at about 10 min (repeat later if targets not reached and the patient is stable).")
    ]

    public enum Status: Equatable, Sendable {
        /// Some criteria still unanswered.
        case incomplete([String])
        /// A prerequisite is not met: correct it or wait.
        case notReady([String])
        /// A brainstem function or breathing is present: criteria NOT met.
        case notMet([String])
        /// Clinical criteria met but an instrumental test is still required.
        case needsInstrumental([String])
        /// Every criterion entered is met for the chosen protocol.
        case criteriaMet
    }
}

public struct BrainDeathPayload: Codable, Sendable, Equatable {
    public var protocolChoice: BrainDeath.Region = .international
    /// Check id → true = criterion satisfied (prerequisite met / reflex absent), false = not satisfied.
    public var answers: [String: Bool] = [:]
    // Apnea test
    public var baselinePaCO2: Double?
    public var finalPaCO2: Double?
    public var finalPH: Double?
    public var chronicHypercapnia = false
    public var breathingObserved: Bool?
    public var apneaNotPossible = false
    // Instrumental tests
    public var flowStudyAbsent: Bool?
    /// International: ancillary needed because part of the exam cannot be done or a confounder cannot be removed.
    public var examIncomplete = false
    // Italy
    public var ageUnderOneYear = false
    public var eegSilenceStart: Bool?
    public var eegSilenceEnd: Bool?
    public var eegNotUsable = false
    public var observationHours: Double?
    /// Reflexes that cannot be tested (e.g. eye or ear injury): they require a flow study / ancillary test.
    public var notTestable: Set<String> = []
    public var notes = ""

    public init(protocolChoice: BrainDeath.Region = .international) { self.protocolChoice = protocolChoice }

    public var apneaTargetReached: Bool? {
        guard let paco2 = finalPaCO2, let ph = finalPH else { return nil }
        var ok = paco2 >= protocolChoice.apneaPaCO2 && ph <= protocolChoice.apneaPH
        if protocolChoice == .international && chronicHypercapnia {
            guard let base = baselinePaCO2 else { return nil }
            ok = ok && paco2 - base >= 20
        }
        return ok
    }

    /// Reasons why an instrumental test (flow study / ancillary) is required.
    public var instrumentalReasons: [String] {
        var r: [String] = []
        if apneaNotPossible { r.append(tr("Apnea test not possible or aborted")) }
        for c in BrainDeath.reflexes(protocolChoice) where c.canBeNotTestable && notTestable.contains(c.id) {
            r.append(trf("Not testable: %@", c.title))
        }
        switch protocolChoice {
        case .international:
            if examIncomplete { r.append(tr("Part of the exam cannot be done or a confounder cannot be removed")) }
        case .italy:
            if ageUnderOneYear { r.append(tr("Child under 1 year")) }
            if answers["pre.drugs"] == false { r.append(tr("CNS-depressant drugs present")) }
            if answers["pre.cause"] == false { r.append(tr("Aetiology not certain")) }
            if eegNotUsable { r.append(tr("EEG not usable (artefacts) or reflexes not testable")) }
            if answers["pre.timing"] == false { r.append(tr("Anoxic injury: less than 24 h since the insult")) }
        }
        return r
    }

    public var status: BrainDeath.Status {
        let p = protocolChoice
        let pre = BrainDeath.prerequisites(p)
        let rx = BrainDeath.reflexes(p)
        var missing: [String] = []
        var notReady: [String] = []
        var present: [String] = []
        for c in pre {
            // Italy: CNS-depressant drugs or uncertain aetiology do not stop the process but require a flow study (art. 2 c. 2).
            if p == .italy && ["pre.drugs", "pre.cause"].contains(c.id) && answers[c.id] == false { continue }
            // Italy, anoxic injury < 24 h: allowed only with documented absent cerebral blood flow (art. 4 c. 2).
            if p == .italy && c.id == "pre.timing" && answers[c.id] == false { continue }
            switch answers[c.id] {
            case .none: missing.append(c.title)
            case .some(false): notReady.append(c.title)
            case .some(true): break
            }
        }
        for c in rx {
            if c.canBeNotTestable && notTestable.contains(c.id) { continue }
            switch answers[c.id] {
            case .none: missing.append(c.title)
            case .some(false):
                present.append(c.id == "rx.coma" ? tr("Not in coma (consciousness or response present)") : trf("Present: %@", c.title))
            case .some(true): break
            }
        }
        if breathingObserved == true { present.append(tr("Breathing effort during the apnea test")) }
        // Documented flow always counts, even if nothing made the test mandatory.
        if flowStudyAbsent == false { present.append(tr("Cerebral blood flow present")) }
        if !present.isEmpty { return .notMet(present) }
        if !notReady.isEmpty { return .notReady(notReady) }

        if !apneaNotPossible {
            if breathingObserved == nil { missing.append(tr("Apnea test: breathing effort?")) }
            switch apneaTargetReached {
            case .none: missing.append(tr("Apnea test: final PaCO2 and pH"))
            case .some(false): return .incomplete([tr("Apnea test targets not reached: continue or repeat the test")])
            case .some(true): break
            }
        }
        if p == .italy {
            if eegSilenceStart == false || eegSilenceEnd == false { return .notMet([tr("EEG activity present")]) }
            if !eegNotUsable {
                if eegSilenceStart == nil { missing.append(tr("EEG silence at the start")) }
                if eegSilenceEnd == nil { missing.append(tr("EEG silence at the end")) }
            }
            if let h = observationHours {
                if h < 6 { missing.append(tr("Observation period ≥ 6 h")) }
            } else { missing.append(tr("Observation period ≥ 6 h")) }
        }
        if !missing.isEmpty { return .incomplete(missing) }
        let reasons = instrumentalReasons
        if !reasons.isEmpty {
            if flowStudyAbsent != true { return .needsInstrumental(reasons) }
        }
        return .criteriaMet
    }

    public var summary: String {
        let head = trf("Brain death checklist (%@)", protocolChoice.title)
        switch status {
        case .criteriaMet: return head + " – " + tr("all criteria met")
        case .notMet: return head + " – " + tr("criteria NOT met")
        case .notReady: return head + " – " + tr("prerequisites not met")
        case .needsInstrumental: return head + " – " + tr("instrumental test required")
        case .incomplete: return head + " – " + tr("incomplete")
        }
    }
}
