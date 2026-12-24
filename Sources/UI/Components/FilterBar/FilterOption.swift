import SwiftUI

/// Describes a filter button. The bar derives its selected state from the selection.
public struct FilterOption: Identifiable {
    enum Kind {
        case option(id: String, symbol: String, tint: Color)
        case reset(clearTitle: (Int) -> Text)
    }

    let kind: Kind
    let title: Text
    let action: @MainActor () -> Void

    public var id: String? {
        guard case .option(let id, _, _) = kind else { return nil }
        return id
    }

    public init(id: String, title: Text, systemImage: String, tint: Color, action: @escaping @MainActor () -> Void) {
        kind = .option(id: id, symbol: systemImage, tint: tint)
        self.title = title
        self.action = action
    }

    public init(all title: Text, clearTitle: @escaping (Int) -> Text, action: @escaping @MainActor () -> Void) {
        kind = .reset(clearTitle: clearTitle)
        self.title = title
        self.action = action
    }
}
