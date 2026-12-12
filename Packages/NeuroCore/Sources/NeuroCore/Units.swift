import Foundation

/// Units shown on screen: US customary where the device region uses them, metric everywhere else.
/// Only one unit is shown at a time. The thresholds themselves are those printed on the instruments.
public enum Units {
    /// Decided by the region alone: `Locale.current.measurementSystem` can also follow a separate units setting.
    public static func usesUS(_ locale: Locale = .current) -> Bool {
        guard let region = locale.region?.identifier else { return false }
        return Locale(identifier: "en_" + region).measurementSystem == .us
    }

    /// Fever threshold of the CRSR-FAST record form.
    public static func feverThreshold(us: Bool = usesUS()) -> String { us ? "99 °F" : tr("37.2 °C") }

    /// Working distance for the mirror and the corneal drops.
    public static func nearDistance(us: Bool = usesUS()) -> String { us ? "4–6 in" : "10–15 cm" }
}

/// Drugs commonly running in ICU that can reduce responsiveness: quick-tap names for the free-text drug fields.
public enum ICUDrug {
    public static let sedativesAnalgesics = [tr("Propofol"), tr("Midazolam"), tr("Dexmedetomidine"), tr("Ketamine"),
                                             tr("Fentanyl"), tr("Remifentanil"), tr("Morphine")]
    public static let paralytics = [tr("Rocuronium"), tr("Cisatracurium")]
    public static let names = sedativesAnalgesics + paralytics

    private static let separator = "; "

    public static func contains(_ name: String, in text: String) -> Bool {
        entries(text).contains { matches($0, name) }
    }

    /// Adds the drug, or removes its entry (with the dose typed after the name) when already listed.
    public static func toggle(_ name: String, in text: String) -> String {
        var list = entries(text)
        if list.contains(where: { matches($0, name) }) {
            list.removeAll { matches($0, name) }
        } else {
            list.append(name)
        }
        return list.joined(separator: separator)
    }

    private static func entries(_ text: String) -> [String] {
        text.split(whereSeparator: { $0 == ";" || $0.isNewline })
            .map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }
    private static func matches(_ entry: String, _ name: String) -> Bool {
        let e = entry.lowercased(), n = name.lowercased()
        return e == n || e.hasPrefix(n + " ")
    }
}
