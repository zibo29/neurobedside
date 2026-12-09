import SwiftUI
import NeuroCore

struct HelpGuideSheet: View {
    let title: String
    let guide: HelpGuide
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            HelpGuideContent(guide: guide)
                .navigationTitle(title)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Close") { dismiss() } } }
        }
    }
}

struct HelpGuideContent: View {
    let guide: HelpGuide
    var body: some View {
        ScrollView { HelpGuideBody(guide: guide).padding() }
    }
}

/// The bedside help content: materials, how to elicit, what counts, pitfalls, references.
struct HelpGuideBody: View {
    let guide: HelpGuide
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !guide.materials.isEmpty {
                block("You need", icon: "bag", lines: guide.materials, numbered: false)
            }
            block("How to elicit", icon: "hand.point.up.left", lines: guide.howToElicit, numbered: true)
            block("What counts", icon: "checkmark.seal", lines: guide.whatCounts, numbered: false)
            if !guide.pitfalls.isEmpty {
                block("Pitfalls", icon: "exclamationmark.triangle", lines: guide.pitfalls, numbered: false)
            }
            ReferenceLine(ids: guide.referenceIDs)
        }
    }

    private func block(_ title: String, icon: String, lines: [String], numbered: Bool) -> some View {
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
        case .verified: return "verified"
        case .partiallyVerified: return "partially verified"
        case .notVerified: return "NOT VERIFIED"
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
        return refs
    }
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Security") {
                    Toggle("Lock with Face ID / passcode", isOn: $appLockEnabled)
                }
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
                Section("Bibliography") {
                    ForEach(allReferences, id: \.id) { ReferenceRow(reference: $0) }
                }
            }
            .navigationTitle("About")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Close") { dismiss() } } }
        }
    }
}
