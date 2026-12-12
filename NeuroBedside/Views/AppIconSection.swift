import SwiftUI

/// Home-screen icon. "Automatic" is the main icon, which follows the iOS Home Screen style (Customize > Dark > Auto);
/// the other two stay the same in every style.
enum AppIconChoice: String, CaseIterable, Identifiable {
    case automatic, light, dark
    var id: String { rawValue }
    /// Name in the asset catalog; nil = main icon.
    var iconName: String? {
        switch self {
        case .automatic: return nil
        case .light: return "AppIconLight"
        case .dark: return "AppIconDark"
        }
    }
    var title: LocalizedStringKey {
        switch self {
        case .automatic: return "Automatic icon"
        case .light: return "Light icon"
        case .dark: return "Dark icon"
        }
    }
    @MainActor static var current: AppIconChoice {
        let name = UIApplication.shared.alternateIconName
        return allCases.first { $0.iconName == name } ?? .automatic
    }
}

struct AppIconSection: View {
    @State private var choice = AppIconChoice.automatic
    @State private var failed = false

    var body: some View {
        if UIApplication.shared.supportsAlternateIcons {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    Label("App icon", systemImage: "app.badge.checkmark")
                    HStack(alignment: .top, spacing: 8) {
                        ForEach(AppIconChoice.allCases) { c in
                            Button { select(c) } label: { cell(c) }
                                .buttonStyle(.plain)
                                .accessibilityAddTraits(choice == c ? .isSelected : [])
                        }
                    }
                }
                .padding(.vertical, 4)
            } footer: {
                Text("Automatic follows the Home Screen style: touch and hold the Home Screen, then Customize > Dark > Auto.")
            }
            .onAppear { choice = .current }
            .alert("The icon could not be changed.", isPresented: $failed) { Button("Close", role: .cancel) {} }
        }
    }

    private func select(_ c: AppIconChoice) {
        guard c != choice else { return }
        choice = c   // shown at once: iOS can take a few seconds to confirm
        Task { @MainActor in
            do { try await UIApplication.shared.setAlternateIconName(c.iconName) } catch { failed = true }
            choice = .current
        }
    }

    private func cell(_ c: AppIconChoice) -> some View {
        VStack(spacing: 6) {
            preview(c)
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .padding(4)
                .overlay {
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(choice == c ? Color.accentColor : .clear, lineWidth: 3)
                }
            HStack(spacing: 4) {
                if choice == c { Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.accentColor) }
                Text(c.title).multilineTextAlignment(.center)
            }
            .font(.footnote)
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }

    @ViewBuilder private func preview(_ c: AppIconChoice) -> some View {
        switch c {
        case .light: Image("IconPreviewLight").resizable()
        case .dark: Image("IconPreviewDark").resizable()
        case .automatic:   // left half light, right half dark
            Image("IconPreviewLight").resizable()
                .overlay {
                    Image("IconPreviewDark").resizable()
                        .mask(HStack(spacing: 0) { Color.clear; Color.black })
                }
        }
    }
}
