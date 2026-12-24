import Core
import Foundation

extension DIContainer {

    public var urlDataLoader: Dependency<any URLDataLoader> {
        dependency(scope: .cached) { URLSession(configuration: .default) }
    }

    /// Uses the supplied transport and decoder.
    public var customHTTPRepository:
        ParameterizedDependency<
            (loader: any URLDataLoader, decoder: JSONDecoder), any HTTPRepository
        >
    {
        parameterizedDependency { parameters in
            DefaultHTTPRepository(loader: parameters.loader, decoder: parameters.decoder)
        }
    }

    public var httpRepository: Dependency<any HTTPRepository> {
        dependency {
            self.customHTTPRepository((loader: self.urlDataLoader(), decoder: JSONDecoder()))
        }
    }
}
