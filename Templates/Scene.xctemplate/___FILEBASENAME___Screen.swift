import SwiftUI
import UI

package struct ___VARIABLE_productName___Screen: View {
    typealias Context = ViewContext<___VARIABLE_productName___ViewModel, any ___VARIABLE_productName___Interacting>
    @State private var viewContext = ___VARIABLE_productName___Configurator.context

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
        ___VARIABLE_productName___Screen()
    }
#endif
