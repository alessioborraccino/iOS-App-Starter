# UI

Import `UI` for reusable SwiftUI components, design tokens and theme support. The theme transition uses UIKit.

## Public API

- Use `LanguagePickerView` with an app-defined list of languages. Apply `.observingLanguage(locale)` at the root. Pass `nil` to inherit the system locale. Resolve dynamic labels using the SwiftUI environment locale.
- Apply `.observingTheme(theme)` at the root of your view hierarchy. The app supplies a `Theme` value and owns persistence.
- Language and theme changes crossfade the active window for 350 ms. Both modifiers respect Reduce Motion.
- `ColorPalette`: semantic colors with light and dark asset variants. Text colors use SwiftUI styles.
- `Typography`: native text styles through `font` and `textStyle`. `Typography.Scale` accepts optional font overrides.
- `Spacing` and `CornerRadius`: point values for layout and shapes.

## Scene ownership

A standalone full screen owns `@State private var viewContext = FeatureConfigurator.context`. The configurator returns a fresh context for each screen. For a detail screen, navigation stores `FeatureScreen.Context?` as the selection. Call `makeContext(for:)` on selection and `makeScreen(_:)` with that existing context in the destination. The screen receives `let viewContext: Context`. Keep separate selections per tab and clear only the dismissed one. Use the navigation view model for coordinated routes. Avoid a second selection ID, route wrapper or rebuilding the context in `body`.

The detail view model exposes an immutable, nonisolated `id`. When the model is identifiable, `ViewContext` uses that ID for identity, equality and hashing. Two independent contexts can compare equal. Check their model and interactor references when testing ownership. Use local `@Bindable` only for controls that need bindings.

## Components

- `SearchField(query: $query, prompt: Text("Search"), clearLabel: Text("Clear search"))` binds to the search text and dismisses the keyboard on submit.
- `LoadFailureView("Couldn’t load items", retryTitle: "Retry", retry: reload)` displays a localized message with an asynchronous retry action.
- `AsyncButton("Retry", action: retry)` disables itself and ignores additional taps until the action returns. The caller owns cancellation. Removing the button does not cancel the action. Use `AsyncButton(action: retry) { ... }` for custom labels.
- `Pill(Text("Featured"), systemImage: "star", tint: .orange, isSelected: true)` displays a label. Wrap it in a button for interaction. Omit the tint for a neutral pill.
- `Pill(Text("Featured"), image: Image("Badge"))` fits custom artwork to a Dynamic Type–scaled square. Use `Image("Badge").renderingMode(.template)` for a tinted icon.
- `Card { ... }` groups content on a rounded surface. Supply a tint, inset or corner radius to customize it.
- `CollapsibleCard` accepts a binding, a localized accessibility value, and separate header and content builders. Keep expansion state in the parent and key it by stable item IDs in lazy lists.
- `RemoteImageView(url:)` displays a decorative, aspect-fit image. Set the bounds with a frame or aspect ratio to reserve the same space during loading, success and failure. Provide accessible text in the surrounding content.
- The default image loader uses an ephemeral session without shared cookies, credentials or URL caching. Register a custom `imageDataLoader` for authenticated images and leave disk caching disabled. Before resolving the cache, apps serving exclusively anonymous public images can register `DIContainer.shared.imageCachePolicy.register { .publicImages }`. This opts into a 100 MiB disk cache with a seven-day lifetime from download. The cache indexes files on first use and evicts least recently used images when full, aiming for 80% capacity. Access times are kept in memory and default to file modification dates after a restart. Responses that specify freshness, vary by request, set cookies or restrict storage bypass the cache. Call `try await DIContainer.shared.imageCache().removeAll()` to purge files and invalidate pending downloads. Replace displayed views on sign-out.
- `ShimmerPlaceholder()` fills the proposed bounds and stays still when Reduce Motion is enabled.
- `ShimmerLine(width: 96, font: .headline)` reserves a line of text that scales with Dynamic Type.

See the design system previews for light, dark and accessibility layouts.

### Pills and filters

Use `Pill` directly for a label. For interactive filters, describe each choice with a `FilterOption`. The screen owns the selected IDs and updates them in each action. The bar supplies the buttons and renders their `Pill` labels.

```swift
@State private var selectedIDs: Set<String> = []

private var filters: [FilterOption] {
    [
        FilterOption(all: Text("All"), clearTitle: { Text("Clear (\($0))") }) {
            selectedIDs.removeAll()
        },
        FilterOption(id: "saved", title: Text("Saved"), systemImage: "bookmark", tint: .blue) {
            selectedIDs.formSymmetricDifference(["saved"])
        }
    ]
}

var body: some View {
    let bar = FilterBar(filters: filters, selectedIDs: selectedIDs)
    FilterScrollView(filterBar: bar, filterLabel: Text("Filters")) {
        results
    }
}
```

`FilterScrollView` keeps the bar above scrolling results. Empty filters hide the bar. Selection or query changes scroll results to the top.

Use `FilterBar` on its own or pass it to `FilterScrollView`. Set `isAdaptive: true` on the bar to try one or two static rows before scrolling horizontally.

## Conventions and branding

Use semantic colors for roles, not specific screen elements. Use native controls and system text styles where possible. Apply branding at the app boundary and pass values to views that need them:

```swift
var palette = ColorPalette()
palette.accent = .indigo
var scale = Typography.Scale()
// Supply an app font after registering it in the app target:
scale.overrides[.title] = .custom("BrandTitle", size: 28, relativeTo: .title)
```

Apply `.tint(palette.accent)` to the app root. Pass `palette` and `scale` to views and use `.font(scale[.title])`. Custom fonts should scale relative to the matching text style. The UI module bundles no fonts.

## Adding tokens

Add a semantic property to the relevant type. For adaptive colors, add light and dark variants to `Resources/Palette.xcassets` and resolve them with `bundle: .module`. Check contrast in both appearances. Add new typography cases to both mappings and update the previews.

## Scope

Use native SwiftUI components directly. It omits image caches, generic view models, navigation and global theme state. Debug previews show tokens and accessibility sizes.

## Verification

Run `Scripts/dev lint` and the package scheme on an iOS 27 simulator. See the root README for commands.

On December 15, 2026, the package simulator tests passed on iPhone 18 Pro (iOS 27.2). The unsigned generic iOS Release build also succeeded with Xcode 27.3 and Swift 6.4.4.
