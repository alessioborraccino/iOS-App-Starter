import PokedexCore
import PokedexUI
import SwiftUI
import UI

struct PokemonCollectionView: View {
    let viewModel: PokemonCollectionViewModel
    let pokemonSelected: (Pokemon.Summary) -> Void
    @State private var selection = PokemonCollectionViewModel.Selection()

    var body: some View {
        let activeIDs = selection.selectedIDs
        let filterBar = FilterBar(filters: filters, selectedIDs: activeIDs, isAdaptive: true)
        FilterScrollView(filterBar: filterBar) {
            LazyVStack(spacing: 16) {
                ForEach(viewModel.visibleSections(for: activeIDs)) { section in
                    let isExpanded = $selection[expanded: section.id]
                    CollapsibleCard(
                        isExpanded: isExpanded,
                        tint: section.type.tint,
                        accessibilityValue: Text(isExpanded.wrappedValue ? .expandedGroup : .collapsedGroup)
                    ) {
                        sectionHeader(section)
                    } content: {
                        PokemonCollectionGrid(section: section, pokemonSelected: pokemonSelected)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .onChange(of: viewModel.ids) { _, ids in
            selection.reconcile(with: ids)
        }
    }

    private func sectionHeader(_ section: PokemonCollectionSection) -> some View {
        let icon = Image(systemName: section.type.symbol)
            .foregroundStyle(section.type.tint)
            .accessibilityHidden(true)
        let title = Text(section.title).font(.headline)
        let count = Text(section.cards.count, format: .number)
            .font(.subheadline.monospacedDigit().weight(.medium))

        return ViewThatFits(in: .horizontal) {
            HStack(spacing: Spacing.small) {
                icon
                title.fixedSize(horizontal: true, vertical: false)
                Spacer(minLength: 0)
                count
            }
            VStack(alignment: .leading, spacing: Spacing.extraSmall) {
                title.fixedSize(horizontal: false, vertical: true)
                HStack(spacing: Spacing.small) {
                    icon
                    count
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var filters: [FilterOption] {
        let all = FilterOption(title: Text(viewModel.allTitle), type: nil) { selection.select(nil) }
        return [all]
            + viewModel.sections.map { section in
                FilterOption(title: Text(section.title), type: section.type) { selection.select(section.id) }
            }
    }
}
