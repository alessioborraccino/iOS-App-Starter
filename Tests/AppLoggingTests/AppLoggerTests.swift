import Core
import FactoryTesting
import Foundation
import Testing

@testable import AppLogging

@Suite(.container) struct AppLoggerTests {
    @Test
    func `given default routing, when logging at each severity, then only errors request remote delivery`() {

        let logger = AppLoggerMock()
        logger.writeHandler = { level, message, metadata, file, function, line, remote in
            #expect(message == level.rawValue)
            #expect(remote == (level == .error))
            #expect(metadata == nil)
            #expect(!file.isEmpty && !function.isEmpty && line > 0)
        }
        logger.info("info")
        logger.warning("warning")
        logger.error("error")
        #expect(logger.writeCallCount == 3)
    }

    @Test
    func `given a registered backend, when logging with metadata, then remote delivery respects explicit routing`() {

        let backend = RemoteLoggerMock()
        backend.logToBackendHandler = { message, level in
            #expect(level == .critical)
            #expect(message.contains("Tests - Sample.swift:7 save - event"))
            #expect(message.contains("detail"))
        }
        DIContainer.shared.remoteLogger.register { backend }
        let logger = DIContainer.shared.log("Tests")
        logger.info("local")
        logger.error("local", isRemote: false)
        #expect(backend.logToBackendCallCount == 0)
        logger.write(.critical, message: "event", arguments: ["key": "detail"], file: "Module/Sample.swift", function: "save", line: 7, isRemote: true)
        #expect(backend.logToBackendCallCount == 1)
    }

    @Test
    func `given a retained logger dependency, when overriding and resetting it, then each category uses the current constructor`() {

        let container = DIContainer()
        let log: ParameterizedDependency<String, any AppLogger> = container.log
        let search = AppLoggerMock()
        let detail = AppLoggerMock()
        container.log.register { category in category == "Search" ? search : detail }

        log("Search").info("first")
        log("Detail").info("second")
        #expect(search.writeCallCount == 1)
        #expect(detail.writeCallCount == 1)

        log.reset()
        let remote = RemoteLoggerMock()
        remote.logToBackendHandler = { message, _ in
            #expect(message.contains("Search"))
        }
        container.remoteLogger.register { remote }
        log("Search").error("third")
        #expect(remote.logToBackendCallCount == 1)
        #expect(search.writeCallCount == 1)
    }

    @Test
    func `given separate containers, when logging errors, then only the configured backend receives them`() {

        let first = DIContainer()
        let second = DIContainer()
        let remote = RemoteLoggerMock()
        first.remoteLogger.register { remote }
        remote.logToBackendHandler = { message, level in
            #expect(level == .error)
            #expect(message.contains("checkout"))
        }
        first.log("checkout").error("failed")
        second.log("checkout").error("failed")
        #expect(remote.logToBackendCallCount == 1)
    }
}
