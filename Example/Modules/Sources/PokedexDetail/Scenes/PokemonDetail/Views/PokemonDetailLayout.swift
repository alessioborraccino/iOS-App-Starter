import PokedexCore
import PokedexUI
import SwiftUI
import UI

struct PokemonDetailLayout: View {
    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.colorScheme) private var scheme
    let info: PokemonDetailViewModel.Info?
    let title: String?
    private let palette = ColorPalette()

    private var tint: Color { info?.types.first?.tint ?? palette.accent }
    private var accent: Color { tint.mix(with: .primary, by: scheme == .dark ? 0.18 : 0.32) }

    var body: some View {
        ScrollView {
            AdaptiveStack(minimumHorizontalWidth: size.isAccessibilitySize ? .infinity : 600, spacing: 14) { axis in
                overview(artworkWidth: axis == .horizontal ? 288 : 224)
                VStack(spacing: 14) {
                    measurements
                    statistics
                        .loadingFade(isLoaded: info != nil)
                }
                .frame(maxWidth: .infinity)
            }
            .frame(maxWidth: 960)
            .padding(Spacing.medium)
        }
        .pokedexBackground
    }

    private func overview(artworkWidth: CGFloat) -> some View {
        VStack(spacing: Spacing.small) {
            HStack {
                if let info {
                    Text(info.number)
                        .font(.subheadline.monospaced().weight(.semibold))
                        .foregroundStyle(.primary.opacity(0.7))
                } else {
                    ShimmerLine(width: 64, font: .subheadline)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(.loadingPokemon)
                }
                Spacer()
            }
            .loadingFade(isLoaded: info != nil)

            if let title {
                Text(title)
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }

            Group {
                if let info {
                    PokemonArtworkView(url: info.artwork, fallback: info.sprite)
                } else {
                    ShimmerPlaceholder()
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .frame(maxWidth: artworkWidth)

            if info?.types.isEmpty != true {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Spacing.small) { pills }.fixedSize()
                    VStack(spacing: Spacing.small) { pills }
                }
                .loadingFade(isLoaded: info != nil)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(Spacing.medium)
        .background { PokedexBackgroundView(.card(tint: tint, watermarkDiameter: 140)) }
        .clipShape(.rect(cornerRadius: 28))
    }

    @ViewBuilder private var pills: some View {
        if let info {
            ForEach(info.types, id: \.slug) { type in
                Pill(Text(type.title(preferences: [locale.identifier])), systemImage: type.symbol, tint: type.tint)
                    .background(palette.surface.opacity(0.9), in: Capsule())
            }
        } else {
            ForEach(0..<2) { _ in
                ShimmerPlaceholder().frame(width: 96, height: 36).clipShape(Capsule())
            }
        }
    }

    private var measurements: some View {
        AdaptiveStack(minimumHorizontalWidth: size.isAccessibilitySize ? .infinity : 300, spacing: 12) { _ in
            measurement(.pokemonHeight, icon: "ruler", value: info?.height)
            measurement(.pokemonWeight, icon: "scalemass", value: info?.weight)
        }
        .accessibilityHidden(info == nil)
    }

    private func measurement<Unit: Dimension>(_ title: LocalizedStringResource, icon: String, value: Measurement<Unit>?) -> some View {
        Card(inset: 0, cornerRadius: 22) {
            VStack(spacing: 5) {
                Label {
                    Text(title)
                } icon: {
                    Image(systemName: icon).foregroundStyle(accent)
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                if let value {
                    Text(value, format: .measurement(width: .abbreviated, usage: .asProvided))
                        .font(.title3.bold().monospacedDigit())
                } else {
                    ShimmerLine(width: 60, font: .title3)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
        }
        .loadingFade(isLoaded: info != nil)
        .accessibilityElement(children: .combine)
    }

    private var statistics: some View {
        Card(cornerRadius: 26) {
            VStack(alignment: .leading, spacing: 12) {
                Text(.baseStats)
                    .font(.title3.bold())
                    .accessibilityAddTraits(.isHeader)
                if let info {
                    ForEach(info.baseStatistics, id: \.name) { statistic in
                        let title = statistic.translation?.title(preferences: [locale.identifier]) ?? statistic.name
                        VStack(spacing: 5) {
                            LabeledContent(title) {
                                Text(statistic.value).fontWeight(.bold).foregroundStyle(.primary)
                            }
                            .font(.subheadline.weight(.medium).monospacedDigit())
                            ProgressView(value: statistic.progress)
                                .tint(accent)
                                .accessibilityHidden(true)
                        }
                    }
                } else {
                    ForEach(0..<6) { _ in
                        VStack(spacing: 5) {
                            HStack {
                                ShimmerLine(width: 96, font: .subheadline)
                                Spacer()
                                ShimmerLine(width: 32, font: .subheadline)
                            }
                            ShimmerPlaceholder().frame(height: 4)
                        }
                    }
                }
            }
        }
        .accessibilityHidden(info == nil)
    }
}
