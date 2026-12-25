import Core
import Observation
import PokedexCore
import PokedexDetail

@MainActor @Observable
final class PokedexTabViewModel {
    enum Tab { case home, search, settings }

    @ObservationIgnored
    @Injected(\.pokedexDetailConfigurator) private var detail: any PokedexDetailConfiguring

    var selectedTab = Tab.home
    var homeSelection: PokemonDetailScreen.Context?
    var searchSelection: PokemonDetailScreen.Context?

    func selectHome(_ pokemon: Pokemon.Summary) {
        homeSelection = detail.makeContext(for: pokemon)
    }

    func selectSearch(_ pokemon: Pokemon.Summary) {
        searchSelection = detail.makeContext(for: pokemon)
    }

    func searchButtonTapped() {
        searchSelection = nil
        selectedTab = .search
    }
}
