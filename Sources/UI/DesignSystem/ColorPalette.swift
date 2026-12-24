import SwiftUI

/// Semantic colors. Copy and customize a palette at the application boundary.
public struct ColorPalette: Sendable {
    public var accent = Color("Accent", bundle: .module)
    public var secondaryAccent = Color("SecondaryAccent", bundle: .module)
    public var background = Color("Background", bundle: .module)
    public var surface = Color("Surface", bundle: .module)
    public var primaryText = Color.primary
    public var secondaryText = Color.secondary
    public var tertiaryText = Color.secondary.opacity(0.8)
    public var border = Color.primary.opacity(0.18)
    public var separator = Color("Separator", bundle: .module)
    public var success = Color("Success", bundle: .module)
    public var warning = Color("Warning", bundle: .module)
    public var error = Color("Error", bundle: .module)
    public var disabled = Color("Disabled", bundle: .module)

    public init() {}

    static func tintedSurface(_ tint: Color, scheme: ColorScheme) -> Color {
        tint.opacity(scheme == .dark ? 0.26 : 0.16)
    }
}
