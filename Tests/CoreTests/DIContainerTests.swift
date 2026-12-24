import Core
import FactoryTesting
import Foundation
import Synchronization
import Testing

import class FactoryKit.Container

@Suite(.container) struct DIContainerTests {
    @Test
    func `given matching keys and types, when resolving concurrently, then each overload keeps its isolation and arguments`() async {

        let container = DIContainer()
        let plain = container.dependency(key: "same") { 1 }
        let parameterized = container.parameterizedDependency(key: "same") { (input: Int) in input + 10 }
        let isolated = container.dependency(key: "same") { @MainActor in
            MainActor.assertIsolated()
            return 2
        }
        let isolatedInput = container.parameterizedDependency(key: "same") { @MainActor (input: Int) in
            MainActor.assertIsolated()
            return input + 20
        }
        let _: Dependency<Int> = plain
        let _: ParameterizedDependency<Int, Int> = parameterized
        let _: MainActorDependency<Int> = isolated
        let _: MainActorParameterizedDependency<Int, Int> = isolatedInput

        await withTaskGroup(of: Void.self) { group in
            for index in 0..<32 {
                group.addTask {
                    #expect(plain() == 1)
                    #expect(parameterized(index) == index + 10)
                    #expect(await isolated() == 2)
                    #expect(await isolatedInput(index) == index + 20)
                }
            }
        }
    }

