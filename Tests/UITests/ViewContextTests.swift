import Foundation
import Testing
import UI

@Suite struct ViewContextTests {
    @Test
    func `given two references, when copying a context, then both identities are preserved`() {

        let viewModel = NSObject()
        let interactor = NSObject()
        let context = ViewContext(viewModel: viewModel, interactor: interactor)
        let copy = context
        #expect(copy.viewModel === viewModel)
        #expect(copy.interactor === interactor)
    }
}
