import SwiftUI
import SwiftData
import NeuroCore

struct PatientListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Patient.createdAt, order: .reverse) private var patients: [Patient]
    @State private var showingAdd = false
    @State private var showingSettings = false

    var body: some View {
        NavigationStack {
            List {
                if patients.isEmpty {
                    Button { showingAdd = true } label: {
                        // Not ContentUnavailableView: inside a button its action label loses the text.
                        VStack(spacing: 10) {
                            Image(systemName: "bed.double").font(.system(size: 44)).foregroundStyle(.secondary)
                            Text("No patients").font(.title2.bold())
                            Text("Add a patient with a pseudonymous label to start an assessment.")
                                .font(.callout).foregroundStyle(.secondary)
                            HStack { Image(systemName: "plus.circle.fill"); Text("Add patient") }
                                .font(.headline).foregroundStyle(Color.accentColor).padding(.top, 8)
                        }
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 28)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(Text("Add patient"))
                }
                ForEach(patients) { p in
                    NavigationLink(value: p) {
                        VStack(alignment: .leading) {
                            Text(p.label).font(.headline)
                            HStack {
                                if !p.bed.isEmpty { Text("Bed \(p.bed)") }
                                if let last = p.sortedAssessments.first {
                                    Text("· \(last.summary)").lineLimit(1)
                                }
                            }
                            .font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
                .onDelete { idx in
                    idx.map { patients[$0] }.forEach(context.delete)
                    try? context.save()
                }
            }
            .safeAreaInset(edge: .top, spacing: 12) { InvestigationalBanner() }
            .navigationTitle("Patients")
            .navigationDestination(for: Patient.self) { PatientDetailView(patient: $0) }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showingAdd = true } label: { Image(systemName: "plus") }
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button { showingSettings = true } label: { Image(systemName: "info.circle") }
                }
            }
            .sheet(isPresented: $showingAdd) { AddPatientView() }
            .sheet(isPresented: $showingSettings) { AboutView() }
        }
    }
}

struct AddPatientView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var label = ""
    @State private var bed = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Label (e.g. ICU-7 09/12)", text: $label)
                    TextField("Bed", text: $bed)
                } footer: {
                    Text("Do not enter names, dates of birth or record numbers. Use a pseudonymous label only.")
                }
            }
            .oledBackground()
            .navigationTitle("New patient")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        context.insert(Patient(label: label.trimmingCharacters(in: .whitespaces), bed: bed))
                        try? context.save()
                        dismiss()
                    }
                    .disabled(label.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .oledBackground()
    }
}

struct PatientDetailView: View {
    let patient: Patient

    var body: some View {
        List {
            ForEach(ModuleSection.allCases, id: \.self) { section in
                Section(section.title) {
                    ForEach(ModuleRegistry.modules.filter { $0.section == section }) { m in
                        if m.isAvailable {
                            NavigationLink { moduleView(m.id) } label: { ModuleRow(module: m) }
                        } else {
                            NavigationLink { TCCDPlaceholderView() } label: { ModuleRow(module: m).opacity(0.5) }
                        }
                    }
                }
            }
            Section("History") {
                if patient.assessments.isEmpty {
                    Text("No assessments yet").foregroundStyle(.secondary)
                }
                ForEach(patient.sortedAssessments) { a in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(ModuleRegistry.modules.first { $0.id == a.module }?.title ?? a.moduleRaw).font(.headline)
                            Spacer()
                            Text(a.date, format: .dateTime.day().month().hour().minute())
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Text(a.summary).font(.subheadline)
                        if !a.examiner.isEmpty {
                            Text("Examiner: \(a.examiner)").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle(patient.label)
    }

    @ViewBuilder private func moduleView(_ id: AssessmentModuleID) -> some View {
        switch id {
        case .gcs: GCSView(patient: patient)
        case .four: FOURView(patient: patient)
        case .crsrFast: CRSRFastView(patient: patient)
        case .nihss: NIHSSView(patient: patient)
        case .strokeBP: StrokeBPView(patient: patient)
        case .ichScore: ICHScoreView(patient: patient)
        case .sedationDelirium: SedationDeliriumView(patient: patient)
        case .postAnoxic: PostAnoxicView(patient: patient)
        case .modifiedFisher: ModifiedFisherView(patient: patient)
        case .isncsci: ISNCSCIView(patient: patient)
        case .brainDeath: BrainDeathView(patient: patient)
        case .tccd: TCCDPlaceholderView()
        }
    }
}

private struct ModuleRow: View {
    let module: AssessmentModuleDescriptor
    var body: some View {
        VStack(alignment: .leading) {
            Text(module.title).font(.headline)
            Text(module.subtitle).font(.caption).foregroundStyle(.secondary)
        }
    }
}

struct TCCDPlaceholderView: View {
    var body: some View {
        ContentUnavailableView("TCCD – coming later", systemImage: "waveform.path.ecg",
                               description: Text("A transcranial colour-coded Doppler module is planned. The data format is already reserved so it can be added without losing existing records."))
    }
}
