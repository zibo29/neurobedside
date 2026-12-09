import Foundation

/// Step-by-step bedside help for one item: how to elicit the response and how to recognise it.
public struct HelpGuide: Hashable, Codable, Sendable {
    /// What you need at the bedside (e.g. "hand mirror").
    public let materials: [String]
    /// Ordered steps to elicit the behaviour.
    public let howToElicit: [String]
    /// What counts as a positive response (scoring criterion).
    public let whatCounts: [String]
    /// What does NOT count / common pitfalls.
    public let pitfalls: [String]
    /// Bibliography ids supporting this guide.
    public let referenceIDs: [String]

    public init(materials: [String] = [], howToElicit: [String], whatCounts: [String], pitfalls: [String] = [], referenceIDs: [String]) {
        self.materials = materials
        self.howToElicit = howToElicit
        self.whatCounts = whatCounts
        self.pitfalls = pitfalls
        self.referenceIDs = referenceIDs
    }
}

/// One selectable response level of an ordinal item (e.g. GCS Eye = 3 "To sound").
public struct ScoreOption: Identifiable, Hashable, Codable, Sendable {
    public var id: String { "\(score.map(String.init) ?? "NT")-\(label)" }
    /// nil = Not Testable (NT), as in the 2014 GCS structured approach.
    public let score: Int?
    public let label: String
    public let detail: String

    public init(score: Int?, label: String, detail: String) {
        self.score = score
        self.label = label
        self.detail = detail
    }
}

/// An ordinal scale component (GCS E/V/M, FOUR E/M/B/R).
public struct OrdinalItem: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public let title: String
    /// Ordered from best to worst, as presented at the bedside.
    public let options: [ScoreOption]
    public let guide: HelpGuide

    public init(id: String, title: String, options: [ScoreOption], guide: HelpGuide) {
        self.id = id
        self.title = title
        self.options = options
        self.guide = guide
    }
}
