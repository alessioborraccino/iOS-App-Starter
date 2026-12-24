import PokedexCore
import PokedexUI
import SwiftUI
import UI

struct PokemonSettingsScreen: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var size
    @AppStorage(Theme.preference.name) private var theme = Theme.preference.defaultValue
    @AppStorage(AppLanguage.preference.name) private var language = AppLanguage.preference.defaultValue
    private let palette = ColorPalette()

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.medium) {
                appearance
                languagePicker
            }
            .frame(maxWidth: 620)
            .padding(Spacing.medium)
        }
        .frame(maxWidth: .infinity)
        .pokedexBackground
        .pokedexNavigationTitle(.settingsTitle)
    }

    private var appearance: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            HStack {
                VStack(alignment: .leading, spacing: Spacing.small) {
                    Text(.appearanceTitle)
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                    Pill(Text(theme.title))
                        .controlSize(.small)
                        .accessibilityHidden(true)
                }
                Spacer(minLength: 0)
                if !size.isAccessibilitySize {
                    illustration
                }
            }
            Picker(.colorTheme, selection: $theme) {
                ForEach(Theme.allCases, id: \.self) { theme in
                    Text(theme.title).tag(theme)
                }
            }
            .pickerStyle(.segmented)
            .excludeCapsuleFromThemeTransition()
        }
        .padding(20)
        .background(settingsBackground)
    }

    private var settingsBackground: some View {
        PokedexBackgroundView(.card(tint: scheme == .dark ? .indigo : .cyan, watermarkDiameter: nil))
            .clipShape(.rect(cornerRadius: 20))
    }

    private var illustration: some View {
        ZStack {
            Image(systemName: scheme == .dark ? "moon.stars.fill" : "sun.max.fill")
                .font(.system(size: 66, weight: .semibold))
                .foregroundStyle((scheme == .dark ? Color.yellow : Color.orange).gradient)
                .offset(x: 8, y: -8)
            Image(systemName: "cloud.fill")
                .font(.system(size: 42))
                .foregroundStyle(.white.gradient)
                .offset(x: -16, y: 20)
        }
        .frame(width: 104, height: 100)
        .shadow(color: .indigo.opacity(0.18), radius: 5, y: 4)
        .accessibilityHidden(true)
    }

    private var languagePicker: some View {
        LabeledContent {
            LanguagePickerView(
                .languageTitle,
                selection: $language,
                title: languageTitle
            )
            .labelsHidden()
            .frame(minHeight: 44)
        } label: {
            Label {
                Text(.languageTitle)
            } icon: {
                Image(systemName: "globe").foregroundStyle(palette.accent)
            }
            .font(.headline)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, Spacing.medium)
        .background(settingsBackground)
    }

    private func languageTitle(_ language: AppLanguage) -> Text {
        switch language {
            case .system: Text(.languageSystem)
            case .english: Text(verbatim: "English")
            case .german: Text(verbatim: "Deutsch")
            case .italian: Text(verbatim: "Italiano")
        }
    }
}

extension Theme {
    fileprivate var title: LocalizedStringResource {
        switch self {
            case .system: .themeSystem
            case .light: .themeLight
            case .dark: .themeDark
        }
    }
}

#if DEBUG
    #Preview("Settings") {
        NavigationStack { PokemonSettingsScreen() }
    }
#endif
