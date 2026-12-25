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

    @Test
    func `given identifiable view models, when comparing contexts, then only the model IDs determine equality`() {

        struct Model: Identifiable {
            let id: Int
        }

        let first = ViewContext(viewModel: Model(id: 1), interactor: NSObject())
        let second = ViewContext(viewModel: Model(id: 1), interactor: NSObject())
        let other = ViewContext(viewModel: Model(id: 2), interactor: NSObject())
        #expect(first.id == 1)
        #expect(first == second)
        #expect(first != other)
        #expect(Set([first, second, other]).count == 2)
    }
}
