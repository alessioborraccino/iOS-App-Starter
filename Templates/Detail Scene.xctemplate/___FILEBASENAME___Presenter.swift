@MainActor final class ___VARIABLE_productName___Presenter {
    private let viewModel: ___VARIABLE_productName___ViewModel

    init(viewModel: ___VARIABLE_productName___ViewModel) { self.viewModel = viewModel }

    func presentTitle(_ title: String, id: Int) {
        viewModel.title = "\(title) #\(id)"
    }
}
