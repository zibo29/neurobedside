import SwiftUI
import SwiftData
import LocalAuthentication

@main
struct NeuroBedsideApp: App {
    let container = LocalStore.makeContainer()

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(container)
    }
}

/// Gate: disclaimer must be accepted once; optional Face ID / passcode lock when returning to the app.
struct RootView: View {
    @AppStorage("disclaimerAcceptedVersion") private var disclaimerAccepted = 0
    @AppStorage("appLockEnabled") private var appLockEnabled = false
    @AppStorage("appearance") private var appearance = AppAppearance.system.rawValue
    @Environment(\.scenePhase) private var scenePhase
    @State private var unlocked = false

    static let disclaimerVersion = 4

    var body: some View {
        Group {
            if disclaimerAccepted < Self.disclaimerVersion {
                DisclaimerView { disclaimerAccepted = Self.disclaimerVersion }
            } else if appLockEnabled && !unlocked {
                LockView(unlock: authenticate)
            } else {
                PatientListView().investigationalBanner()
            }
        }
        .onAppear { AppAppearance(rawValue: appearance)?.apply() }
        .onChange(of: appearance) { _, new in AppAppearance(rawValue: new)?.apply() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { unlocked = false }
            if phase == .active { AppAppearance(rawValue: appearance)?.apply() }
        }
    }

    private func authenticate() {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else { unlocked = true; return }
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "Unlock patient data") { ok, _ in
            DispatchQueue.main.async { unlocked = ok }
        }
    }
}

struct LockView: View {
    let unlock: () -> Void
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "lock.fill").font(.system(size: 48))
            Text("NeuroBedside is locked").font(.title2)
            Button("Unlock", action: unlock).buttonStyle(.borderedProminent)
        }
        .onAppear(perform: unlock)
    }
}

struct DisclaimerView: View {
    let accept: () -> Void
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Investigational use only").font(.headline)
                    Text(Disclaimer.mdr)
                    Text(Disclaimer.text)
                    Text("Privacy").font(.headline)
                    Text(Disclaimer.privacy)
                }
                .padding()
            }
            .navigationTitle("Before you start")
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 0) {
                    Divider()
                    Button(action: accept) {
                        Text("I understand").font(.headline).frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .padding()
                }
                .background(BarSurface())
            }
        }
    }
}

enum Disclaimer {
    static let mdr = String(localized: """
    EU MDR: a scoring tool used for clinical decisions can count as medical device software. Treat this app as investigational only and do not rely on it to manage patients.
    """)
    static let text = String(localized: """
    NeuroBedside is an educational bedside GUIDE to help clinicians administer neurological scales and checklists (GCS, FOUR score, CRS-R FAST, RASS/CAM-ICU, NIHSS, ICH score, post-anoxic prognostication checklist) and to recognise the behaviours they describe.

    It is NOT a CE-marked medical device: investigational use only, not for clinical decision-making. It does NOT make a diagnosis. The suggested category (coma, VS/UWS, MCS−, MCS+, eMCS) is a structured summary of the behaviours you recorded, and must be interpreted by a qualified clinician together with the clinical context, confounders, repeated assessments and, where indicated, specialist evaluation (EEG, neuroimaging).

    The CRS-R FAST is validated to answer one question: conscious or not conscious (acute TBI, ICU). MCS−/MCS+/eMCS labels shown in this app are an inference from the corresponding full CRS-R items and are not a validated CRS-R FAST output.

    Cognitive-motor dissociation (covert consciousness) cannot be detected at the bedside.
    """)
    static let privacy = String(localized: """
    All data stay on this device: no account, no cloud, no camera, no network connection, no analytics. The database is encrypted by iOS when the device is locked and is excluded from iCloud backup. Do not enter patient names or other direct identifiers: use a pseudonymous label (e.g. bed number and date).
    """)
}

/// Light, dark or follow the device. Dark uses the system dark palette, whose base background is
/// pure black (#000000); sheets and bars are made black too (see DarkMode.swift).
enum AppAppearance: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    private var style: UIUserInterfaceStyle {
        switch self {
        case .system: return .unspecified
        case .light: return .light
        case .dark: return .dark
        }
    }
    /// Set on the windows: with `preferredColorScheme`, an open sheet stays dark after choosing "Device setting".
    @MainActor func apply() {
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            scene.windows.forEach { $0.overrideUserInterfaceStyle = style }
        }
    }
    var title: LocalizedStringKey {
        switch self {
        case .system: return "Device setting"
        case .light: return "Light"
        case .dark: return "Dark (OLED black)"
        }
    }
    var systemImage: String {
        switch self {
        case .system: return "iphone"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }
}

struct AppearanceSection: View {
    @AppStorage("appearance") private var appearance = AppAppearance.system.rawValue
    var body: some View {
        Section {
            Picker(selection: $appearance) {
                ForEach(AppAppearance.allCases) { a in
                    Label(a.title, systemImage: a.systemImage).tag(a.rawValue)
                }
            } label: {
                Label("Appearance", systemImage: "circle.lefthalf.filled")
            }
        }
    }
}
