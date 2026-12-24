import FactoryTesting
import Foundation
import Testing

@testable import Core

@Suite(.container) struct InjectedTests {
    @Test
    func `given an override, when resetting after injection, then the original reference remains captured`() {

        let service = KeychainServiceMock()
        DIContainer.shared.keychain.register { service }
        let injected = Injected(\.keychain)
        DIContainer.shared.keychain.reset()
        #expect(injected.wrappedValue as AnyObject === service)
        #expect(Injected(\.keychain).wrappedValue as AnyObject !== service)
    }

    @Test @MainActor
    func `given a main actor registration, when injecting, then resolution uses the current override`() {

        DIContainer.shared.titleForInjection.register { "override" }
        let injected = Injected(\.titleForInjection)
        DIContainer.shared.titleForInjection.reset()
        #expect(injected.wrappedValue == "override")
        #expect(Injected(\.titleForInjection).wrappedValue == "default")
    }
}

extension DIContainer {
    fileprivate var titleForInjection: MainActorDependency<String> {
        dependency { @MainActor in "default" }
    }
}
