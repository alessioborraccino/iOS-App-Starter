import UI

extension LoadFailureView {
    package init(retry: @escaping @MainActor () async -> Void) {
        self.init(.loadFailed, retryTitle: .retryLoad, retry: retry)
    }
}
