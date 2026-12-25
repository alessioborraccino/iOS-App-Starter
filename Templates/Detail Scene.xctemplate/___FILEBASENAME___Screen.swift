import SwiftUI
import UI

package struct ___VARIABLE_productName___Screen: View {
    package typealias Context = ViewContext<___VARIABLE_productName___ViewModel, any ___VARIABLE_productName___Interacting>
    let viewContext: Context

    package var body: some View {
        let interactor = viewContext.interactor
        ContentView(viewModel: viewContext.viewModel)
            .onAppear { interactor.viewAppeared() }
    }

    private struct ContentView: View {
        let viewModel: ___VARIABLE_productName___ViewModel

        var body: some View {
            Card {
                Text(verbatim: viewModel.title)
                    .font(Typography.title.font)
            }
            .padding(.horizontal, Spacing.medium)
        }
    }
}

#if DEBUG
    #Preview("___VARIABLE_productName___") {
        let configurator = ___VARIABLE_productName___Configurator()
        configurator.makeScreen(configurator.makeContext(for: 1))
    }
#endif
