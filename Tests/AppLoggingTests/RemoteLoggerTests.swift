import Foundation
import Testing

@testable import AppLogging

@Suite struct RemoteLoggerTests {
    @Test
    func `given a shared logger, when tasks log concurrently, then only remote events should reach the backend`() async {

        let remote = RemoteLoggerMock()
        let console = ConsoleLoggerMock()
        remote.logToBackendHandler = { message, _ in
            #expect(message.contains("forwarded"))
        }
        let logger = DefaultAppLogger(subsystem: "Tests", category: "test", remoteLogger: remote, consoleLogger: console)
        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<32 {
                group.addTask {
                    logger.info("local")
                    logger.warning("forwarded", isRemote: true)
                }
            }
        }
        #expect(console.logToConsoleCallCount == 64)
        #expect(remote.logToBackendCallCount == 32)
    }

    @Test
    func `given concurrent handlers, when replaced during logging, then every call should be counted`() async {

        let mock = RemoteLoggerMock()
        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<1000 {
                group.addTask {
                    mock.logToBackendHandler = { _, _ in }
                    mock.logToBackend("test", with: .info)
                }
            }
        }
        #expect(mock.logToBackendCallCount == 1000)
    }
}
