import SwiftUI
import UIKit

public struct FilterBar: View {
    @Environment(\.accessibilityReduceMotion) private var shouldReduceMotion
    private let filters: [FilterOption]
    let selectedIDs: Set<String>
    private let isAdaptive: Bool
    @State private var fadedEdges: Edge.Set = []

    var isEmpty: Bool { filters.isEmpty }

    public init(filters: [FilterOption], selectedIDs: Set<String>, isAdaptive: Bool = false) {
        self.filters = filters
        self.selectedIDs = selectedIDs
        self.isAdaptive = isAdaptive
    }

    private func button(_ option: FilterOption) -> some View {
        Button(action: option.action) {
            Pill(filter: option, selectedIDs: selectedIDs)
                .frame(minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    public var body: some View {
        if isAdaptive {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Spacing.small) { ForEach(filters) { button($0) } }
                    .padding(.horizontal, Spacing.small)
                VStack(spacing: 0) {
                    ForEach(0..<2, id: \.self) { row in
                        HStack(spacing: Spacing.small) {
                            ForEach(0..<((filters.count + 1 - row) / 2), id: \.self) { column in
                                button(filters[column * 2 + row])
                            }
                        }
                    }
                }
                .padding(.horizontal, Spacing.small)
                scrollingBar
            }
        } else {
            scrollingBar
        }
    }

    private var scrollingBar: some View {
        ScrollViewReader { proxy in
            bar
                .onChange(of: selectedIDs) { previous, current in
                    guard let added = current.subtracting(previous).first else { return }
                    // Without an anchor SwiftUI scrolls only far enough to reveal the target.
                    withAnimation(shouldReduceMotion ? nil : .snappy(duration: 0.25)) {
                        proxy.scrollTo(Optional(added))
                    }
                }
        }
    }

    private func target(_ option: FilterOption) -> some View {
        button(option)
            .padding(.horizontal, 20)
            .id(option.id)
            .padding(.horizontal, -20)
    }

    private var bar: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: Spacing.small) {
                let rows = filters.count > 3 ? 2 : 1
                ForEach(0..<((filters.count + rows - 1) / rows), id: \.self) { column in
                    VStack(alignment: .leading, spacing: 0) {
                        target(filters[column * rows])
                        if rows == 2, column * rows + 1 < filters.count {
                            target(filters[column * rows + 1])
                        }
                    }
                }
            }
            .fixedSize()
            .background { HorizontalFilterLockView() }
            .scrollTargetLayout()
            .onGeometryChange(for: Edge.Set.self) { proxy in
                guard let viewport = proxy.bounds(of: .scrollView(axis: .horizontal)) else { return [] }
                var edges: Edge.Set = []
                if viewport.minX > 1 { edges.insert(.leading) }
                if viewport.maxX < proxy.size.width - 1 { edges.insert(.trailing) }
                return edges
            } action: {
                fadedEdges = $0
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .contentMargins(.vertical, 0, for: .scrollContent)
        .contentMargins(.horizontal, Spacing.small, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned(limitBehavior: .never))
        .mask {
            HStack(spacing: 0) {
                if fadedEdges.contains(.leading) {
                    LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 20)
                }
                Rectangle()
                if fadedEdges.contains(.trailing) {
                    LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 20)
                }
            }
        }
        .scrollIndicators(.hidden)
        .scrollEdgeEffectHidden(true, for: .vertical)
    }
}

// Disable bounce on the vertical axis only, without changing the results scroll view.
private struct HorizontalFilterLockView: UIViewRepresentable {
    func makeUIView(context: Context) -> LockView { LockView() }
    func updateUIView(_ view: LockView, context: Context) {}

    final class LockView: UIView {
        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil else { return }
            var ancestor = superview
            while let view = ancestor {
                if let scroll = view as? UIScrollView {
                    scroll.alwaysBounceVertical = false
                    scroll.bouncesVertically = false
                    return
                }
                ancestor = view.superview
            }
        }
    }
}
