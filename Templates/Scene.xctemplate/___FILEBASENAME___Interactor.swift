@MainActor protocol ___VARIABLE_productName___Interacting: AnyObject {
    func viewAppeared()
}

@MainActor final class ___VARIABLE_productName___Interactor: ___VARIABLE_productName___Interacting {
    private let presenter: ___VARIABLE_productName___Presenter

    init(presenter: ___VARIABLE_productName___Presenter) { self.presenter = presenter }

    func viewAppeared() {
        presenter.presentTitle("___VARIABLE_productName___")
    }
}
