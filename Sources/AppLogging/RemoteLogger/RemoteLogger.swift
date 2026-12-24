import Foundation
import Logging

/// A shared log can call this sink concurrently. Synchronize any mutable backend state.
/// @mocked
public protocol RemoteLogger: Sendable {
    func logToBackend(_ message: String, with level: Logging.Logger.Level)
}
