import Testing

@testable import ___VARIABLE_moduleName___

@MainActor @Suite struct ___VARIABLE_productName___ViewModelTests {
    @Test
    func `given a changed quantity, when resetting, then the original quantity returns and reset becomes unavailable`() {

        let model = ___VARIABLE_productName___ViewModel()
        model.quantity = 5
        #expect(model.hasChanges)
        model.reset()
        #expect(model.quantity == 1)
        #expect(!model.hasChanges)
    }
}
