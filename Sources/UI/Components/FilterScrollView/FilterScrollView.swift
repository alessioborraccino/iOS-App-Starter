import SwiftUI

public struct FilterScrollView<Content: View>: View {
    private let filterBar: FilterBar
    private let filterLabel: Text
    private let query: String
    private let content: Content
    @State private var position = ScrollPosition(edge: .top)
    @State private var filterHeight: CGFloat = 0

    public init(
        filterBar: FilterBar,
        filterLabel: Text,
        query: String = "",
        @ViewBuilder content: () -> Content
    ) {
        self.filterBar = filterBar
        self.filterLabel = filterLabel
        self.query = query
        self.content = content()
    }

    public var body: some View {
        ScrollView {
            content
                .padding(.top, filterBar.isEmpty ? 0 : filterHeight + 12)
        }
        .scrollPosition($position)
        .onChange(of: filterBar.selectedIDs) { position.scrollTo(edge: .top) }
        .onChange(of: query) { position.scrollTo(edge: .top) }
        .overlay(alignment: .top) {
            if !filterBar.isEmpty {
                filterBar
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel(filterLabel)
                    .padding(.vertical, Spacing.extraSmall)
                    .contentShape(.rect(cornerRadius: 26))
                    .clipShape(RoundedRectangle(cornerRadius: 26))
                    .background {
                        Color.clear.glassEffect(.regular.tint(ColorPalette().surface.opacity(0.35)), in: RoundedRectangle(cornerRadius: 26))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, Spacing.extraSmall)
                    .onGeometryChange(for: CGFloat.self) {
                        $0.size.height
                    } action: {
                        filterHeight = $0
                    }
            }
        }
    }
}