    @Test
    func `given cold dependencies, when tasks resolve concurrently, then only the cached constructor runs once`() async {

        let container = DIContainer()
        let cachedCount = Mutex(0)
        let transientCount = Mutex(0)
        let cached = container.dependency(key: "cached", scope: .cached) {
            cachedCount.withLock { $0 += 1 }
            return 1
        }
        let transient = container.dependency(key: "transient") {
            transientCount.withLock { $0 += 1 }
            return 2
        }

        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<32 {
                group.addTask {
                    #expect(cached() == 1)
                    #expect(transient() == 2)
                }
            }
        }
        #expect(cachedCount.withLock { $0 } == 1)
        #expect(transientCount.withLock { $0 } == 32)
    }

    @Test
    func `given throwing constructors, when tasks pass different arguments, then each task receives its own value or error`() async {

        let container = DIContainer()
        let plain = container.parameterizedDependency { (input: Int) throws(CreationError) in
            guard input.isMultiple(of: 2) else { throw .unavailable }
            return input
        }
        let isolated = container.parameterizedDependency { @MainActor (input: Int) throws(CreationError) in
            MainActor.assertIsolated()
            guard !input.isMultiple(of: 2) else { throw .unavailable }
            return input
        }
        await withTaskGroup(of: Void.self) { group in
            for index in 0..<32 {
                group.addTask {
                    let result = Result { () throws(CreationError) in try plain(index) }
                    let actorResult = await MainActor.run {
                        Result { () throws(CreationError) in try isolated(index) }
                    }
                    if index.isMultiple(of: 2) {
                        #expect(result == .success(index))
                        #expect(actorResult == .failure(.unavailable))
                    } else {
                        #expect(result == .failure(.unavailable))
                        #expect(actorResult == .success(index))
                    }
                }
            }
        }
    }

    @Test
    func `given retained shared handles, when sibling tasks override them, then each task uses its own container`() async {

        await Container.$shared.withValue(Container()) {
            let shared = DIContainer.shared
            let plain = shared.dependency { 0 }
            let parameterized = shared.parameterizedDependency { (input: Int) in input }
            let isolated = shared.dependency { @MainActor in 0 }
            let isolatedInput = shared.parameterizedDependency { @MainActor (input: Int) in input }
            await withTaskGroup(of: Void.self) { group in
                for index in 1...8 {
                    group.addTask {
                        await Container.$shared.withValue(Container()) {
                            plain.register { index }
                            parameterized.register { $0 + index }
                            isolated.register { index }
                            isolatedInput.register { $0 + index }
                            await Task.yield()
                            #expect(plain() == index)
                            #expect(parameterized(10) == 10 + index)
                            #expect(await isolated() == index)
                            #expect(await isolatedInput(10) == 10 + index)
                        }
                    }
                }
            }
            #expect(plain() == 0)
            #expect(parameterized(10) == 10)
            #expect(await isolated() == 0)
            #expect(await isolatedInput(10) == 10)
        }
    }

    @Test
    func `given a cached constructor that fails once, when resolving again, then only successful values are cached`() throws {

        let container = DIContainer()
        let attempts = Mutex(0)
        let handle: ThrowingDependency<Int, CreationError> = container.dependency(scope: .cached) {
            () throws(CreationError) in
            let attempt = attempts.withLock { count in
                count += 1
                return count
            }
            guard attempt > 1 else { throw .unavailable }
            return attempt
        }
        #expect(throws: CreationError.unavailable) { try handle() }
        #expect(try handle() == 2)
        #expect(try handle() == 2)
        handle.resetCache()
        #expect(try handle() == 3)
        handle.register { () throws(CreationError) in throw .unavailable }
        #expect(throws: CreationError.unavailable) { try handle() }
        handle.reset()
        #expect(try handle() == 4)
    }

    @Test @MainActor
    func `given a main actor dependency without arguments, when overriding and resetting it, then fresh values and typed errors resolve on the main actor`() throws {

        let container = DIContainer()
        let handle = container.dependency { @MainActor () throws(CreationError) in
            MainActor.assertIsolated()
            return NSMutableString(string: "original")
        }
        let original = try handle()
        #expect(try handle() !== original)
        handle.register { () throws(CreationError) in throw .unavailable }
        #expect(throws: CreationError.unavailable) { try handle() }
        handle.reset()
        #expect(try handle() == original)
    }

    @Test @MainActor
    func `given a main actor constructor, when overriding and resetting it, then errors and values stay on the main actor`() throws {

        let container = DIContainer()
        let handle: ThrowingMainActorParameterizedDependency<NSMutableString, NSMutableString, CreationError> =
            container.parameterizedDependency { @MainActor input throws(CreationError) in
                MainActor.assertIsolated()
                guard input.length > 0 else { throw .unavailable }
                return input
            }
        let value = NSMutableString(string: "test")
        #expect(throws: CreationError.unavailable) { try handle(NSMutableString()) }
        #expect(try handle(value) === value)
        handle.register { _ throws(CreationError) in throw .unavailable }
        #expect(throws: CreationError.unavailable) { try handle(value) }
        handle.reset()
        #expect(try handle(value) === value)

        let plain: MainActorParameterizedDependency<NSMutableString, NSMutableString> =
            container.parameterizedDependency { @MainActor input in input }
        #expect(plain(value) === value)
    }

    @Test
    func `given matching keys and values, when overriding one parameter type, then other signatures stay independent`() {

        let container = DIContainer()
        let number: ParameterizedDependency<Int, String> = container.parameterizedDependency(key: "shared") {
            String($0)
        }
        let text: ParameterizedDependency<String, String> = container.parameterizedDependency(key: "shared") {
            $0
        }
        let plain = container.dependency(key: "shared", scope: .cached) { "plain" }
        number.register { String($0 * 2) }
        #expect(number(3) == "6")
        #expect(text("value") == "value")
        #expect(plain() == "plain")
        container.reset()
        #expect(number(3) == "3")
    }

    @Test
    func `given separate containers, when resolving services, then cached state should remain isolated`() {

        let first = DIContainer()
        let second = DIContainer()
        let center = first.notificationCenter() as AnyObject
        #expect(center === first.notificationCenter() as AnyObject)
        #expect(center !== second.notificationCenter() as AnyObject)
    }

    @Test
    func `given a shared container, when resolving across tasks, then all tasks see the same cached service`() async {

        let container = DIContainer.shared
        let center = container.notificationCenter()
        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<12 {
                group.addTask {
                    #expect(DIContainer.shared === container)
                    #expect(DIContainer.shared.notificationCenter() as AnyObject === center as AnyObject)
                }
            }
        }
    }

    @Test
    func `given identical keys and result types, when overriding one namespace, then the others stay independent`() {

        let container = DIContainer()
        let other = container.dependency(namespace: TestNamespace.self, key: "notificationCenter", scope: .cached) {
            AppNotificationCenterMock() as any AppNotificationCenter
        }
        let original = container.notificationCenter()
        let replacement = AppNotificationCenterMock()
        other.register { replacement }
        #expect(other() as AnyObject === replacement)
        #expect(container.notificationCenter() as AnyObject === original as AnyObject)
        let first = container.firstCenter()
        #expect(first as AnyObject !== replacement)
        #expect(first as AnyObject === container.firstCenter() as AnyObject)
        #expect(first as AnyObject !== container.secondCenter() as AnyObject)
    }

    @Test
    func `given a retained handle, when clearing cache and resetting, then only reset removes the override`() {

        let container = DIContainer()
        let handle = container.notificationCenter
        let initial = handle() as AnyObject
        handle.register { AppNotificationCenterMock() }
        let replacement = handle() as AnyObject
        #expect(replacement !== initial)
        #expect(replacement === container.notificationCenter() as AnyObject)
        handle.resetCache()
        #expect(handle() is AppNotificationCenterMock)
        #expect(handle() as AnyObject !== replacement)
        handle.reset()
        #expect(handle() is NotificationCenter)
        #expect(handle() as AnyObject === handle() as AnyObject)
    }

    @Test
    func `given cached and transient services, when resetting the container, then defaults and scopes are restored`() {

        let container = DIContainer()
        #expect(container.keychain() as AnyObject !== container.keychain() as AnyObject)
        let handle = container.notificationCenter
        handle.register { AppNotificationCenterMock() }
        let original = handle() as AnyObject
        container.resetCache()
        #expect(handle() is AppNotificationCenterMock)
        #expect(handle() as AnyObject !== original)
        container.reset()
        #expect(handle() is NotificationCenter)
        #expect(handle() as AnyObject === container.notificationCenter() as AnyObject)
    }

    @Test(arguments: DIContainerTests.indices)
    func `given concurrent tests, when registering local overrides, then each test resolves its own instance`(_ index: Int) async {

        let container = DIContainer.shared
        let center = AppNotificationCenterMock()
        container.notificationCenter.register { center }
        await Task.yield()
        #expect(container.notificationCenter() as AnyObject === center)
    }

    @Test
    func `given cached and transient factories, when evicting values, then only cached identities persist until eviction`() {

        let shared = DIContainer.shared
        let cached = shared.dependency(key: "cached", scope: .cached) { UUID() }
        let transient = shared.dependency(key: "transient", scope: .transient) { UUID() }
        let first = cached()
        #expect(first == cached())
        #expect(transient() != transient())
        cached.resetCache()
        #expect(first != cached())
    }

    @Test
    func `given a throwing parameterized handle, when replacing and resetting its constructor, then resolution follows each change`() throws {

        let handle: ThrowingParameterizedDependency<Int, Int, CreationError> = DIContainer.shared.parameterizedDependency { (value: Int) throws(CreationError) -> Int in value }
        #expect(try handle(2) == 2)
        handle.register { (value: Int) throws(CreationError) -> Int in throw CreationError.unavailable }
        #expect(throws: CreationError.unavailable) { try handle(2) }
        handle.reset()
        #expect(try handle(2) == 2)
    }
}

extension DIContainer {
    fileprivate var firstCenter: Dependency<any AppNotificationCenter> {
        dependency(scope: .cached) { AppNotificationCenterMock() }
    }

    fileprivate var secondCenter: Dependency<any AppNotificationCenter> {
        dependency(scope: .cached) { AppNotificationCenterMock() }
    }
}

extension DIContainerTests {
    nonisolated static let indices = 0..<8

    enum TestNamespace {}
    enum CreationError: Error { case unavailable }
}
