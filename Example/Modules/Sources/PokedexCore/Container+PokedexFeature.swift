import Core
import Networking
import SwiftData

extension DIContainer {
    var pokemonStoreConfiguration: Dependency<ModelConfiguration> {
        dependency { ModelConfiguration() }
    }

    public var pokemonDatabase: Dependency<Result<ModelContainer, any Error>> {
        dependency(scope: .cached) {
            Result { try ModelContainer(for: PokemonBookmark.self, configurations: self.pokemonStoreConfiguration()) }
        }
    }

    package var pokemonLibrary: MainActorDependency<any PokemonLibrary> {
        dependency { @MainActor in
            SwiftDataPokemonLibrary(database: self.pokemonDatabase())
        }
    }

    var pokemonRepository: Dependency<any PokemonRepository> {
        dependency { RemotePokemonRepository(http: self.httpRepository()) }
    }

    var pokemonDetailsCache: Dependency<any InMemoryCache<Pokemon.Identifier, Pokemon>> {
        dependency { LRUCache<Pokemon.Identifier, Pokemon, 100>() }
    }

    package var pokemonService: Dependency<any PokemonService> {
        dependency(scope: .cached) {
            DefaultPokemonService(repository: self.pokemonRepository(), details: self.pokemonDetailsCache())
        }
    }
}
