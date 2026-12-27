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
                    let removed = idx.map { patients[$0] }
                    removed.forEach { LocalStore.setDraft(nil, for: $0.id) }
                    removed.forEach(context.delete)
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

/// Main page of a patient: four large tiles and a wide one, no scrolling, and the history folded at the bottom.
struct PatientDetailView: View {
    let patient: Patient
    @State private var showHistory = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                MenuGrid {
                    ForEach(ModuleSection.allCases.filter { $0 != .surgery }, id: \.self) { section in
                        NavigationLink { sectionView(section) } label: {
                            MenuTile(title: section.title, subtitle: section.subtitle, systemImage: section.systemImage, large: true)
                        }
                    }
                }
                NavigationLink { sectionView(.surgery) } label: { WideMenuTile(section: .surgery) }
                    .buttonStyle(.plain)
                history.padding(.top, 8)
            }
            .padding()
        }
        .oledBackground()
        .navigationTitle(patient.label)
    }

    // MARK: History

    private var history: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button { withAnimation(.snappy) { showHistory.toggle() } } label: {
                HStack(spacing: 12) {
                    IconBadge(systemImage: "clock.arrow.circlepath")
                    Text("History").font(.headline)
                    Spacer(minLength: 0)
                    Text(verbatim: "\(patient.assessments.count)").font(.headline).monospacedDigit().foregroundStyle(.secondary)
                    Image(systemName: "chevron.down").rotationEffect(.degrees(showHistory ? 180 : 0)).foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(showHistory ? Text("Open") : Text("Closed"))
            .bedsideCard()
            if showHistory {
                if patient.assessments.isEmpty {
                    Text("No assessments yet").foregroundStyle(.secondary).padding(.horizontal)
                }
                LazyVStack(alignment: .leading, spacing: 10) {
                    ForEach(patient.sortedAssessments) { historyRow($0) }
                }
            }
        }
    }

    private func historyRow(_ a: AssessmentRecord) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(a.module.flatMap(ModuleRegistry.descriptor)?.title ?? a.moduleRaw).font(.headline)
                Spacer()
                Text(a.date, format: .dateTime.day().month().hour().minute())
                    .font(.caption).foregroundStyle(.secondary)
            }
            Text(a.summary).font(.subheadline)
            if !a.examiner.isEmpty {
                Text("Examiner: \(a.examiner)").font(.caption).foregroundStyle(.secondary)
            }
        }
        .bedsideCard()
    }

    // MARK: Submenus

    /// A section with one module opens it directly.
    @ViewBuilder private func sectionView(_ section: ModuleSection) -> some View {
        switch section {
        case .pathology:
            submenu(section.title) {
                ForEach(Pathology.allCases) { p in
                    NavigationLink { pathologyView(p) } label: {
                        MenuTile(title: p.title, subtitle: p.subtitle, systemImage: p.systemImage)
                    }
                }
            }
        case .consciousness, .doppler, .brainDeath, .surgery:
            moduleMenu(section.title, ModuleRegistry.modules.filter { $0.section == section }.map(\.id))
        }
    }

    private func pathologyView(_ p: Pathology) -> some View { moduleMenu(p.title, p.modules) }

    @ViewBuilder private func moduleMenu(_ title: String, _ modules: [AssessmentModuleID]) -> some View {
        if modules.count == 1, let only = modules.first {
            moduleView(only)
        } else {
            submenu(title) {
                ForEach(modules.compactMap(ModuleRegistry.descriptor)) { m in
                    NavigationLink { moduleView(m.id) } label: {
                        MenuTile(title: m.title, subtitle: m.subtitle, systemImage: m.id.systemImage)
                    }
                }
            }
        }
    }

    private func submenu<Tiles: View>(_ title: String, @ViewBuilder tiles: @escaping () -> Tiles) -> some View {
        ScrollView { MenuGrid(content: tiles).padding() }
            .oledBackground()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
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
        case .tccd: TCCDView(patient: patient)
        case .seizure: SeizureView(patient: patient)
        case .twoHelps2b: TwoHelps2BView(patient: patient)
        case .ceeg: CEEGView(patient: patient)
        case .esus: ESUSView(patient: patient)
        case .antithrombotics: AntithromboticsView(patient: patient)
        }
    }
}

/// Two columns of tiles; one column with the largest text sizes.
private struct MenuGrid<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: typeSize.isAccessibilitySize ? 1 : 2), spacing: 12) {
            content()
        }
        .buttonStyle(.plain)
    }
}

private struct MenuTile: View {
    let title: String
    let subtitle: String
    let systemImage: String
    var large = false
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.system(size: large ? 40 : 32))
                .foregroundStyle(Color.accentColor)
                .frame(height: large ? 50 : 40)
            Text(verbatim: title).font(large ? .title3.bold() : .headline)
                .lineLimit(2).minimumScaleFactor(0.75)
            Text(verbatim: subtitle).font(.caption).foregroundStyle(.secondary)
                .lineLimit(3).minimumScaleFactor(0.85)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 12).padding(.vertical, 16)
        // Top alignment keeps pictograms and titles level when one title takes two lines.
        .frame(maxWidth: .infinity, minHeight: large ? 180 : 150, maxHeight: .infinity, alignment: .top)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18))
        .contentShape(RoundedRectangle(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }
}

/// One tile over the full width, with the pictogram beside the text.
private struct WideMenuTile: View {
    let section: ModuleSection
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: section.systemImage).font(.system(size: 32)).foregroundStyle(Color.accentColor).frame(width: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: section.title).font(.title3.bold())
                Text(verbatim: section.subtitle).font(.caption).foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 80)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18))
        .contentShape(RoundedRectangle(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }
}

extension ModuleSection {
    var systemImage: String {
        switch self {
        case .consciousness: return "brain.head.profile"
        case .pathology: return "cross.case.fill"
        case .doppler: return "waveform.path.ecg"
        case .brainDeath: return "list.bullet.clipboard.fill"
        case .surgery: return "scissors"
        }
    }
}

extension Pathology {
    var systemImage: String {
        switch self {
        case .stroke: return "brain"
        case .intracerebralHaemorrhage: return "drop.fill"
        case .subarachnoidHaemorrhage: return "drop.halffull"
        case .spinalCordInjury: return "figure.stand"
        case .postAnoxicComa: return "bolt.heart.fill"
        case .epilepsy: return "bolt.fill"
        }
    }
}

extension AssessmentModuleID {
    var systemImage: String {
        switch self {
        case .crsrFast: return "hand.point.up.left.fill"
        case .gcs: return "eye.fill"
        case .four: return "4.circle.fill"
        case .sedationDelirium: return "moon.zzz.fill"
        case .nihss: return "list.number"
        case .strokeBP: return "gauge.with.dots.needle.67percent"
        case .ichScore: return Pathology.intracerebralHaemorrhage.systemImage
        case .modifiedFisher: return Pathology.subarachnoidHaemorrhage.systemImage
        case .isncsci: return Pathology.spinalCordInjury.systemImage
        case .postAnoxic: return Pathology.postAnoxicComa.systemImage
        case .brainDeath: return ModuleSection.brainDeath.systemImage
        case .tccd: return ModuleSection.doppler.systemImage
        case .seizure: return "timer"
        case .twoHelps2b: return "chart.bar.fill"
        case .ceeg: return "circle.grid.3x3.fill"
        case .esus: return "questionmark.circle.fill"
        case .antithrombotics: return ModuleSection.surgery.systemImage
        }
    }
}
