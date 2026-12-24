import Observation
import PokedexCore

@MainActor @Observable
final class PokedexTabViewModel {
    enum Tab { case home, search, settings }

    var selectedTab = Tab.home
    var homeSelection: Pokemon.Summary?
    var searchSelection: Pokemon.Summary?

    func selectHome(_ pokemon: Pokemon.Summary) {
        homeSelection = pokemon
    }

    func selectSearch(_ pokemon: Pokemon.Summary) {
        searchSelection = pokemon
    }

    func searchButtonTapped() {
        searchSelection = nil
        selectedTab = .search
    }
}
