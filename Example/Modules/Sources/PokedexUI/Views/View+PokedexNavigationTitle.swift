import SwiftUI
import UI

extension View {
    package func pokedexNavigationTitle(_ title: LocalizedStringResource) -> some View {
        localizedNavigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(title)
                        .font(.title.bold())
                        .accessibilityAddTraits(.isHeader)
                }
            }
    }
}
