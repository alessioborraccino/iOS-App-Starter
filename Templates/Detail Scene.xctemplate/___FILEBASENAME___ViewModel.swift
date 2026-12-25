import Observation

@MainActor @Observable package final class ___VARIABLE_productName___ViewModel: Identifiable {
    package nonisolated let id: Int
    var title = ""

    init(id: Int) { self.id = id }
}
