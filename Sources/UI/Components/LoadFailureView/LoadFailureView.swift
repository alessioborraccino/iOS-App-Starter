import SwiftUI

public struct LoadFailureView: View {
    private let title: LocalizedStringResource
    private let retryTitle: LocalizedStringResource
    private let retry: @MainActor () async -> Void

    public init(
        _ title: LocalizedStringResource,
        retryTitle: LocalizedStringResource,
        retry: @escaping @MainActor () async -> Void
    ) {
        self.title = title
        self.retryTitle = retryTitle
        self.retry = retry
    }

    public var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: "exclamationmark.triangle")
        } actions: {
            AsyncButton(retryTitle, action: retry).buttonStyle(.borderedProminent)
        }
    }
}
