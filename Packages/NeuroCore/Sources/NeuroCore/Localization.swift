import Foundation

/// Localised text for clinical content. English source strings are the keys; translations live in
/// Resources/<lang>.lproj/Localizable.strings. Static content is resolved at first use, so the app
/// follows the iPhone language (or the per-app language in Settings) at launch.
public func tr(_ key: String) -> String {
    NSLocalizedString(key, tableName: nil, bundle: .module, value: key, comment: "")
}

/// Localised format string, e.g. trf("RASS %d: ...", rass).
public func trf(_ key: String, _ args: CVarArg...) -> String {
    String(format: tr(key), locale: Locale.current, arguments: args)
}
