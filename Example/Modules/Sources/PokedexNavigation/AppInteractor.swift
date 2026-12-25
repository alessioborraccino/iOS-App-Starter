import Core
import PokedexCore
import UI

@MainActor protocol AppInteracting: AnyObject {
    func viewLoaded()
}

@MainActor final class AppInteractor: AppInteracting {
    private let presenter: AppPresenter
    private var hasLoaded = false

    init(presenter: AppPresenter) { self.presenter = presenter }

    func viewLoaded() {
        guard !hasLoaded else { return }
        hasLoaded = true

        let container = DIContainer.shared
        container.imageCachePolicy.register { .publicImages }
        do {
            _ = try container.pokemonDatabase()
            presenter.presentReady()
        } catch {
            presenter.presentStorageFailure()
        }
    }
}
