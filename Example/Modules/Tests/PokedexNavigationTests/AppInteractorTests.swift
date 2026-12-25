import Core
import FactoryTesting
import Foundation
import PokedexCore
import SwiftData
import Synchronization
import Testing
import UI

@testable import PokedexNavigation

@MainActor @Suite(.container) struct AppInteractorTests {
    @Test
    func `given an available store, when the app loads twice, then setup runs once and the tabs are ready`() throws {

        let container = DIContainer.shared
        let database = try ModelContainer(for: PokemonBookmark.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        container.pokemonDatabase.register { database }
        let model = AppViewModel()
        let interactor = AppInteractor(presenter: AppPresenter(viewModel: model))
        #expect(model.state == .loading)
        interactor.viewLoaded()
        #expect(model.state == .ready)
        #expect(container.imageCachePolicy() == .publicImages)
        container.pokemonDatabase.register { throw URLError(.cannotOpenFile) }
        interactor.viewLoaded()
        #expect(model.state == .ready)
    }

    @Test
    func `given unavailable storage, when the app loads twice, then only one attempt is made and the error remains visible`() {

        let attempts = Mutex(0)
        DIContainer.shared.pokemonDatabase.register {
            attempts.withLock { $0 += 1 }
            throw URLError(.cannotOpenFile)
        }
        let model = AppViewModel()
        let interactor = AppInteractor(presenter: AppPresenter(viewModel: model))
        #expect(attempts.withLock { $0 } == 0)
        interactor.viewLoaded()
        interactor.viewLoaded()
        #expect(attempts.withLock { $0 } == 1)
        #expect(model.state == .storageFailure)
    }
}
