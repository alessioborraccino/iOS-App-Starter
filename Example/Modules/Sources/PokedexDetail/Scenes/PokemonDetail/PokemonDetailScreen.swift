import PokedexCore
import PokedexUI
import SwiftUI
import UI

package struct PokemonDetailScreen: View {
    @Environment(\.locale) private var locale
    @Environment(\.splitDetailWidth) private var splitDetailWidth
    @ScaledMetric(relativeTo: .headline) private var minimumTitleWidth: CGFloat = 400
    package typealias Context = ViewContext<PokemonDetailViewModel, any PokemonDetailInteracting>
    let viewContext: Context

    package var body: some View {
        @Bindable var viewModel = viewContext.viewModel
        let interactor = viewContext.interactor
        let name = viewModel.title(locale)
        let shouldUseCardTitle = (splitDetailWidth ?? .infinity) < minimumTitleWidth
        ContentView(context: viewContext, cardTitle: shouldUseCardTitle ? name : nil)
            .task(id: viewModel.observationAttempt) { await interactor.observeBookmark() }
            .bookmarkFailureAlert(isPresented: $viewModel.saveFailed)
            .task { await interactor.viewAppeared() }
            .onDisappear { interactor.viewDisappeared() }
            .navigationTitle(shouldUseCardTitle ? "" : name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(
                        .bookmarkTitle(isSaved: viewModel.isSaved),
                        systemImage: viewModel.isSaved ? "bookmark.fill" : "bookmark"
                    ) {
                        interactor.bookmarkButtonTapped()
                    }
                }
            }
    }
}

extension PokemonDetailScreen {
    fileprivate struct ContentView: View {
        let context: Context
        let cardTitle: String?

        var body: some View {
            let viewModel = context.viewModel
            if viewModel.observationFailed {
                LoadFailureView { viewModel.observationAttempt += 1 }
            } else if viewModel.loadFailed && viewModel.info == nil {
                VStack {
                    if let cardTitle { Text(cardTitle).font(.headline).accessibilityAddTraits(.isHeader) }
                    LoadFailureView { await context.interactor.retryButtonTapped() }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .pokedexBackground
            } else {
                PokemonDetailLayout(info: viewModel.info, title: cardTitle)
            }
        }
    }
}

#if DEBUG
    @MainActor private func detail(isLoaded: Bool = false, hasFailed: Bool = false) -> some View {
        let context = PokemonDetailConfigurator().makeContext(for: .init(id: .init(rawValue: 1), slug: "bulbasaur"))
        let viewModel = context.viewModel
        viewModel.loadFailed = hasFailed
        if isLoaded {
            viewModel.info = .init(
                number: "#0001",
                artwork: nil,
                sprite: nil,
                types: [.init(slug: "grass"), .init(slug: "poison")],
                height: .init(value: 0.7, unit: .meters),
                weight: .init(value: 6.9, unit: .kilograms),
                baseStatistics: [
                    .init(name: "HP", value: "45", progress: 45.0 / 255),
                    .init(name: "Attack", value: "49", progress: 49.0 / 255),
                ]
            )
        }
        return NavigationStack {
            PokemonDetailScreen.ContentView(context: context, cardTitle: nil)
                .navigationTitle("Bulbasaur")
                .navigationBarTitleDisplayMode(.inline)
        }
    }

    #Preview("Loading detail") { detail() }
    #Preview("Detail") { detail(isLoaded: true).preferredColorScheme(.dark) }
    #Preview("Detail unavailable") { detail(hasFailed: true) }
#endif
