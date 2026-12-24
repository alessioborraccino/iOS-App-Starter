import PokedexCore
import PokedexUI
import SwiftData
import SwiftUI
import UI

struct PokemonDetailScreen: View {
    @Environment(\.locale) private var locale
    @Environment(\.splitDetailWidth) private var splitDetailWidth
    @ScaledMetric(relativeTo: .headline) private var minimumTitleWidth: CGFloat = 400
    typealias Context = ViewContext<PokemonDetailViewModel, any PokemonDetailInteracting>
    @State private var viewContext = PokemonDetailConfigurator.context
    @Query private var bookmarks: [PokemonBookmark]
    private let pokemon: Pokemon.Summary

    init(pokemon: Pokemon.Summary) {
        self.pokemon = pokemon
        _bookmarks = Query(filter: PokemonBookmark.matching(pokemon.id))
    }

    var body: some View {
        @Bindable var viewModel = viewContext.viewModel
        let interactor = viewContext.interactor
        let name = pokemon.title(preferences: [locale.identifier])
        let shouldUseCardTitle = (splitDetailWidth ?? .infinity) < minimumTitleWidth
        ContentView(viewModel: viewModel, cardTitle: shouldUseCardTitle ? name : nil) {
            await interactor.retryButtonTapped(pokemon)
        }
        .bookmarkFailureAlert(isPresented: $viewModel.saveFailed)
        .task { await interactor.viewAppeared(pokemon) }
        .onDisappear { interactor.viewDisappeared() }
        .navigationTitle(shouldUseCardTitle ? "" : name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(
                    .bookmarkTitle(isSaved: !bookmarks.isEmpty),
                    systemImage: bookmarks.isEmpty ? "bookmark" : "bookmark.fill"
                ) {
                    interactor.bookmarkButtonTapped(pokemon)
                }
            }
        }
    }
}

extension PokemonDetailScreen {
    fileprivate struct ContentView: View {
        let viewModel: PokemonDetailViewModel
        let cardTitle: String?
        let retryButtonTapped: @MainActor () async -> Void

        var body: some View {
            if viewModel.loadFailed && viewModel.info == nil {
                VStack {
                    if let cardTitle { Text(cardTitle).font(.headline).accessibilityAddTraits(.isHeader) }
                    LoadFailureView(retry: retryButtonTapped)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .pokedexBackground
            } else {
                PokemonDetailLayout(info: viewModel.info, title: cardTitle)
            }
        }
    }
}

#if DEBUG
    @MainActor private func detail(isLoaded: Bool = false, hasFailed: Bool = false) -> some View {
        let viewModel = PokemonDetailViewModel()
        viewModel.loadFailed = hasFailed
        if isLoaded {
            viewModel.info = .init(
                number: "#0001",
                artwork: nil,
                sprite: nil,
                types: [.init(slug: "grass"), .init(slug: "poison")],
                height: .init(value: 0.7, unit: .meters),
                weight: .init(value: 6.9, unit: .kilograms),
                baseStatistics: [
                    .init(name: "HP", value: "45", progress: 45.0 / 255),
                    .init(name: "Attack", value: "49", progress: 49.0 / 255),
                ]
            )
        }
        return NavigationStack { PokemonDetailScreen.ContentView(viewModel: viewModel, cardTitle: nil, retryButtonTapped: {}).navigationTitle("Bulbasaur").navigationBarTitleDisplayMode(.inline) }
    }

    #Preview("Loading detail") { detail() }
    #Preview("Detail") { detail(isLoaded: true).preferredColorScheme(.dark) }
    #Preview("Detail unavailable") { detail(hasFailed: true) }
#endif
