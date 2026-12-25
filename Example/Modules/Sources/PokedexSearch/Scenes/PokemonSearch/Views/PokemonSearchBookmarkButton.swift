import PokedexCore
import PokedexUI
import SwiftUI
import UI

struct PokemonSearchBookmarkButton: View {
    @Environment(\.locale) private var locale
    let pokemon: Pokemon.Summary
    let isSaved: Bool
    let interactor: any PokemonSearchInteracting
    private let palette = ColorPalette()

    var body: some View {
        Button {
            interactor.bookmarkButtonTapped(pokemon)
        } label: {
            Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                .font(.body.weight(.semibold))
                .foregroundStyle(isSaved ? palette.accent : palette.primaryText)
                .frame(width: 32, height: 32)
                .background(palette.surface.opacity(0.88), in: Circle())
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(.bookmarkTitle(isSaved: isSaved))
        .accessibilityValue(Text(pokemon.title(preferences: [locale.identifier])))
        .accessibilityAddTraits(isSaved ? .isSelected : [])
        .accessibilityIdentifier("search.bookmark.\(pokemon.id.rawValue)")
    }
}
