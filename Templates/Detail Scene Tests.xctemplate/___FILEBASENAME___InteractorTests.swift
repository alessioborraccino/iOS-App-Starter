import Testing

@testable import ___VARIABLE_moduleName___

@MainActor @Suite struct ___VARIABLE_productName___InteractorTests {
    @Test
    func `given a selected item, when the detail appears, then its title reflects the selection`() {

        let configurator = ___VARIABLE_productName___Configurator()
        let context = configurator.makeContext(for: 7)
        let screen = configurator.makeScreen(context)
        #expect(screen.viewContext.viewModel === context.viewModel)
        #expect(screen.viewContext.interactor === context.interactor)
        #expect(context.viewModel.title.isEmpty)
        context.interactor.viewAppeared()
        #expect(context.viewModel.title == "___VARIABLE_productName___ #7")
    }

    @Test
    func `given separate selections, when comparing contexts, then identity follows the item and state stays independent`() {

        let configurator = ___VARIABLE_productName___Configurator()
        let first = configurator.makeContext(for: 1)
        let second = configurator.makeContext(for: 1)
        let other = configurator.makeContext(for: 2)
        first.interactor.viewAppeared()
        #expect(first.id == 1)
        #expect(Set([first, second, other]).count == 2)
        #expect(second.viewModel.title.isEmpty)
    }
}
