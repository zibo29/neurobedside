import SwiftUI
import NeuroCore

struct HelpGuideSheet: View {
    let title: String
    let guide: HelpGuide
    var howTitle: LocalizedStringKey = "How to elicit"
    var howIcon = "hand.point.up.left"
    var numbered = true
    var criteriaTitle: LocalizedStringKey = "Scoring criteria"
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            HelpGuideContent(guide: guide, howTitle: howTitle, howIcon: howIcon, numbered: numbered, criteriaTitle: criteriaTitle)
                .navigationTitle(title)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Close") { dismiss() } } }
        }
        .oledBackground()
    }
}

struct HelpGuideContent: View {
    let guide: HelpGuide
    var howTitle: LocalizedStringKey = "How to elicit"
    var howIcon = "hand.point.up.left"
    var numbered = true
    var criteriaTitle: LocalizedStringKey = "Scoring criteria"
    var body: some View {
        ScrollView { HelpGuideBody(guide: guide, howTitle: howTitle, howIcon: howIcon, numbered: numbered, criteriaTitle: criteriaTitle).padding() }.oledBackground()
    }
}

/// The bedside help content: materials, how to elicit, scoring criteria, pitfalls, references.
struct HelpGuideBody: View {
    let guide: HelpGuide
    var howTitle: LocalizedStringKey = "How to elicit"
    var howIcon = "hand.point.up.left"
    var numbered = true
    var criteriaTitle: LocalizedStringKey = "Scoring criteria"
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !guide.materials.isEmpty {
                block("You need", icon: "bag", lines: guide.materials, numbered: false)
            }
            block(howTitle, icon: howIcon, lines: guide.howToElicit, numbered: numbered)
            block(criteriaTitle, icon: "checkmark.seal", lines: guide.whatCounts, numbered: false)
            if !guide.pitfalls.isEmpty {
                block("Pitfalls", icon: "exclamationmark.triangle", lines: guide.pitfalls, numbered: false)
            }
            ReferenceLine(ids: guide.referenceIDs)
        }
    }

    private func block(_ title: LocalizedStringKey, icon: String, lines: [String], numbered: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: icon).font(.headline)
            ForEach(Array(lines.enumerated()), id: \.offset) { i, line in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(numbered ? "\(i + 1)." : "•").frame(width: 18, alignment: .trailing)
                    Text(line).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

/// Compact list of references with verification status; tap to see the full citation.
struct ReferenceLine: View {
    let ids: [String]
    var body: some View {
        DisclosureGroup("References (\(ids.count))") {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(ids.compactMap(Bibliography.reference), id: \.id) { ReferenceRow(reference: $0) }
            }
        }
        .font(.footnote)
    }
}

struct ReferenceRow: View {
    let reference: Reference
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(reference.citation)
            HStack {
                if let doi = reference.doi { Text("doi:\(doi)").foregroundStyle(.secondary) }
                Spacer()
                Text(reference.status.badge).foregroundStyle(reference.status == .notVerified ? .orange : .secondary)
            }
            .font(.caption2)
            if let note = reference.note { Text(note).font(.caption2).foregroundStyle(.secondary) }
        }
        .textSelection(.enabled)
    }
}

extension VerificationStatus {
    var badge: String {
        switch self {
        case .verified: return String(localized: "verified")
        case .partiallyVerified: return String(localized: "partially verified")
        case .notVerified: return String(localized: "NOT VERIFIED")
        }
    }
}

struct AboutView: View {
    @AppStorage("appLockEnabled") private var appLockEnabled = false

    private var allReferences: [Reference] {
        var refs: [Reference] = Bibliography.all
        refs += PathologyReferences.all
        refs += SedationReferences.all
        refs += PostAnoxicReferences.all
        refs += NeuroTraumaReferences.all
        refs += StrokeReferences.all
        refs += TCCDReferences.all
        refs += EpilepsyReferences.all
        refs += ESUSReferences.all
        refs += AntithromboticReferences.all
        return refs
    }
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                LanguageSection()
                AppearanceSection()
                AppIconSection()
                Section("Security") {
                    Toggle("Lock with Face ID / passcode", isOn: $appLockEnabled)
                }
                Section("Investigational use only") { Text(Disclaimer.mdr).font(.callout) }
                Section("Disclaimer") { Text(Disclaimer.text).font(.callout) }
                Section("Privacy") { Text(Disclaimer.privacy).font(.callout) }
                Section("Disorders of consciousness") {
                    ForEach(DoCCategory.allCases.filter { $0 != .incomplete && $0 != .indeterminateConfounded }, id: \.self) { c in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(c.title).font(.headline)
                            Text(c.definition).font(.callout)
                        }
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Cognitive-motor dissociation (CMD)").font(.headline)
                        Text("No command following at the bedside, but command following detected with task-based fMRI or EEG. Not detectable by behavioural scales.").font(.callout)
                        ReferenceLine(ids: ["schiff2015", "claassen2019", "bodien2025"])
                    }
                }
                Section {
                    DisclosureGroup {
                        ForEach(allReferences, id: \.id) { ReferenceRow(reference: $0) }
                    } label: {
                        Label("Bibliography (\(allReferences.count))", systemImage: "books.vertical.fill")
                    }
                }
                Section { VersionFooter() }
            }
            .oledBackground()
            .navigationTitle("About")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Close") { dismiss() } } }
        }
        .oledBackground()
    }
}

/// App language: English or Italian (or follow the device). iOS applies the choice at the next launch;
/// the same option is also available in iOS Settings › NeuroBedside › Language.
enum AppLanguage: String, CaseIterable, Identifiable {
    case system, en, it
    var id: String { rawValue }
    var name: String {
        switch self {
        case .system: return String(localized: "Device language")
        case .en: return "English"
        case .it: return "Italiano"
        }
    }
    static var current: AppLanguage {
        guard let langs = UserDefaults.standard.array(forKey: "AppleLanguages") as? [String],
              UserDefaults.standard.object(forKey: "appLanguageOverride") != nil,
              let first = langs.first else { return .system }
        return first.hasPrefix("it") ? .it : .en
    }
    func apply() {
        let d = UserDefaults.standard
        switch self {
        case .system:
            d.removeObject(forKey: "AppleLanguages")
            d.removeObject(forKey: "appLanguageOverride")
        case .en, .it:
            d.set([rawValue], forKey: "AppleLanguages")
            d.set(rawValue, forKey: "appLanguageOverride")
        }
    }
}

struct LanguageSection: View {
    @State private var selection = AppLanguage.current
    @State private var changed = false
    var body: some View {
        Section {
            Picker(selection: $selection) {
                ForEach(AppLanguage.allCases) { Text(verbatim: $0.name).tag($0) }
            } label: {
                Label("Language / Lingua", systemImage: "globe")
            }
            .onChange(of: selection) { _, new in
                new.apply()
                changed = true
            }
            if changed {
                Label("Force close the app from the app switcher, then reopen it. / Chiudi forzatamente l'app dal selettore app, poi riaprila.",
                      systemImage: "arrow.clockwise")
                    .font(.callout).foregroundStyle(.orange)
            }
        } footer: {
            Text("Italian clinical wording follows validated Italian versions where they exist; other translations are not validated.")
        }
    }
}
