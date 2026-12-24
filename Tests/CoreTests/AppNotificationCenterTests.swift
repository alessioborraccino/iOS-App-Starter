import Foundation
import Testing

@testable import Core

@Suite struct AppNotificationCenterTests {
    @MainActor
    @Test
    func `given a mutable draft, when posted, then the main actor should receive that reference`() {

        let center: any AppNotificationCenter = NotificationCenter()
        let draft = Draft()
        let token = center.addObserver(of: draft, for: DraftSelected.self) { message in
            message.draft.text = "selected"
        }
        defer { center.removeObserver(token) }
        center.post(DraftSelected(draft: draft), subject: Draft())
        #expect(draft.text.isEmpty)
        center.post(DraftSelected(draft: draft), subject: draft)
        #expect(draft.text == "selected")
    }

    @MainActor
    @Test
    func `given a nontransferable subject, when revisions are posted, then only the matching revision should arrive`()
        async throws
    {

        let center: any AppNotificationCenter = NotificationCenter()
        let draft = Draft()
        let (revisions, source) = AsyncStream<Int>.makeStream()
        let token = center.addObserver(of: draft, for: DraftSaved.self) { message in
            source.yield(message.revision)
        }
        defer {
            center.removeObserver(token)
            source.finish()
        }
        center.post(DraftSaved(revision: 1), subject: Draft())
        center.post(DraftSaved(revision: 2), subject: draft)
        let revision = try await withTimeout(.seconds(3)) {
            var iterator = revisions.makeAsyncIterator()
            return await iterator.next()
        }
        #expect(revision == 2)
    }

    @MainActor
    @Test
    func `given an injected center, when the observer is removed, then delivery should stop`() {

        let isolated = NotificationCenter()
        let center: any AppNotificationCenter = isolated
        let draft = Draft()
        let token = center.addObserver(for: DraftSelected.self) { message in
            message.draft.text += "received"
        }
        isolated.post(DraftSelected(draft: draft))
        #expect(draft.text == "received")
        center.removeObserver(token)
        center.post(DraftSelected(draft: draft))
        #expect(draft.text == "received")
    }

    @MainActor
    @Test
    func `given two message types, when one handler is cleared, then default delivery should resume for that type`() {

        let mock = AppNotificationCenterMock()
        let center: any AppNotificationCenter = mock
        let draft = Draft()
        let token = center.addObserver(for: DraftSelected.self) { $0.draft.text += "default" }
        mock.setPostMainActorMessageHandler(for: DraftSelected.self) { message in
            MainActor.assertIsolated()
            message.draft.text += "first"
        }
        mock.setPostMainActorMessageHandler(for: DraftUpdated.self) { $0.draft.text += "second" }
        center.post(DraftSelected(draft: draft))
        center.post(DraftUpdated(draft: draft))
        #expect(draft.text == "firstsecond")
        mock.setPostMainActorMessageHandler(for: DraftSelected.self, handler: nil)
        center.post(DraftSelected(draft: draft), subject: draft)
        center.removeObserver(token)
        center.post(DraftSelected(draft: draft))
        #expect(draft.text == "firstseconddefault")
        #expect(mock.postMainActorMessageCallCount == 3)
        #expect(mock.postMainActorMessageWithSubjectCallCount == 1)
        #expect(mock.addObserverMainActorMessageCallCount == 1)
        #expect(mock.removeObserverCallCount == 1)
    }

    @MainActor
    @Test
    func `given async handlers, when posting, then the observer should receive the revision`()
        async throws
    {

        let mock = AppNotificationCenterMock()
        let isolated = NotificationCenter()
        let draft = Draft()
        let (values, source) = AsyncStream<Int>.makeStream()
        defer { source.finish() }
        mock.setAddObserverAsyncMessageHandler(for: DraftSaved.self) { subject, type, observer in
            isolated.addObserver(of: subject, for: type, using: observer)
        }
        let token = mock.addObserver(of: draft, for: DraftSaved.self) { message in
            source.yield(message.revision)
        }
        defer { isolated.removeObserver(token) }
        mock.setPostAsyncMessageWithSubjectHandler(for: DraftSaved.self) { message, subject in
            isolated.post(message, subject: subject)
        }
        mock.post(DraftSaved(revision: 7), subject: draft)
        let received = try await withTimeout(.seconds(3)) {
            var iterator = values.makeAsyncIterator()
            return await iterator.next()
        }
        #expect(received == 7)
        #expect(mock.addObserverAsyncMessageCallCount == 1)
        #expect(mock.postAsyncMessageWithSubjectCallCount == 1)
        #expect(mock.postAsyncMessageCallCount == 0)
    }

    @Test
    func `given an unfiltered observer, when posting without a subject, then the async message arrives`() async throws {

        let center = DIContainer().notificationCenter()
        let (stream, source) = AsyncStream<Int>.makeStream()
        let token = center.addObserver(for: DraftSaved.self) { message in
            source.yield(message.revision)
        }
        defer {
            center.removeObserver(token)
            source.finish()
        }
        center.post(DraftSaved(revision: 3))
        let revision = try await withTimeout(.seconds(3)) {
            var iterator = stream.makeAsyncIterator()
            return await iterator.next()
        }
        #expect(revision == 3)
    }
}

extension AppNotificationCenterTests {
    final class Draft {
        var text = ""
    }

    struct DraftSelected: NotificationCenter.MainActorMessage {
        typealias Subject = Draft
        static let name = Notification.Name("CoreTests.DraftSelected")
        let draft: Draft
    }

    struct DraftSaved: NotificationCenter.AsyncMessage {
        typealias Subject = Draft
        static let name = Notification.Name("CoreTests.DraftSaved")
        let revision: Int
    }

    struct DraftUpdated: NotificationCenter.MainActorMessage {
        typealias Subject = Draft
        static let name = Notification.Name("CoreTests.DraftUpdated")
        let draft: Draft
    }
}
