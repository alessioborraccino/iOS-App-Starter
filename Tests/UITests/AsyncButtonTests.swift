import SwiftUI
import Testing
import UITesting

@testable import UI

@MainActor @Suite struct AsyncButtonTests {
    @Test(.timeLimit(.minutes(1)))
    func `given repeated taps, when the action is pending, then only one task runs until completion`() async throws {

        var count = 0
        let probe = Probe()
        let (events, completed) = AsyncStream<Int>.makeStream()
        defer { completed.finish() }
        var iterator = events.makeAsyncIterator()
        let view = AsyncButton("Save") {
            count += 1
            completed.yield(count)
        }
        .buttonStyle(CaptureAction { probe.button = $0 })
        let host = UIHostingController(rootView: view)
        mount(host)
        defer { withExtendedLifetime(host) {} }
        let action = try #require(probe.button)
        action.trigger()
        action.trigger()
        #expect(await iterator.next() == 1)
        #expect(count == 1)
        action.trigger()
        #expect(await iterator.next() == 2)
        #expect(count == 2)
    }

    @Test
    func `given enabled and disabled actions, when rendered, then the appearance matches the reference`() {

        assertAppearance(sample)
    }
}

extension AsyncButtonTests {
    var sample: some View {
        HStack {
            AsyncButton("Save") {}
            AsyncButton("Save") {}.disabled(true)
        }
        .buttonStyle(.borderedProminent)
    }

    @MainActor final class Probe {
        var button: PrimitiveButtonStyleConfiguration?
    }

    struct CaptureAction: PrimitiveButtonStyle {
        let capture: @MainActor (Configuration) -> Void

        func makeBody(configuration: Configuration) -> some View {

            capture(configuration)
            return configuration.label.padding(2)
        }
    }
}
