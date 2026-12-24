import Foundation
import Logging
import OSLog

/// @mocked
public protocol AppLogger: Sendable {
    func write(
        _ level: Logging.Logger.Level,
        message: String,
        arguments: Logging.Logger.Metadata?,
        file: String,
        function: String,
        line: UInt,
        isRemote: Bool
    )
}

extension AppLogger {
    public func info(
        _ message: String,
        arguments: Logging.Logger.Metadata? = nil,
        file: String = #fileID,
        function: String = #function,
        line: UInt = #line,
        isRemote: Bool = false
    ) {
        write(
            .info,
            message: message,
            arguments: arguments,
            file: file,
            function: function,
            line: line,
            isRemote: isRemote
        )
    }
    public func warning(
        _ message: String,
        arguments: Logging.Logger.Metadata? = nil,
        file: String = #fileID,
        function: String = #function,
        line: UInt = #line,
        isRemote: Bool = false
    ) {
        write(
            .warning,
            message: message,
            arguments: arguments,
            file: file,
            function: function,
            line: line,
            isRemote: isRemote
        )
    }
    public func error(
        _ message: String,
        arguments: Logging.Logger.Metadata? = nil,
        file: String = #fileID,
        function: String = #function,
        line: UInt = #line,
        isRemote: Bool = true
    ) {
        write(
            .error,
            message: message,
            arguments: arguments,
            file: file,
            function: function,
            line: line,
            isRemote: isRemote
        )
    }
}

struct DefaultAppLogger: AppLogger {
    private let logger: Logging.Logger

    init(subsystem: String, category: String, remoteLogger: any RemoteLogger) {
        self.init(
            subsystem: subsystem,
            category: category,
            remoteLogger: remoteLogger,
            consoleLogger: os.Logger(subsystem: subsystem, category: category)
        )
    }

    init(subsystem: String, category: String, remoteLogger: any RemoteLogger, consoleLogger: any ConsoleLogger) {
        self.logger = .init(label: subsystem) { _ in
            AppLogHandler(category: category, remoteLogger: remoteLogger, consoleLogger: consoleLogger)
        }
    }

    func write(
        _ level: Logging.Logger.Level,
        message: String,
        arguments: Logging.Logger.Metadata?,
        file: String,
        function: String,
        line: UInt,
        isRemote: Bool
    ) {
        var metadata: Logging.Logger.Metadata = ["remote": .string(isRemote ? "true" : "false")]
        if let arguments { metadata["arguments"] = .dictionary(arguments) }
        logger.log(level: level, "\(message)", metadata: metadata, file: file, function: function, line: line)
    }
}

private struct AppLogHandler: LogHandler {
    let category: String
    let remoteLogger: any RemoteLogger
    let consoleLogger: any ConsoleLogger
    var metadata: Logging.Logger.Metadata = [:]
    var logLevel: Logging.Logger.Level = .info

    subscript(metadataKey key: String) -> Logging.Logger.Metadata.Value? {
        get { metadata[key] }
        set { metadata[key] = newValue }
    }

    func log(event: LogEvent) {
        let metadata = metadata.merging(event.metadata ?? [:]) { _, new in new }
        let file = (event.file as NSString).lastPathComponent
        let arguments = metadata["arguments"].map { ", arguments: \($0)" } ?? ""
        let message = "\(category) - \(file):\(event.line) \(event.function) - \(event.message)\(arguments)"
        consoleLogger.logToConsole(message, with: event.level.osLevel)
        if metadata["remote"] == .string("true") {
            remoteLogger.logToBackend(message, with: event.level)
        }
    }
}

extension Logging.Logger.Level {
    fileprivate var osLevel: OSLogType {
        switch self {
            case .critical:
                return .fault
            case .error, .warning:
                return .error
            case .debug:
                return .debug
            case .info, .trace, .notice:
                return .info
        }
    }
}
