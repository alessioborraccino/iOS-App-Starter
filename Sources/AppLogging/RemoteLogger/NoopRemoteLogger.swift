import Logging

final class NoopRemoteLogger: RemoteLogger {
    func logToBackend(_ message: String, with level: Logging.Logger.Level) {}
}
