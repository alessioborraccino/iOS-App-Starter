/// Keeps a screen’s view model and interactor together for the lifetime of its SwiftUI identity.
public struct ViewContext<ViewModel, Interactor> {
    public let viewModel: ViewModel
    public let interactor: Interactor

    public init(viewModel: ViewModel, interactor: Interactor) {
        self.viewModel = viewModel
        self.interactor = interactor
    }
}
