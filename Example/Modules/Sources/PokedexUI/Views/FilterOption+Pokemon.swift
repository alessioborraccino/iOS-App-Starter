import PokedexCore
import SwiftUI
import UI

extension FilterOption {
    package init(title: Text, type: Pokemon.ElementalType?, action: @escaping @MainActor () -> Void) {
        if let type {
            self.init(id: type.slug, title: title, systemImage: type.symbol, tint: type.tint, action: action)
        } else {
            self.init(all: title, clearTitle: { Text(.clearFilters($0)) }, action: action)
        }
    }
}

extension FilterScrollView {
    package init(filterBar: FilterBar, query: String = "", @ViewBuilder content: () -> Content) {
        self.init(filterBar: filterBar, filterLabel: Text(.filterByType), query: query, content: content)
    }
}
