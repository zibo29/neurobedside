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
        /// Apnea test limits. International: Greer 2023, recommendation 25f (pH strictly below 7.30, and PaCO2 also
        /// ≥ 20 mmHg above baseline in every patient). Italy: DM 2008, art. 3 (pH 7.40 included, no rise required).
        public var apneaPaCO2: Double { 60 }
        public var apneaPaCO2Rise: Double? { self == .italy ? nil : 20 }
        public func apneaPHMet(_ ph: Double) -> Bool { self == .italy ? ph <= 7.40 : ph < 7.30 }
    }

    public struct Check: Identifiable, Sendable, Hashable {
        public let id: String
        public let title: String
        public let detail: String
        public let systemImage: String
        /// Brainstem reflexes can be "Not testable"; coma itself must always be assessed.
        public var canBeNotTestable: Bool { id.hasPrefix("rx.") && id != "rx.coma" }
        /// The title names something that must be ABSENT (e.g. a CNS-depressant drug): answered Absent / Present, not Yes / No.
        public var mustBeAbsent: Bool { ["pre.labs", "pre.drugs", "pre.nmb"].contains(id) }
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
            Check(id: "pre.labs", title: tr("Severe metabolic disturbance"),
                  detail: tr("Absent if Na 130–160 mmol/L, K 3–6 mmol/L, glucose 70–300 mg/dL (3.9–16.7 mmol/L), pH 7.30–7.50, and once severe endocrine, hepatic or renal causes of coma are excluded."),
                  systemImage: "flask.fill"),
            Check(id: "pre.drugs", title: tr("CNS-depressant drug"),
                  detail: tr("Sedatives, opioids, antiseizure drugs, toxins. Absent after ≥ 5 half-lives (longer with renal or hepatic failure or after hypothermia); check levels if available."),
                  systemImage: "pills.fill"),
            Check(id: "pre.nmb", title: tr("Residual neuromuscular blockade"),
                  detail: tr("Absent if train-of-four is 4/4 or deep tendon reflexes are present."), systemImage: "bolt.fill"),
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
                Check(id: "rx.coma", title: tr("Coma"), detail: tr("No eye opening and no brain-mediated motor response to noxious stimuli in all limbs and the face. Spinal reflexes are allowed."), systemImage: "moon.zzz.fill"),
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
        tr("Pre-oxygenate with FiO2 1.0 for ≥ 10 min, until PaO2 > 200 mmHg."),
        tr("Baseline PaCO2 35–45 mmHg; in chronic hypercapnia, the patient's usual PaCO2 (estimated if not known)."),
        tr("Disconnect or CPAP with O2 via catheter or T-piece; watch chest and abdomen for any breathing effort."),
        tr("Abort if SBP < 100 / MAP < 75 mmHg despite treatment, SpO2 < 85% for > 30 s, or arrhythmia: draw a gas, reconnect and consider an ancillary test."),
        tr("Draw an arterial gas at about 10 min. If the test is not valid yet and the patient is stable, continue and repeat the gas.")
    ]

    /// ECMO support during the apnea test (nil = no ECMO).
    public enum ECMO: String, Codable, CaseIterable, Sendable, Identifiable {
        case vv, va
        public var id: String { rawValue }
        public var title: String { self == .vv ? "V-V ECMO" : "V-A ECMO" }
        /// V-A: native and circuit blood mix at an unknown point, so one sample may not reflect the brain
        /// (Greer 2023, recommendation 26; Ihle 2020).
        public var needsPostOxygenatorSample: Bool { self == .va }
    }

    /// Apnea test on ECMO: Greer 2023 (recommendation 26), Ihle 2020, Sady 2020, Saritas Nakip 2022. Own wording.
    public static func ecmoApneaSteps(_ mode: ECMO) -> [String] {
        [
            mode == .va
                ? tr("FiO2 1.0 on the ventilator and on the ECMO blender for about 10 min, then baseline gases: arterial line and post-oxygenator.")
                : tr("FiO2 1.0 on the ventilator and on the ECMO blender for about 10 min, then a baseline arterial gas."),
            tr("Start apnea with oxygen: CPAP/PEEP 5–10 cmH2O, or O2 through a tracheal catheter. Keep MAP ≥ 75 mmHg."),
            tr("Lower the sweep gas in steps, usually to 0.5–1.0 L/min (AAN 2023 allows 0.2–1). Do not switch it off: the circuit would deliver hypoxic blood."),
            tr("After each step check the post-oxygenator gas: SaO2 > 88%. Below a sweep of half the blood flow, gas exchange is hard to predict."),
            mode == .va
                ? tr("Final gases from BOTH sites: post-oxygenator and distal arterial line. Femoral return: right arm. Axillary, carotid or central return: left arm or a leg. The test is valid only if both samples are within the PaCO2 and pH limits.")
                : tr("Final gas from the distal arterial line only: in V-V ECMO there is no mixing point in the aorta."),
            tr("Low blood pressure: raise ECMO blood flow, fluids, vasopressors. Low oxygen: raise blood flow and/or, carefully, the sweep. If it persists, stop: ancillary test."),
            tr("CO2 does not rise enough: lower the sweep a little more, or have the ECMO team add CO2 to the circuit, or use an ancillary test.")
        ]
    }

    /// Which flow studies count and what "absent flow" looks like.
    public static func flowStudyGuide(_ p: Region) -> HelpGuide {
        let angiography = tr("Catheter angiography: contrast stops where the arteries enter the skull, in both the anterior and posterior circulation; the external carotid fills.")
        let scan = tr("Perfusion scan: no tracer uptake in the brain (\"empty skull\").")
        let ecmo = tr("On ECMO the circuit can dilute the contrast: angiography may be non-diagnostic, and moving the patient is risky.")
        let report = tr("Answer \"Yes\" only with the specialist's final report.")
        switch p {
        case .international:
            return HelpGuide(
                howToElicit: [
                    tr("Radionuclide perfusion scan: SPECT or planar, preferably with a lipophilic tracer (HMPAO, ECD)."),
                    tr("4-vessel catheter angiography."),
                    tr("Transcranial Doppler: adults only. About 10% have no usable bone window.")
                ],
                whatCounts: [
                    scan, angiography,
                    tr("Transcranial Doppler: oscillating flow or systolic spikes (under 200 ms and under 50 cm/s) in the large intracranial arteries.")
                ],
                pitfalls: [
                    report,
                    tr("Not accepted by AAN 2023: CT angiography, MRI or MR angiography, EEG, evoked potentials."),
                    tr("Doppler with no signal at all may only mean a poor bone window. IBCC considers a single Doppler study unreliable and prefers the perfusion scan."),
                    tr("First complete the exam and the apnea test as far as possible. If any brain function is present, do not do the test: criteria are not met."),
                    tr("It does not replace correcting hypothermia or high sedative levels first (AAN 2023)."),
                    ecmo
                ],
                referenceIDs: ["greer2023", "ibccBrainDeath", "ihle2020", "ducrocq1998", "deana2024"])
        case .italy:
            return HelpGuide(
                howToElicit: [
                    tr("Catheter angiography: the reference test."),
                    tr("Brain perfusion scan with a lipophilic tracer (HMPAO, ECD)."),
                    tr("Transcranial Doppler, above and below the tentorium."),
                    tr("CT angiography.")
                ],
                whatCounts: [
                    angiography, scan,
                    tr("Transcranial Doppler: oscillating flow or systolic spikes (under 200 ms and under 50 cm/s), in two exams at least 30 min apart."),
                    tr("CT angiography: intracranial arteries do not fill, while the external carotids do.")
                ],
                pitfalls: [
                    report,
                    tr("DM 2008 does not list the tests: it refers to the national guidelines (Consulta tecnica, CNT). This list comes from two Italian university theses, not from those guidelines: check it against your centre's protocol."),
                    tr("Do the test when the patient is not hypotensive: low pressure can stop the flow temporarily."),
                    tr("Doppler with no signal counts only if an open bone window was shown before."),
                    tr("Craniectomy, ventricular drain or open fontanelle: flow may persist even with a flat EEG."),
                    tr("Absent flow does not need to be checked again at the end of the observation (DM 2008, art. 4)."),
                    ecmo
                ],
                referenceIDs: ["dm2008", "marzana2022", "pro2012", "ihle2020", "ducrocq1998", "deana2024"])
        }
    }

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
    /// Check id → true = criterion satisfied (prerequisite met / drug, blockade or reflex absent), false = not satisfied.
    public var answers: [String: Bool] = [:]
    // Apnea test
    public var baselinePaCO2: Double?
    public var finalPaCO2: Double?
    public var finalPH: Double?
    public var chronicHypercapnia = false
    /// International, chronic hypercapnia only: is the patient's usual PaCO2 known? If not, an ancillary test is also needed
    /// (Greer 2023, 25f.3). Optional, so records saved before build 12 still open.
    public var usualPaCO2Known: Bool?
    public var breathingObserved: Bool?
    public var apneaNotPossible = false
    // Optional, so records saved before build 9 still open.
    public var ecmo: BrainDeath.ECMO?
    public var postOxyPaCO2: Double?
    public var postOxyPH: Double?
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

    /// Valid test = the final gas (both samples on V-A ECMO) is within the PaCO2 and pH limits of the protocol.
    public var apneaTestValid: Bool? {
        let arterial = withinLimits(paco2: finalPaCO2, ph: finalPH)
        guard ecmo?.needsPostOxygenatorSample == true else { return arterial }
        let circuit = withinLimits(paco2: postOxyPaCO2, ph: postOxyPH)
        // One sample outside the limits is enough to say "not valid"; "valid" needs both.
        if arterial == false || circuit == false { return false }
        return arterial == true && circuit == true ? true : nil
    }

    private func withinLimits(paco2: Double?, ph: Double?) -> Bool? {
        guard let paco2, let ph else { return nil }
        guard paco2 >= protocolChoice.apneaPaCO2 && protocolChoice.apneaPHMet(ph) else { return false }
        guard let rise = protocolChoice.apneaPaCO2Rise else { return true }
        guard let base = baselinePaCO2 else { return nil }
        return paco2 - base >= rise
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
            if !apneaNotPossible && chronicHypercapnia && usualPaCO2Known == false {
                r.append(tr("Chronic hypercapnia with unknown usual PaCO2"))
            }
            if examIncomplete { r.append(tr("Part of the exam cannot be done or a confounder cannot be removed")) }
        case .italy:
            if ageUnderOneYear { r.append(tr("Child under 1 year")) }
            if answers["pre.drugs"] == false { r.append(tr("CNS-depressant drug present")) }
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
            case .some(false): notReady.append(c.mustBeAbsent ? trf("Present: %@", c.title) : c.title)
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
            if p == .international && chronicHypercapnia && usualPaCO2Known == nil { missing.append(tr("Apnea test: usual PaCO2 known?")) }
            switch apneaTestValid {
            case .none:
                let circuit = ecmo?.needsPostOxygenatorSample == true
                if p.apneaPaCO2Rise != nil && baselinePaCO2 == nil { missing.append(tr("Apnea test: baseline PaCO2")) }
                if finalPaCO2 == nil || finalPH == nil { missing.append(tr("Apnea test: final PaCO2 and pH")) }
                if circuit && (postOxyPaCO2 == nil || postOxyPH == nil) { missing.append(tr("Apnea test: post-oxygenator PaCO2 and pH")) }
            case .some(false): return .incomplete([tr("Apnea test not valid yet: continue or repeat it")])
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
