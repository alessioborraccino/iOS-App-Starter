---
name: ios-starter-feature
description: Build or extend SwiftUI feature views, scenes and navigation in iOS App Starter apps. Reuse Starter UI components, design tokens, Clean Swift scenes, previews and test support.
---

Resolve symlinks. STARTER is two directories above this skill folder. APP is the consuming app's absolute root. Inspect the app's Modules/Package.swift, adjacent screens, shared UI and navigation. Read Sources/UI/README.md in Starter and check the relevant component initializers before writing UI.

## Choose the smallest change

Choose --style simple for a screen driven by bindings or preferences, medium for a screen with an observable view model, and full for coordinated loading and presentation. Use the same flag with create, add-feature and GenerateScene. Use `@ObservationIgnored @Injected` in the medium view model or `@Injected` in the full interactor. Test behavior specific to the feature.

- For a reusable view, compose existing components in the owning target. Accept display values, bindings and actions. Move app-specific UI into the app's shared UI target when multiple features use it.
- For another scene in an existing module, run Starter's GenerateScene dry run and generation described in ../ios-app-starter/SKILL.md. Wire its DIContainer factory, navigation and localized strings.
- For a new feature in a generated app, run `"$STARTER/Skills/ios-app-starter/scripts/starter" add-feature "$APP" Items --style medium` with the actual feature name. Replace the sample behavior and tests. For a custom navigation root without feature links, pass --no-route and wire the new screen into the existing navigation. In Pokédex, inspect PokedexTabView and the owning feature before choosing the entry point. Avoid duplicate routes. Preserve generator insertion comments.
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

For full scenes, name interactor methods after user or lifecycle events, such as `retryButtonTapped()` and `paginationFooterAppeared()`. Keep a distinct method for every event even when several forward to the same private operation. Views report events, interactors decide what to do, presenters update display state, and views render that state.

For full scenes, keep scene context in the screen's @State. Let the configurator assemble it, interactor own actions and cancellation, presenter derive display values and observable view model drive rendering. Keep child views free of service resolution. Use stable IDs and preserve state when returning from detail. AsyncButton suppresses duplicate taps but does not cancel work when removed.

For remote content implement loading, empty, success and retry where applicable. Use the owning target's Localizable.xcstrings and bundle. Supply accessible labels for controls and meaningful descriptions for decorative artwork in surrounding content. Preserve Dynamic Type and system appearance. Keep previews offline.

## Check behavior

Update the generated Swift Testing suites to assert actual transitions and actions. Use generated handlers and call counts. Follow the app's test conventions. Reuse Starter UITesting for snapshot coverage where the app uses it. Regenerate mocks and lint as in ../ios-app-starter/SKILL.md. Run the app's verification script or equivalent package and workspace tests. Launch in Simulator and verify the new route, back navigation and affected states.

## Required final audit

The generators run [the Starter audit](../ios-starter-audit/SKILL.md) automatically on writes. After subsequent manual edits, refresh generated mocks and run `"$STARTER/Skills/ios-starter-audit/scripts/audit" "$APP"` before reporting completion. The generated Scripts/verify includes this check. For existing apps without that hook, run it directly. Resolve findings within scope and rerun. Keep build and test verification separate.

Use [Starter testing](../ios-starter-testing/SKILL.md) for test design, generated mocks, snapshots and focused target runs.
