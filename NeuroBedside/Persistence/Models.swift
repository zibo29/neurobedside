import Foundation
import SwiftData
import NeuroCore

/// A patient is identified only by a pseudonymous label chosen by the clinician (e.g. "Bed 7 – 12/03").
/// The UI warns not to enter names or other direct identifiers (GDPR data minimisation).
@Model
final class Patient {
    @Attribute(.unique) var id: UUID
    var label: String
    var bed: String
    var createdAt: Date
    @Relationship(deleteRule: .cascade, inverse: \AssessmentRecord.patient)
    var assessments: [AssessmentRecord] = []

    init(label: String, bed: String) {
        self.id = UUID()
        self.label = label
        self.bed = bed
        self.createdAt = .now
    }

    var sortedAssessments: [AssessmentRecord] { assessments.sorted { $0.date > $1.date } }
}

/// One completed assessment. The clinical content is a versioned JSON payload so that new modules
/// (e.g. TCCD) can be added without a database migration.
@Model
final class AssessmentRecord {
    @Attribute(.unique) var id: UUID
    var date: Date
    var moduleRaw: String
    var payloadVersion: Int
    var payload: Data
    var summary: String
    var examiner: String
    var patient: Patient?

    init(module: AssessmentModuleID, payloadVersion: Int, payload: Data, summary: String, examiner: String, patient: Patient) {
        self.id = UUID()
        self.date = .now
        self.moduleRaw = module.rawValue
        self.payloadVersion = payloadVersion
        self.payload = payload
        self.summary = summary
        self.examiner = examiner
        self.patient = patient
    }

    var module: AssessmentModuleID? { AssessmentModuleID(rawValue: moduleRaw) }

    func decode<T: Decodable>(_ type: T.Type) -> T? { try? JSONDecoder().decode(type, from: payload) }
}

enum LocalStore {
    private static let directory = URL.applicationSupportDirectory.appending(path: "NeuroBedside", directoryHint: .isDirectory)

    // MARK: Seizure in progress

    /// Kept until it is saved, also if the app is closed. Same folder and protection as the database, no backup.
    private static func draftURL(_ patient: UUID) -> URL { directory.appending(path: "seizure-\(patient.uuidString).json") }
    static func draft(for patient: UUID) -> SeizurePayload? {
        (try? Data(contentsOf: draftURL(patient))).flatMap { try? JSONDecoder().decode(SeizurePayload.self, from: $0) }
    }
    static func setDraft(_ payload: SeizurePayload?, for patient: UUID) {
        guard let payload, let data = try? JSONEncoder().encode(payload) else {
            try? FileManager.default.removeItem(at: draftURL(patient))
            return
        }
        try? data.write(to: draftURL(patient), options: [.atomic, .completeFileProtection])
    }

    /// Local-only store: no CloudKit, file protection "complete", excluded from iCloud/iTunes backup.
    static func makeContainer() -> ModelContainer {
        let dir = directory
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true,
                                                 attributes: [.protectionKey: FileProtectionType.complete])
        var dirForBackup = dir
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? dirForBackup.setResourceValues(values)

        let config = ModelConfiguration("NeuroBedside",
                                        url: dir.appending(path: "store.sqlite"),
                                        cloudKitDatabase: .none)
        do {
            return try ModelContainer(for: Patient.self, AssessmentRecord.self, configurations: config)
        } catch {
            fatalError("Could not open local store: \(error)")
        }
    }

    static func save<P: Encodable>(_ payload: P, module: AssessmentModuleID, summary: String,
                                   examiner: String, patient: Patient, context: ModelContext) {
        guard let data = try? JSONEncoder().encode(payload) else { return }
        let version = ModuleRegistry.modules.first { $0.id == module }?.payloadVersion ?? 1
        let record = AssessmentRecord(module: module, payloadVersion: version, payload: data,
                                      summary: summary, examiner: examiner.trimmingCharacters(in: .whitespacesAndNewlines), patient: patient)
        context.insert(record)   // inverse relationship adds it to patient.assessments
        try? context.save()
    }
}
