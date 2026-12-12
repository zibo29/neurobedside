import SwiftUI

// Pure black (OLED) surfaces and readable text on coloured fills in dark mode. Light mode is unchanged.

private struct OLEDBackground: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    func body(content: Content) -> some View {
        content
            .scrollContentBackground(colorScheme == .dark ? .hidden : .automatic)
            .background { if colorScheme == .dark { Color.black.ignoresSafeArea() } }
    }
}

extension View {
    /// iOS draws sheets in dark grey in dark mode; this makes them pure black.
    func oledBackground() -> some View { modifier(OLEDBackground()) }
}

/// Fixed bars at the top or bottom: system bar material in light mode, pure black in dark mode.
struct BarSurface: ShapeStyle {
    func resolve(in environment: EnvironmentValues) -> AnyShapeStyle {
        environment.colorScheme == .dark ? AnyShapeStyle(Color.black) : AnyShapeStyle(.bar)
    }
}

/// Text or icon on a coloured fill. White, except in dark mode on bright fills (green, orange, teal, yellow),
/// where white is hard to read and black is used. With no fill, `otherwise` is used.
struct OnFill: ShapeStyle {
    var fill: Color?
    var otherwise: Color
    init(_ fill: Color?, otherwise: Color = .primary) {
        self.fill = fill
        self.otherwise = otherwise
    }
    func resolve(in environment: EnvironmentValues) -> Color {
        guard let fill else { return otherwise }
        guard environment.colorScheme == .dark else { return .white }
        let c = fill.resolve(in: environment)
        let luminance = 0.2126 * c.linearRed + 0.7152 * c.linearGreen + 0.0722 * c.linearBlue
        return luminance > 0.35 ? .black : .white
    }
}
