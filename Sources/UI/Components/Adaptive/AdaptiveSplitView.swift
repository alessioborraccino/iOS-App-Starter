import SwiftUI

struct SplitPresentation: Equatable {
    let width: CGFloat
    let minimumColumnWidth: CGFloat
    let isExpanded: Bool

    var supportsSplit: Bool { width >= minimumColumnWidth * 2 + 1 }
    var primaryWidth: CGFloat {
        isExpanded ? 0 : max(minimumColumnWidth, width * 0.49)
    }
}

/// Pushes details in compact windows and opens a second pane when both columns fit.
public struct AdaptiveSplitView<Item: Identifiable & Hashable, Primary: View, Detail: View>: View {
    @Environment(\.accessibilityReduceMotion) private var shouldReduceMotion
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Binding private var selection: Item?
    @State private var isExpanded = false
    private let minimumColumnWidth: CGFloat
    private let primary: () -> Primary
    private let detail: (Item) -> Detail
    private let expandTitle: LocalizedStringResource
    private let collapseTitle: LocalizedStringResource
    private let closeTitle: LocalizedStringResource

    public init(
        selection: Binding<Item?>,
        minimumColumnWidth: CGFloat,
        expandTitle: LocalizedStringResource,
        collapseTitle: LocalizedStringResource,
        closeTitle: LocalizedStringResource,
        @ViewBuilder primary: @escaping () -> Primary,
        @ViewBuilder detail: @escaping (Item) -> Detail
    ) {
        _selection = selection
        self.minimumColumnWidth = minimumColumnWidth
        self.expandTitle = expandTitle
        self.collapseTitle = collapseTitle
        self.closeTitle = closeTitle
        self.primary = primary
        self.detail = detail
    }

    public var body: some View {
        GeometryReader { proxy in
            let layout = SplitPresentation(width: proxy.size.width, minimumColumnWidth: minimumColumnWidth, isExpanded: isExpanded)
            let isSplit = layout.supportsSplit && verticalSizeClass != .compact
            let showsDetail = isSplit && selection != nil
            let hidesPrimary = showsDetail && isExpanded
            let detailWidth = max(0, proxy.size.width - layout.primaryWidth)
            let motion: Animation? = shouldReduceMotion ? nil : .smooth(duration: 0.34)
            ZStack(alignment: .trailing) {
                NavigationStack(path: compactPath(isSplit: isSplit)) {
                    primary()
                        .ignoresSafeArea(.container, edges: showsDetail ? .trailing : [])
                        .environment(\.splitSelection, SplitSelection(id: showsDetail ? selection?.id : nil))
                        .navigationDestination(for: Item.self) { item in
                            detail(item).id(item.id)
                        }
                }
                .frame(width: showsDetail ? max(minimumColumnWidth, layout.primaryWidth) : proxy.size.width)
                .frame(maxWidth: .infinity, alignment: .leading)
                .opacity(hidesPrimary ? 0 : 1)
                .allowsHitTesting(!hidesPrimary)
                .accessibilityHidden(hidesPrimary)
                if isSplit, let selection {
                    NavigationStack {
                        detail(selection)
                            .id(selection.id)
                            .environment(\.splitDetailWidth, isExpanded ? nil : detailWidth)
                            .toolbar {
                                ToolbarItemGroup(placement: .topBarLeading) {
                                    Button(
                                        isExpanded ? collapseTitle : expandTitle,
                                        systemImage: isExpanded ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right"
                                    ) {
                                        withAnimation(motion) { isExpanded.toggle() }
                                    }
                                    Button(closeTitle, systemImage: "xmark") {
                                        self.selection = nil
                                    }
                                }
                            }
                    }
                    .frame(width: detailWidth)
                    .overlay(alignment: .leading) {
                        if !isExpanded { Divider() }
                    }
                    .transition(shouldReduceMotion ? .identity : .move(edge: .trailing))
                }
            }
            .animation(isSplit ? motion : nil, value: selection != nil)
            .onChange(of: showsDetail) { _, isVisible in
                if !isVisible { isExpanded = false }
            }
        }
    }

    // A resize can pop the compact destination without dismissing the selected item.
    private func compactPath(isSplit: Bool) -> Binding<[Item]> {
        Binding(
            get: { isSplit ? [] : selection.map { [$0] } ?? [] },
            set: { if !isSplit { selection = $0.last } }
        )
    }
}

/// Lets rows highlight the item visible in the adjacent pane.
public struct SplitSelection {
    fileprivate let id: AnyHashable?

    public func contains<ID: Hashable>(_ candidate: ID) -> Bool {
        id == AnyHashable(candidate)
    }
}

extension EnvironmentValues {
    /// Width of the detail pane while the primary pane is visible.
    @Entry public var splitDetailWidth: CGFloat? = nil
    @Entry public var splitSelection = SplitSelection(id: nil)
}
