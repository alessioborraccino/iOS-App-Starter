import SwiftUI

/// A noninteractive label. FilterBar uses this label for each FilterOption.
public struct Pill: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.controlSize) private var controlSize
    @ScaledMetric(relativeTo: .subheadline) private var imageSize: CGFloat = 18
    private enum Icon {
        case system(String)
        case custom(Image)
    }

    private let title: Text
    private let icon: Icon?
    private let tint: Color?
    private let isSelected: Bool

    private var isFilter = false
    private var resetTitles: (all: Text, clear: Text)?

    init(filter: FilterOption, selectedIDs: Set<String>) {
        switch filter.kind {
            case .option(let id, let symbol, let tint):
                let isSelected = selectedIDs.contains(id)
                self.init(filter.title, systemImage: isSelected ? "checkmark" : symbol, tint: tint, isSelected: isSelected)
            case .reset(let clearTitle):
                self.init(selectedIDs.isEmpty ? filter.title : clearTitle(selectedIDs.count), isSelected: selectedIDs.isEmpty)
                // Reserve space for both states, including two-digit counts.
                resetTitles = (filter.title, clearTitle(20))
        }
        isFilter = true
    }

    public init(_ title: Text, systemImage: String? = nil, tint: Color? = nil, isSelected: Bool = false) {
        self.title = title
        icon = systemImage.map(Icon.system)
        self.tint = tint
        self.isSelected = isSelected
    }

    /// Custom artwork keeps its aspect ratio. Use template rendering to apply the pill tint.
    public init(_ title: Text, image: Image, tint: Color? = nil, isSelected: Bool = false) {
        self.title = title
        icon = .custom(image)
        self.tint = tint
        self.isSelected = isSelected
    }

    // Compact text badges can shrink without changing filter or icon geometry.
    private var isCompact: Bool {
        !isFilter && icon == nil && !isSelected && tint == nil && (controlSize == .small || controlSize == .mini)
    }

    private var horizontalInset: CGFloat {
        if isCompact { return controlSize == .mini ? 9 : 12 }
        if isFilter { return 12 }
        return tint == nil ? Spacing.medium : 14
    }

    public var body: some View {
        HStack(spacing: 6) {
            if let icon {
                Group {
                    switch icon {
                        case .system(let name):
                            Image(systemName: name)
                                .frame(width: isFilter ? imageSize : nil)
                        case .custom(let image):
                            image.resizable().scaledToFit()
                                .frame(width: imageSize, height: imageSize)
                    }
                }
                .foregroundStyle(iconColor)
                .accessibilityHidden(true)
            }
            if let resetTitles {
                ZStack {
                    resetTitles.all.hidden()
                    resetTitles.clear.hidden()
                    title
                }
                .monospacedDigit()
            } else {
                title
            }
            if !isFilter && isSelected && tint != nil {
                Image(systemName: "checkmark").accessibilityHidden(true)
            }
        }
        .font((isCompact && controlSize == .mini ? Font.caption : .subheadline).weight(.semibold))
        .foregroundStyle(isSelected && tint == nil ? ColorPalette().background : Color.primary)
        .padding(.horizontal, horizontalInset)
        .padding(.vertical, isCompact ? (controlSize == .mini ? 4 : 6) : Spacing.small)
        .fixedSize(horizontal: isFilter, vertical: false)
        .frame(maxWidth: isFilter ? .infinity : nil, minHeight: isCompact ? nil : 36)
        .background(fill, in: Capsule())
        .overlay {
            if isSelected, let tint { Capsule().strokeBorder(tint, lineWidth: 2) }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var iconColor: Color {
        if isFilter && isSelected { return .primary }
        return tint ?? (isSelected ? ColorPalette().background : Color.primary)
    }

    private var fill: Color {
        if isCompact { return ColorPalette().surface.opacity(0.75) }
        if isFilter && isSelected, let tint { return tint.opacity(0.38) }
        if let tint { return ColorPalette.tintedSurface(tint, scheme: scheme) }
        return isSelected ? .primary : ColorPalette().surface
    }
}
