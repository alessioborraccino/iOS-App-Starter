---
name: ios-starter-feature
description: Build or extend SwiftUI feature views, scenes and navigation in iOS App Starter apps. Reuse Starter UI components, design tokens, Clean Swift scenes, previews and test support.
---

Resolve symlinks. STARTER is two directories above this skill folder. APP is the consuming app's absolute root. Inspect the app's Modules/Package.swift, adjacent screens, shared UI and navigation. Read Sources/UI/README.md in Starter and check the relevant component initializers before writing UI.

## Choose the smallest change

Choose --style simple for a screen driven by bindings or preferences, medium for a screen with an observable view model and a separate configurator, and full for coordinated loading and presentation. Use `--style detail` with `generate feature` or `generate scene` for a destination owned by navigation. Keep `create app` on simple, medium or full. Replace the sample integer ID with the domain ID or pass a summary to the interactor and its stable ID to the view model. Use `@ObservationIgnored @Injected` in the medium view model or `@Injected` in the full interactor. Test behavior specific to the feature.

- For a reusable view, compose existing components in the owning target. Accept display values, bindings and actions. Move app-specific UI into the app's shared UI target when multiple features use it.
- For another scene in an existing module, run the `generate scene` dry run and generation described in ../ios-app-starter/SKILL.md. Use the generated configuring protocol in navigation and localize the screen’s strings.
- For a new feature in a generated app, run `"$STARTER/Skills/ios-app-starter/scripts/starter" generate feature "$APP" Items --style medium` with the actual feature name. Replace the sample behavior and tests. For a custom navigation root without feature links, pass --no-route and wire the new screen into the existing navigation. In Pokédex, inspect PokedexTabView and the owning feature before choosing the entry point. Avoid duplicate routes. Preserve generator insertion comments.
- For API work follow ../ios-starter-repository/SKILL.md. For shared caching or data orchestration, follow the [service skill](../ios-starter-service/SKILL.md). Keep transport and decoding out of views.

## Compose the screen

Check Sources/UI/Components and DesignSystem first. Use components only where they fit the interaction.

| Need | Starter building blocks |
| --- | --- |
| Search and filters | SearchField, FilterOption, FilterBar, FilterScrollView |
| Grouped content and tags | Card, CollapsibleCard, Pill |
| Artwork and loading | RemoteImageView, ShimmerPlaceholder, ShimmerLine |
| Retry and actions | LoadFailureView, AsyncButton |
| Layout and styling | Adaptive components, Spacing, CornerRadius, Typography, ColorPalette |

For example, adapt this content view inside a generated screen.

```swift
private struct ItemRow: View {
    let item: Item

    var body: some View {
        Card {
            Text(verbatim: item.name)
                .font(Typography.headline.font)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, Spacing.medium)
    }
}
```

For full and detail scenes, name interactor methods after user or lifecycle events, such as `retryButtonTapped()` and `paginationFooterAppeared()`. Keep a distinct method for every event even when several forward to the same private operation. Views report events, interactors decide what to do, presenters update display state, and views render that state.

A standalone full screen owns `@State private var viewContext = FeatureConfigurator.context`. The configurator returns a fresh context for each screen. For a detail screen, navigation stores `FeatureScreen.Context?` as the selection. Call `makeContext(for:)` on selection and `makeScreen(_:)` with that existing context in the destination. The screen receives `let viewContext: Context`. Keep separate selections per tab and clear only the dismissed one. Use the navigation view model for coordinated routes. Avoid a second selection ID, route wrapper or rebuilding the context in `body`.

The detail view model exposes an immutable, nonisolated `id`. When the model is identifiable, `ViewContext` uses that ID for identity, equality and hashing. Two independent contexts can compare equal. Check their model and interactor references when testing ownership. Use local `@Bindable` only for controls that need bindings.

Keep initializers limited to storing inputs and dependencies. Restore preferences or run one-time setup in a guarded `viewLoaded()`. Use `viewAppeared()` for work that should repeat. Send parameterless events when the interactor already owns the selected input. Start asynchronous work in SwiftUI tasks and handle cancellation before publishing results.

Expose view modifiers through `View` extensions. Apply `.observingTheme(theme)` and `.observingLanguage(language.locale)` at the appropriate root. Keep branded modifiers such as Pokédex’s `.withPokeballReveal()` in the app.

Let the configurator assemble the scene. The interactor owns actions and cancellation, the presenter derives display values, and the observable view model drives rendering. Keep child views free of service resolution. Use stable IDs and preserve state when returning from detail. AsyncButton suppresses duplicate taps but does not cancel work when removed.

For remote content implement loading, empty, success and retry where applicable. Use the owning target's Localizable.xcstrings and bundle. Supply accessible labels for controls and meaningful descriptions for decorative artwork in surrounding content. Preserve Dynamic Type and system appearance. Keep previews offline.

## Search, lists and adaptive navigation

Follow the [remote collection workflow](remote-collection.md) for networked lists, SwiftData saves and accessibility verification. Keep one-shot button events separate from repeatable lifecycle tasks.

For a list that opens details, follow [the selection walkthrough](selection.md) before adapting the scaffold. It covers shared identity, callbacks, persistence, independent row controls and route tests.

For paginated screens, distinguish initial load, refresh and loading more. Keep usable rows on refresh or page failure. Retry the failed operation with its original cursor. Ignore repeated footer appearances during a load, stop at the end and merge by stable identity. On criteria changes, reset pagination, cancel obsolete requests and check that each completion still belongs to the active criteria and request before updating state or clearing loading flags. Cancellation should not display a failure. Preserve loaded pages on return from detail.

For side-by-side layouts, use Starter's AdaptiveSplitView with a separate optional selection per tab. Localize expand, collapse and close controls. Test selecting a second item, switching tabs, resizing to compact width and going back once. Keep selection callbacks in navigation. See PokedexNavigation/PokedexTabView.swift and PokedexSearch/Scenes/PokemonSearch in Example/Modules/Sources when available.

Check action labels, alerts, empty states and accessibility text in the package bundle, including after an in-app language change. Reserve verbatim text for user data or already localized values. Hide decorative images from VoiceOver. Give independently actionable controls distinct labels and verify reading order with large text.

## Check behavior

Update the generated Swift Testing suites to assert actual transitions and actions. Use generated handlers and call counts. Follow the app's test conventions. Reuse Starter UITesting for snapshot coverage where the app uses it. Regenerate mocks and lint as in ../ios-app-starter/SKILL.md. Run the app's verification script or equivalent package and workspace tests. Launch in Simulator and verify the new route, back navigation and affected states.

## Required final audit

The generators run [the Starter audit](../ios-starter-audit/SKILL.md) automatically on writes. After subsequent manual edits, refresh generated mocks and run `"$STARTER/Skills/ios-starter-audit/scripts/audit" "$APP"` before reporting completion. The generated Scripts/verify includes this check. For existing apps without that hook, run it directly. Resolve findings within scope and rerun. Keep build and test verification separate.

Use [Starter testing](../ios-starter-testing/SKILL.md) for test design, generated mocks, snapshots and focused target runs.
