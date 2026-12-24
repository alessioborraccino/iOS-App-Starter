import SnapshotTesting
import SwiftUI
import UI

/// Components use their ideal height. Screens use a fixed portrait viewport.
public enum SnapshotConfiguration: Sendable {
    case component
    case screen
}

/// Compares both appearances with references beside the calling test file.
/// Use distinct names for different states of the same view in one file.
@MainActor
public func assertAppearance(
    _ view: some View,
    configuration: SnapshotConfiguration = .component,
    locale: Locale = Locale(identifier: "en_US"),
    named name: String? = nil,
    usesAccessibilitySize: Bool = false,
    fileID: StaticString = #fileID,
    file: StaticString = #filePath,
    line: UInt = #line,
    column: UInt = #column
) {

    let isScreen = configuration == .screen
    let layout: SwiftUISnapshotLayout = isScreen ? .fixed(width: 390, height: 844) : .sizeThatFits
    let variant = usesAccessibilitySize ? "accessibility" : "standard"
    let reference = [name, isScreen ? "screen" : nil, locale.identifier == "en_US" ? nil : locale.identifier, variant]
        .compactMap { $0 }.joined(separator: "-")

    for scheme in [ColorScheme.light, .dark] {
        let traits = UITraitCollection {
            $0.userInterfaceStyle = scheme == .light ? .light : .dark
            $0.displayScale = 2
            $0.preferredContentSizeCategory = usesAccessibilitySize ? .accessibilityMedium : .large
        }
        let content =
            view
            .padding(isScreen ? 0 : 12)
            .frame(width: isScreen ? 390 : 320)
            .background(ColorPalette().background)
            .environment(\.locale, locale)
            .environment(\.layoutDirection, .leftToRight)
            .environment(\.colorScheme, scheme)
            .dynamicTypeSize(usesAccessibilitySize ? .accessibility1 : .large)
            .transaction { $0.disablesAnimations = true }
        assertSnapshot(
            of: content,
            as: .image(layout: layout, traits: traits),
            named: scheme == .light ? "light" : "dark",
            fileID: fileID,
            file: file,
            testName: reference,
            line: line,
            column: column
        )
    }
}
