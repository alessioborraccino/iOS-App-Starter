import SwiftUI

/// Reserves one line of text at the current Dynamic Type size.
public struct ShimmerLine: View {
    private let width: CGFloat
    private let font: Font

    public init(width: CGFloat, font: Font = .body) {
        self.width = width
        self.font = font
    }

    public var body: some View {
        Text(verbatim: " ")
            .font(font)
            .frame(maxWidth: width)
            .hidden()
            .overlay { ShimmerPlaceholder().padding(.vertical, 3) }
            .accessibilityHidden(true)
    }
}
