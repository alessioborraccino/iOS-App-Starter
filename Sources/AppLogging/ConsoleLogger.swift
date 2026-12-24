import Foundation
import OSLog

/// @mocked
protocol ConsoleLogger: Sendable {
    func logToConsole(_ message: String, with level: OSLogType)
}

extension os.Logger: ConsoleLogger {
    func logToConsole(_ message: String, with level: OSLogType) {
        switch level {
            case .debug:
                debug("\(message)")
            case .info:
                info("\(message)")
            case .error:
                error("\(message)")
            case .fault:
                critical("\(message)")
            default:
                info("\(message)")
        }
    }
}
