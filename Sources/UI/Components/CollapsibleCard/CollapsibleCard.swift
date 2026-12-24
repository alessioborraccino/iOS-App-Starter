import SwiftUI

/// The parent owns expansion state, including when a lazy container recreates this card.
public struct CollapsibleCard<Header: View, Content: View>: View {
    @Environment(\.accessibilityReduceMotion) private var shouldReduceMotion
    @Binding private var isExpanded: Bool
    private let tint: Color?
    private let accessibilityValue: Text
    private let header: Header
    private let content: () -> Content

    public init(
        isExpanded: Binding<Bool>,
        tint: Color? = nil,
        accessibilityValue: Text,
        @ViewBuilder header: () -> Header,
        @ViewBuilder content: @escaping () -> Content
    ) {
        _isExpanded = isExpanded
        self.tint = tint
        self.accessibilityValue = accessibilityValue
        self.header = header()
        self.content = content
    }

    public var body: some View {
        Card(tint: tint, inset: Spacing.small, cornerRadius: 28) {
            VStack(spacing: Spacing.extraSmall) {
                Button {
                    withAnimation(shouldReduceMotion ? nil : .snappy) { isExpanded.toggle() }
                } label: {
                    HStack(spacing: Spacing.small) {
                        header
                        Image(systemName: "chevron.down")
                            .font(.system(size: 19, weight: .bold))
                            .rotationEffect(.degrees(isExpanded ? 0 : -90))
                            .frame(width: 36, height: 36)
                            .background(ColorPalette().surface.opacity(0.82), in: Circle())
                            .accessibilityHidden(true)
                    }
                    .padding(.leading, 10)
                    .padding(.trailing, Spacing.extraSmall)
                    .frame(maxWidth: .infinity, minHeight: Spacing.huge, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityValue(accessibilityValue)

                if isExpanded { content() }
            }
        }
    }
}
