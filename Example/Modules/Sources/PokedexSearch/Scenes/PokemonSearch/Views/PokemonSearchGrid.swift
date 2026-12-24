import PokedexCore
import PokedexUI
import SwiftUI
import UI

struct PokemonSearchGrid: View {
    @Environment(\.dynamicTypeSize) private var size
    let cards: [PokemonCardModel]
    let types: [Pokemon.ElementalType]
    let status: PokemonSearchViewModel.Status
    let hasNext: Bool
    let savedIDs: Set<Pokemon.Identifier>
    let pokemonSelected: (Pokemon.Summary) -> Void
    let bookmarkButtonTapped: (Pokemon.Summary) -> Void
    let paginationRetryButtonTapped: @MainActor () async -> Void
    let paginationFooterAppeared: @MainActor () async -> Void

    var body: some View {
        let minimum: CGFloat = size.isAccessibilitySize ? 300 : (size > .large ? 175 : 145)
        return LazyVGrid(columns: [GridItem(.adaptive(minimum: minimum), spacing: 14, alignment: .top)], spacing: 14) {
            if status == .loading {
                ForEach(0..<6, id: \.self) { index in
                    PokemonSearchCardPlaceholder()
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(.loadingPokedex)
                        .accessibilityHidden(index != 0)
                }
            }
            ForEach(cards) { model in
                ZStack(alignment: .topTrailing) {
                    PokemonSearchCard(model: model, availableTypes: types, pokemonSelected: pokemonSelected)
                    PokemonSearchBookmarkButton(
                        pokemon: model.pokemon,
                        isSaved: savedIDs.contains(model.pokemon.id),
                        bookmarkButtonTapped: bookmarkButtonTapped
                    )
                }
            }
            if hasNext {
                switch status {
                    case .ready, .more:
                        ProgressView()
                            .frame(maxWidth: .infinity, minHeight: 80)
                            .accessibilityLabel(.loadingMore)
                            .id(cards.last?.id)
                            .task {
                                if status == .ready { await paginationFooterAppeared() }
                            }
                    case .moreFailed:
                        AsyncButton(.retryPagination, action: paginationRetryButtonTapped)
                    default:
                        EmptyView()
                }
            }
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.bottom, Spacing.medium)
    }
}
