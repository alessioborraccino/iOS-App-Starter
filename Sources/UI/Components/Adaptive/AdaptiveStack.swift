import SwiftUI

/// Keeps child identity stable as the available width changes.
public struct AdaptiveStack<Content: View>: View {
    @State private var isHorizontal = false
    private let minimumHorizontalWidth: CGFloat
    private let spacing: CGFloat
    private let content: (Axis) -> Content

    public init(minimumHorizontalWidth: CGFloat, spacing: CGFloat, @ViewBuilder content: @escaping (Axis) -> Content) {
        self.minimumHorizontalWidth = minimumHorizontalWidth
        self.spacing = spacing
        self.content = content
    }

    public var body: some View {
        let minimumWidth = minimumHorizontalWidth
        let layout =
            isHorizontal
            ? AnyLayout(HStackLayout(alignment: .top, spacing: spacing))
            : AnyLayout(VStackLayout(spacing: spacing))
        layout { content(isHorizontal ? .horizontal : .vertical) }
            .frame(maxWidth: .infinity)
            .onGeometryChange(for: Bool.self) {
                $0.size.width >= minimumWidth
            } action: {
                isHorizontal = $0
            }
    }
}
