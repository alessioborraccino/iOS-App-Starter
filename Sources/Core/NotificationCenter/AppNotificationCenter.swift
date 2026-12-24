import Foundation

/// Typed notifications only. Keep the returned token alive for the observation's lifetime.
/// @mocked
public protocol AppNotificationCenter: Sendable {
    @MainActor
    func post<Message: NotificationCenter.MainActorMessage>(_ message: Message)
    @MainActor
    func post<Message: NotificationCenter.MainActorMessage>(
        _ message: Message,
        subject: Message.Subject
    ) where Message.Subject: AnyObject

    func post<Message: NotificationCenter.AsyncMessage>(_ message: Message)
    func post<Message: NotificationCenter.AsyncMessage>(
        _ message: Message,
        subject: Message.Subject
    ) where Message.Subject: AnyObject

    func addObserver<Message: NotificationCenter.MainActorMessage>(
        of subject: Message.Subject?,
        for messageType: Message.Type,
        using observer: @escaping @MainActor (Message) -> Void
    ) -> NotificationCenter.ObservationToken where Message.Subject: AnyObject

    func addObserver<Message: NotificationCenter.AsyncMessage>(
        of subject: Message.Subject?,
        for messageType: Message.Type,
        using observer: @escaping @Sendable (Message) async -> Void
    ) -> NotificationCenter.ObservationToken where Message.Subject: AnyObject

    func removeObserver(_ token: NotificationCenter.ObservationToken)
}

extension NotificationCenter: AppNotificationCenter {}

extension AppNotificationCenter {
    public func addObserver<Message: NotificationCenter.MainActorMessage>(
        for messageType: Message.Type,
        using observer: @escaping @MainActor (Message) -> Void
    ) -> NotificationCenter.ObservationToken where Message.Subject: AnyObject {
        addObserver(of: nil, for: messageType, using: observer)
    }

    public func addObserver<Message: NotificationCenter.AsyncMessage>(
        for messageType: Message.Type,
        using observer: @escaping @Sendable (Message) async -> Void
    ) -> NotificationCenter.ObservationToken where Message.Subject: AnyObject {
        addObserver(of: nil, for: messageType, using: observer)
    }
}
