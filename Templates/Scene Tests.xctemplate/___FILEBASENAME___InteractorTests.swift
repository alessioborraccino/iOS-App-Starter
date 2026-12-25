import Testing

@testable import ___VARIABLE_moduleName___

@MainActor @Suite struct ___VARIABLE_productName___InteractorTests {
    @Test
    func `given two scenes, when one appears twice, then only its title changes`() {

        let context = ___VARIABLE_productName___Configurator.context
        let other = ___VARIABLE_productName___Configurator.context
        #expect(context.viewModel.title.isEmpty)
        context.interactor.viewAppeared()
        context.interactor.viewAppeared()
        #expect(other.viewModel.title.isEmpty)
        #expect(context.viewModel.title == "___VARIABLE_productName___")
    }
}
