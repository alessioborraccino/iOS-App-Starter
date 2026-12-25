@MainActor final class AppPresenter {
    private let viewModel: AppViewModel

    init(viewModel: AppViewModel) { self.viewModel = viewModel }

    func presentReady() { viewModel.state = .ready }
    func presentStorageFailure() { viewModel.state = .storageFailure }
}
