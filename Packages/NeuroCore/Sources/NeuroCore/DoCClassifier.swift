import Foundation

/// Disorder-of-consciousness category suggested by the app. Always a *suggestion* to be confirmed
/// by a clinician with repeated assessments (Giacino 2018; Wannez 2017; Kondziella 2020).
public enum DoCCategory: String, Codable, CaseIterable, Sendable {
    case coma
    case vsUws
    case mcsMinus
    case mcsPlus
    case emerged
    /// Behaviourally not conscious, but at least one confounder can by itself abolish behaviour.
    case indeterminateConfounded
    /// Too few items administered to conclude anything.
    case incomplete

    public var title: String {
        switch self {
        case .coma: return "Coma"
        case .vsUws: return tr("VS / UWS")
        case .mcsMinus: return "MCS−"
        case .mcsPlus: return "MCS+"
        case .emerged: return tr("Emerged from MCS (eMCS)")
        case .indeterminateConfounded: return tr("Not conscious on exam – confounded")
        case .incomplete: return tr("Incomplete assessment")
        }
    }

    public var definition: String {
        switch self {
        case .coma:
            return tr("No eye opening even with stimulation and no signs of awareness.")
        case .vsUws:
            return tr("Eye opening (spontaneous or with stimulation) without any reproducible sign of awareness of self or environment.")
        case .mcsMinus:
            return tr("Reproducible but inconsistent non-linguistic signs of awareness (visual fixation/pursuit, automatic motor behaviour, localisation to noxious stimulation).")
        case .mcsPlus:
            return tr("Signs of preserved language processing: reproducible command following, intelligible verbalisation, or intentional (non-functional) communication.")
        case .emerged:
            return tr("Functional object use and/or functional, accurate communication. Consistent command following has been proposed as an additional emergence criterion (Golden 2022), not yet adopted.")
        case .indeterminateConfounded:
            return tr("No behavioural sign of consciousness, but sedation, anaesthesia, neuromuscular blockade or seizures may be masking it. Consciousness cannot be excluded: treat/remove confounders and repeat.")
        case .incomplete:
            return tr("Not enough of the CRSR-FAST was administered to classify.")
        }
    }

    public var referenceIDs: [String] {
        switch self {
        case .coma: return ["giacino2018", "kondziella2020"]
        case .vsUws: return ["laureys2010", "giacino2018"]
        case .mcsMinus, .mcsPlus: return ["giacino2002", "bruno2011", "bodien2022"]
        case .emerged: return ["giacino2002", "bodien2022", "golden2022"]
        case .indeterminateConfounded: return ["bodien2025", "bodien2023"]
        case .incomplete: return ["bodien2023"]
        }
    }
}

public struct Classification: Codable, Sendable, Equatable {
    /// Binary CRSR-FAST output (Bodien 2023). nil if incomplete.
    public let fastConscious: Bool?
    /// CRS-R-equivalent category inferred from the specific behaviours (NOT a validated CRSR-FAST output).
    public let category: DoCCategory
    /// Advisory messages for the bedside user.
    public let advisories: [String]
}

/// Cognitive-motor dissociation can only be established with task-based fMRI or EEG
/// (Schiff 2015; Claassen 2019; Bodien 2025). The app never infers CMD from behaviour; it can only
/// record a result obtained elsewhere and flag who should be referred.
public enum CMDStatus: String, Codable, CaseIterable, Sendable {
    case notAssessed
    case confirmedByFMRIorEEG
    case notFoundOnFMRIorEEG

    public var label: String {
        switch self {
        case .notAssessed: return tr("Not assessed")
        case .confirmedByFMRIorEEG: return tr("Covert command following on fMRI/EEG (CMD)")
        case .notFoundOnFMRIorEEG: return tr("No covert command following on fMRI/EEG")
        }
    }
}

public enum DoCClassifier {
    public static func classify(session: FastSession,
                                confounders: Set<Confounder>,
                                cmd: CMDStatus = .notAssessed) -> Classification {
        var advisories: [String] = []
        let present = CRSRFast.allItems.filter { session.result(for: $0) == .present }
        let signs = Set(present.map(\.sign))

        let category: DoCCategory
        let fast: Bool?

        if !present.isEmpty {
            fast = true
            if signs.contains(.emergence) {
                category = .emerged
            } else if signs.contains(.mcsPlus) {
                category = .mcsPlus
            } else {
                category = .mcsMinus
            }
            if session.stopRuleReached && !session.allCoreAdministered {
                advisories.append(tr("CRSR-FAST stop rule reached (conscious). The MCS−/MCS+/eMCS label is based only on items tested so far; administer remaining items or the full CRS-R to refine it."))
            }
        } else if !session.allCoreAdministered {
            fast = nil
            category = .incomplete
        } else {
            fast = false
            if confounders.contains(where: \.masksBehaviour) {
                category = .indeterminateConfounded
            } else {
                switch session.arousal {
                case .never: category = .coma
                case .spontaneous, .withStimulation: category = .vsUws
                case .notRecorded:
                    category = .incomplete
                    advisories.append(tr("Record eye opening to distinguish coma from VS/UWS."))
                }
            }
        }

        let untestable = CRSRFast.coreItems.filter { session.result(for: $0) == .unableToTest }
        if fast == false && !untestable.isEmpty {
            advisories.append(trf("%d core item(s) could not be tested: a 'not conscious' rating is less reliable.", untestable.count))
        }
        if !confounders.isEmpty {
            advisories.append(tr("Confounders recorded: interpret with caution and reassess when they are removed or treated."))
        }
        if fast != true {
            advisories.append(tr("Behaviour fluctuates: perform serial standardised assessments (AAN 2018, Level B). In chronic DoC at least five CRS-R assessments within a short interval (e.g. 2 weeks) are suggested to reduce misdiagnosis (Wannez 2017)."))
            advisories.append(tr("Patients without behavioural signs of consciousness may have covert consciousness (cognitive-motor dissociation: 15% on EEG in acute brain injury, Claassen 2019; ~15–25% overall, Bodien 2025). If ambiguity persists or confounders are present, multimodal evaluation with functional imaging or EEG may be considered (AAN 2018, Level C)."))
        }
        if session.arousal == .spontaneous && fast == false {
            advisories.append(tr("Before concluding VS/UWS, exclude locked-in syndrome: test vertical eye movements and blinking to command."))
        }
        switch cmd {
        case .confirmedByFMRIorEEG:
            advisories.append(tr("CMD recorded (from fMRI/EEG): the patient may be conscious despite the bedside result."))
        case .notFoundOnFMRIorEEG, .notAssessed:
            break
        }

        return Classification(fastConscious: fast, category: category, advisories: advisories)
    }
}
