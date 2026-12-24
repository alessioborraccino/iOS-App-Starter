import SwiftUI

public struct Card<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    private let tint: Color?
    private let inset: CGFloat
    private let cornerRadius: CGFloat
    private let content: Content

    public init(
        tint: Color? = nil,
        inset: CGFloat = Spacing.medium,
        cornerRadius: CGFloat = CornerRadius.large,
        @ViewBuilder content: () -> Content
    ) {
        self.tint = tint
        self.inset = inset
        self.cornerRadius = cornerRadius
        self.content = content()
    }

    public var body: some View {
        let fill = tint.map { ColorPalette.tintedSurface($0, scheme: scheme) } ?? ColorPalette().surface
        content
            .padding(inset)
            .background(fill, in: .rect(cornerRadius: cornerRadius))
    }
}
