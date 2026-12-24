import Observation

@MainActor @Observable final class ___VARIABLE_productName___ViewModel {
    var quantity = 1
    var hasChanges: Bool { quantity != 1 }

    func reset() { quantity = 1 }
}
