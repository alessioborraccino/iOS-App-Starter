/// Keeps a screen’s view model and interactor together for the lifetime of its SwiftUI identity.
public struct ViewContext<ViewModel, Interactor> {
    public let viewModel: ViewModel
    public let interactor: Interactor

    public init(viewModel: ViewModel, interactor: Interactor) {
        self.viewModel = viewModel
        self.interactor = interactor
    }
}

// Contexts with identifiable view models compare by ID, regardless of presentation state.
extension ViewContext: Identifiable where ViewModel: Identifiable {
    public var id: ViewModel.ID { viewModel.id }
}

extension ViewContext: Equatable where ViewModel: Identifiable {
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id
    }
}

extension ViewContext: Hashable where ViewModel: Identifiable {
    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
