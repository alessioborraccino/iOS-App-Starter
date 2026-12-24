import Core
import Foundation

extension DIContainer {
    public var remoteLogger: Dependency<any RemoteLogger> {
        dependency(scope: .cached) { NoopRemoteLogger() }
    }

    public var log: ParameterizedDependency<String, any AppLogger> {
        parameterizedDependency { category in
            DefaultAppLogger(subsystem: Bundle.main.bundleIdentifier ?? "App", category: category, remoteLogger: self.remoteLogger())
        }
    }
}
