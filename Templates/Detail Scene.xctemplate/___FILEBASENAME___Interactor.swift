@MainActor package protocol ___VARIABLE_productName___Interacting: AnyObject {
    func viewAppeared()
}

@MainActor final class ___VARIABLE_productName___Interactor: ___VARIABLE_productName___Interacting {
    private let id: Int
    private let presenter: ___VARIABLE_productName___Presenter

    init(id: Int, presenter: ___VARIABLE_productName___Presenter) {
        self.id = id
        self.presenter = presenter
    }

    func viewAppeared() {
        presenter.presentTitle("___VARIABLE_productName___", id: id)
    }
}
