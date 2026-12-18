import Foundation

// MARK: - Modified Fisher scale (SAH)

/// Modified Fisher scale (Frontera 2006): CT grade 0–4 from the thickness of cisternal subarachnoid blood
/// and intraventricular haemorrhage in both lateral ventricles. Predicts symptomatic vasospasm / DCI risk.
/// Grade definitions: partially verified (abstract + secondary sources); see PathologyReferences.frontera2006.
public enum ModifiedFisher {
    public enum SAH: String, Codable, CaseIterable, Sendable, Identifiable {
        case none, thin, thick
        public var id: String { rawValue }
        public var label: String {
            switch self {
            case .none: return tr("No SAH")
            case .thin: return tr("Thin or focal SAH")
            case .thick: return tr("Thick SAH")
            }
        }
        public var detail: String {
            switch self {
            case .none: return tr("No subarachnoid blood on CT.")
            case .thin: return tr("Focal or diffuse thin layer; no cistern or fissure completely filled.")
            case .thick: return tr("Completely fills at least one cistern or fissure.")
            }
        }
    }

    /// Grade 0–4, or nil if not covered by the scale (IVH without SAH) or not yet answered.
    public static func grade(sah: SAH?, ivh: Bool?) -> Int? {
        guard let sah, let ivh else { return nil }
        switch (sah, ivh) {
        case (.none, false): return 0
        case (.none, true): return nil
        case (.thin, false): return 1
        case (.thin, true): return 2
        case (.thick, false): return 3
        case (.thick, true): return 4
        }
    }

    public static func description(_ grade: Int) -> String {
        switch grade {
        case 0: return tr("No SAH, no IVH")
        case 1: return tr("Thin or focal SAH, no IVH")
        case 2: return tr("Thin or focal SAH with IVH")
        case 3: return tr("Thick SAH, no IVH")
        default: return tr("Thick SAH with IVH")
        }
    }

    /// Crude odds ratio for symptomatic vasospasm versus grades 0–1, from the Frontera 2006 abstract (verified there).
    public static let crudeOddsRatio: [Int: Double] = [2: 1.6, 3: 1.6, 4: 2.2]
}

public struct ModifiedFisherPayload: Codable, Sendable, Equatable {
    public var sah: ModifiedFisher.SAH?
    public var ivh: Bool?
    public var notes = ""
    public init(sah: ModifiedFisher.SAH? = nil, ivh: Bool? = nil) { self.sah = sah; self.ivh = ivh }
    public var grade: Int? { ModifiedFisher.grade(sah: sah, ivh: ivh) }
    public var summary: String {
        guard let g = grade else { return tr("Modified Fisher: not gradable") }
        return trf("Modified Fisher %d – %@", g, ModifiedFisher.description(g))
    }
}
