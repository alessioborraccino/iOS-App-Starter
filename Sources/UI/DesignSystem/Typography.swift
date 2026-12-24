import SwiftUI

public enum Typography: CaseIterable, Hashable, Sendable {
    case largeTitle, title, title2, title3, headline, body, subheadline, callout, footnote, caption

    /// SwiftUI text styles scale with Dynamic Type.
    public var font: Font {
        switch self {
            case .largeTitle: .largeTitle
            case .title: .title
            case .title2: .title2
            case .title3: .title3
            case .headline: .headline
            case .body: .body
            case .subheadline: .subheadline
            case .callout: .callout
            case .footnote: .footnote
            case .caption: .caption
        }
    }

    public var textStyle: Font.TextStyle {
        switch self {
            case .largeTitle: .largeTitle
            case .title: .title
            case .title2: .title2
            case .title3: .title3
            case .headline: .headline
            case .body: .body
            case .subheadline: .subheadline
            case .callout: .callout
            case .footnote: .footnote
            case .caption: .caption
        }
    }

    /// Overrides individual styles while retaining system fonts for the rest.
    public struct Scale: Sendable {
        public var overrides: [Typography: Font]

        public init(overrides: [Typography: Font] = [:]) {
            self.overrides = overrides
        }

        public subscript(_ style: Typography) -> Font {
            overrides[style] ?? style.font
        }
    }
}
