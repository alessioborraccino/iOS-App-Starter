# From a generated detail to a real selection

Use this walkthrough when a list opens an item and stores progress. Adapt names and access levels to the app. It works without the example checkout.

## Define one identity

For a fixed catalog shared by two features, define the identity once in an app-owned domain module.

```swift
package enum Supply: String, CaseIterable, Identifiable, Sendable {
    case passport, charger, rainJacket = "rain-jacket"

    package var id: Self { self }
}
```

In the typed package manifest, declare the module in `Module`, add its target and add `.module(.myAppDomain)` to every target that imports it. For remote data, retain the server's stable ID and pass a summary if the destination needs more context. Keep localized labels in UI targets.

Drive the rows and progress denominator from the same collection. Use exhaustive switches for closed sets. For open IDs, show an unavailable state if lookup fails. Never substitute another item's content. Avoid persisting indexes, translated labels or hash values.

## Wire the route

1. Replace the generated sample button with a typed callback on the source configuring protocol, implementation and screen. A row calls `showTip(supply)`. Keep the destination module out of the source feature.
2. In navigation, assign `selection = tipConfigurator.makeContext(for: supply)`. Keep `.navigationDestination(item: $selection)` and pass the supplied context to `makeScreen`. Preserve the generator markers. Remove any unused generated navigation label and its obsolete catalog entry.
3. Replace the placeholder Int in the detail protocol, configurator, interactor, presenter if needed, view model, previews and tests. The view model's immutable nonisolated ID must match the selected item. Keep the display title separate from identity.
4. For a toggle and a detail button in one list row, give them independent tap targets and localized accessible names. Confirm with VoiceOver that opening a tip does not change progress and toggling does not navigate.

## Restore progress safely

Inject the defaults store. Keep the storage key private to its owner and stable across renames. For small non-sensitive selections, encode stable raw values and discard unknown entries when restoring.

```swift
private let packedKey = "packing.packed.v1"

func restore(from defaults: UserDefaults) -> Set<Supply> {
    Set((defaults.stringArray(forKey: packedKey) ?? []).compactMap(Supply.init(rawValue:)))
}

func save(_ supplies: Set<Supply>, to defaults: UserDefaults) {
    defaults.set(supplies.map(\.rawValue).sorted(), forKey: packedKey)
}
```

Use Core's `UserDefaultKey` subscript for supported single string-backed preferences. Keep collection serialization explicit. Guard initial restoration in `viewLoaded()`, mark internal observation guards with `@ObservationIgnored`, and avoid writes during restoration. Use one observable owner when multiple scenes edit the same values. Review the app privacy manifest for direct defaults access.

## Prove the route

The concrete detail configurator is internal to the feature. Resolve the package-visible registration in navigation tests. For example, with a generated PackingTip feature, declare `.core`, `.module(.myAppDomain)` and `.module(.myAppPackingTip)` as direct dependencies of `.testTarget(for: .navigation, dependencies: ...)`. Import Core and both modules and use `@testable import MyAppNavigation`. On the main actor, resolve `let configurator = DIContainer().configurePackingTip()` and exercise the same selection handler the screen uses. Keep concrete implementations internal.

After changing domain types or imports, refresh generated mocks even if the interactor's events stayed the same. Set `STARTER` as shown in the generated guide and run these commands from the app root.

```sh
swift run --package-path "$STARTER" StarterCLI generate mocks --package "$PWD/Modules"
Scripts/verify
```

Exercise at least two distinct selections through the production routing code. Check that the selected ID and displayed content agree, dismiss and reopen, then verify the source state. Test an unknown stored value alongside a valid one, repeated loading and removal followed by a fresh read. Run the package and workspace tests. Check the actual controls and back navigation in Simulator.
