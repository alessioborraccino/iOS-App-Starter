# iOS App Starter

Swift 6 libraries for iOS 27 and later. Validated with Xcode 27.3, Swift 6.4.4 and the iOS 27.3 SDK. Swift 6 language mode enables strict concurrency checking.

| Product | Responsibilities | Dependencies |
| --- | --- | --- |
| Core | Dependency injection, typed notifications, Keychain, actor-isolated file cache and timeouts | FactoryKit |
| Networking | HTTP requests, adapters, decoding, cancellable retries and optional traffic diagnostics | Core |
| AppLogging | Category loggers, local OSLog output and optional remote reporting | Core, swift-log |
| UI | Semantic design tokens and themes | SwiftUI, UIKit |
| UITesting | SwiftUI hosting and image assertions for test targets | UI, SnapshotTesting |

The name AppLogging keeps Apple’s swift-log module available as `Logging`. Run `swift run StarterCLI --help` on the development Mac to list commands. The first build compiles SwiftSyntax.

See [UI documentation](Sources/UI/README.md) for branding and typography. The [Pokédex example](Example/README.md) demonstrates app-owned tab navigation, Clean Swift scenes, live search and SwiftData persistence.

## Installing skills for new apps

Choose one command from the Starter checkout. Install once per agent, then start a new session in the parent directory of your next app.

```sh
Scripts/dev install-skills --codex   # ~/.codex/skills (default)
Scripts/dev install-skills --claude  # ~/.claude/skills
Scripts/dev install-skills --dir "$HOME/.agents/skills"
```

The command links all six Starter skills from this checkout. Keep the checkout in place so the links stay valid. The Codex and Claude Code options respect `CODEX_HOME` and `CLAUDE_CONFIG_DIR`. For another agent, pass its exact skills directory with `--dir`.

When the selected Xcode supports `xcrun agent skills export`, the command also copies its bundled skills. Otherwise, it skips Xcode skills. Rerun after upgrading Xcode to add new skills. Existing files, directories and symlinks are preserved, so previously copied skills stay at their installed version.

Try this prompt in the new session.

> Use ios-app-starter to create Pantry in ./Pantry with bundle ID com.example.Pantry. Build a searchable grocery list. Follow the generated project guide, add tests and run Scripts/verify.

New apps and development exports share one guide in `AGENTS.md`. Claude Code imports it through `CLAUDE.md`. For other agents, ask them to read `AGENTS.md` before editing. The guide covers the architecture, UI conventions and generated mocks used in Pokédex. Run `Scripts/verify` from the generated app to check structure, package and workspace tests, Release build and archive privacy requirements.

## Creating an app

Use the [iOS App Starter skill](Skills/ios-app-starter/SKILL.md) directly from this checkout or run its generator with Swift 6.4.

```sh
swift run StarterCLI create app Sample ../Sample --bundle-id com.example.Sample
swift run StarterCLI generate feature ../Sample About
```

New apps include an `AGENTS.md` with project-specific commands, links to the local Starter skills, architecture guidance, UI and formatting conventions, and test rules. Keep its relative links in sync when moving the Starter checkout.

Open `../Sample/Sample.xcworkspace` and select the Sample scheme. Home displays “Hello, World!” and the optional About link opens a second scene. The generated Modules package uses a relative dependency on this checkout. Keep the checkout available. No signing team is configured.

Run `swift run StarterCLI generate mocks --package ../Sample/Modules` and `Scripts/dev lint --package ../Sample/Modules` from Starter to work only on the app package. Run `Scripts/dev test app` for a disposable scaffold, collision checks, mock regeneration, simulator tests and a Release build.

Generated apps include a three-layer `AppIcon.icon` for Icon Composer and a native launch screen configured in `Configuration/Launch.plist`. The generator combines the icon layers into a centered vector mark at creation time. When rebranding, update `LaunchMark` and the light and dark `LaunchBackground` colors in the app asset catalog alongside the icon.

Run `Scripts/verify` from the generated app to test both schemes and build Release. This command applies `LM_SKIP_METADATA_EXTRACTION=YES` to SwiftPM test products too. If adding App Intents, remove the app target setting and run `LM_SKIP_METADATA_EXTRACTION=NO Scripts/verify`.

The [Starter audit](Skills/ios-starter-audit/SKILL.md) runs automatically when creating an app, adding a feature, repository or service, generating a scene in a Starter workspace, and running a newly generated app’s `Scripts/verify`. Failed generation rolls back the generator’s writes. Dry runs skip the audit. Run it directly after custom edits.

```sh
swift run StarterCLI audit Example
swift run StarterCLI audit ../Sample --json
Scripts/dev test audit
```

The audit checks SwiftPM dependencies, workspace and test wiring, scene structure, repository DI, actor services, Starter component name collisions, test conventions and mock freshness. It requires a trusted local manifest. Build and run tests separately to check behavior.

Four other companion skills reuse the same local checkout.

- [Stateless API repositories](Skills/ios-starter-repository/SKILL.md) covers Starter Networking, Core DI and offline tests with generated mocks.
- [Actor services](Skills/ios-starter-service/SKILL.md) generate a cached service, DI registration, mocks and offline tests over an existing repository.
- [Testing](Skills/ios-starter-testing/SKILL.md) covers generated mocks, deterministic concurrency and snapshots. Run `swift run StarterCLI test-target ../Sample SampleHomeTests` for an audited, focused package run.
- [Feature views](Skills/ios-starter-feature/SKILL.md) covers simple, medium, full and detail scenes, navigation, shared UI components and design tokens.

For a stateless JSON GET repository in an existing generated feature, supply the contract explicitly. The following example decodes a list. Remove `--dry-run` to apply the changes.

```sh
swift run StarterCLI generate repository ../Sample Item --module SampleAbout \
  --url https://api.example.com/items --list --field id:Int --field name:String --dry-run
```

After generating ItemRepository, add a service to the same module. The generator reads the existing model and fetch result, including whether the response is a list.

```sh
swift run StarterCLI generate service ../Sample Item --module SampleAbout --dry-run
swift run StarterCLI generate service ../Sample Item --module SampleAbout
```

The interactor can resolve `@Injected(\.itemService) private var service: any ItemService`. Core's `SharedTask` shares a load and retains successful results until invalidated. Call `await service.invalidate()` before fetching fresh data. Existing waiters finish with their original request. A cancelled caller leaves the shared load running. For keyed resources, see Pokédex's bounded detail cache.

## Exporting a take-home submission

Keep working in your original app. Export creates a separate copy in a new directory outside the app and refuses to overwrite an existing destination.

| Mode | Command |
| --- | --- |
| Development (default) | `swift run StarterCLI export ../Sample ../Sample-Development` |
| Submission | `swift run StarterCLI export ../Sample ../Sample-Submission --submission` |

Development copies include StarterCLI, templates, skills, agent instructions and the audit under `Packages/Starter` or at the app root. Open the copy in Codex to continue development. For custom navigation, use `generate feature --no-route` and connect the new screen manually.

Use `--submission` for the final handoff. It omits development tooling, agent instructions and unused optional Starter libraries. It removes Starter’s insertion comments, mock generation directives and development README section. Generated mocks, tests, app documentation, attribution and verification scripts stay in the copy. The older `--minimal` flag is an alias for `--submission`.

Both copies include the workspace, app, configuration, Modules and local Starter libraries. SwiftPM needs internet access on first resolution. Review the copied files for credentials, preserve required disclosures and include custom resources outside the standard folders manually. Verify the copy before delivery.

```sh
../Sample-Submission/Scripts/verify
```

## Creating a SwiftUI scene

Use `--style simple` for a screen, `--style medium` for a screen, observable view model and configurator, or `--style full` for a configurator, interactor protocol and implementation, presenter, view model and screen. The CLI supports the same flag for `create app`, `generate feature` and `generate scene`. The default is full. Use `--style detail` with `generate feature` or `generate scene` for a destination owned by navigation. Keep `create app` on simple, medium or full. Replace the sample integer ID with the domain ID or pass a summary to the interactor and its stable ID to the view model. Each style generates one relevant Swift Testing suite. Replace the sample behavior and tests together.

Run these commands from the Starter checkout. The first previews a standalone scene, the second writes it, and the third previews a navigation-owned destination.

```sh
swift run StarterCLI generate scene PokemonFavorites --module PokedexHome --package Example/Modules --dry-run --json
swift run StarterCLI generate scene PokemonFavorites --module PokedexHome --package Example/Modules
swift run StarterCLI generate scene FavoriteDetail --style detail --module PokedexHome --package Example/Modules --dry-run --json
```

For a new module in a generated workspace, run `swift run StarterCLI generate feature "$APP" ItemDetails --style detail`. The sample button selects item 1. Connect the selection to your list and replace the sample ID. For an existing navigation root without the feature markers, use `--no-route` and wire the destination manually.

A standalone full screen owns `@State private var viewContext = FeatureConfigurator.context`. The configurator returns a fresh context for each screen. For a detail screen, navigation stores `FeatureScreen.Context?` as the selection. Call `makeContext(for:)` on selection and `makeScreen(_:)` with that existing context in the destination. The screen receives `let viewContext: Context`. Keep separate selections per tab and clear only the dismissed one. Use the navigation view model for coordinated routes. Avoid a second selection ID, route wrapper or rebuilding the context in `body`.

The detail view model exposes an immutable, nonisolated `id`. When the model is identifiable, `ViewContext` uses that ID for identity, equality and hashing. Two independent contexts can compare equal. Check their model and interactor references when testing ownership. Use local `@Bindable` only for controls that need bindings.

Keep initializers limited to storing inputs and dependencies. Restore preferences or run one-time setup in a guarded `viewLoaded()`. Use `viewAppeared()` for work that should repeat. Send parameterless events when the interactor already owns the selected input. Start asynchronous work in SwiftUI tasks and handle cancellation before publishing results.

For full and detail scenes, name interactor methods after user or lifecycle events, such as `retryButtonTapped()` and `paginationFooterAppeared()`. Keep a distinct method for every event even when several forward to the same private operation. Views report events, interactors decide what to do, presenters update display state, and views render that state.

Use an UpperCamelCase scene name without a `Screen` suffix. The package path defaults to the current directory and can point to another trusted local package. The generator evaluates its manifest with SwiftPM. The existing production target must depend on Starter’s `Core` and `UI` products. Its companion test target must depend on the production target. Both must use automatic source discovery and the standard layout.

- Production files go in `Sources/<Module>/Scenes/<Scene>/`.
- Tests go in `Tests/<Module>Tests/`. Make sure the target is already in your test plan.
- Each style registers an internal configurator through a package-scoped protocol. For example, inject `@Injected(\.configurePokemonFavorites) private var favorites: any PokemonFavoritesConfiguring` in navigation and call `favorites.makeScreen()`. The method returns `PokemonFavoritesScreen` directly. The scene generator leaves manifests, test plans and routes unchanged.

For automation, run `swift run --package-path <starter-checkout> StarterCLI generate scene <Scene> --module <Module> --package <absolute-package-path> --dry-run --json`. On success, stdout contains a JSON object with `dryRun` and an ordered `files` array of absolute paths. Omit `--dry-run` to apply the same checks and create files. Errors go to stderr with nonzero exit status. Existing destination files block the entire operation. Run the consuming package’s test plan after generation.

### Xcode

Run `Scripts/dev templates` once. It links this checkout’s Templates directory into your user file templates and refuses to replace another installation. Keep the checkout in place. The CLI works independently of this installation.

For a navigation-owned destination, use **Detail Scene** and **Detail Scene Tests** in the same steps.

1. Create or select the scene folder under `Sources/<Module>/Scenes`. Press **⌘N** and choose **iOS App Starter → Scene**. Enter the scene name.
2. Select `Tests/<Module>Tests`. Press **⌘N** and choose **iOS App Starter → Scene Tests**. Enter the same scene name and the production module name.

Run `Scripts/dev test scene` to check installation, dry runs, collisions, template substitutions, formatting and simulator tests in a disposable copy of the Pokédex modules.

## Composition

Add Core and the service products you need to the consuming target. Resolve dependencies with `@Injected` in the interactor or medium scene view model. Mark injected properties in observable models with `@ObservationIgnored`. Keep scene-specific types out of the global container.

```swift
import AppLogging
import Core
import Networking

let container = DIContainer.shared
let repository = container.httpRepository()
let logger = container.log("Search")
let notifications = container.notificationCenter()
```

| Registration | Lifetime | Reason |
| --- | --- | --- |
| notificationCenter | Cached | Observers and senders use the same private center per container. |
| urlDataLoader | Cached | Reuse a URLSession and its connection pool. |
| remoteLogger | Cached | Categories share a backend. The default discards remote events. |
| keychain | Transient | Starter serializes writes and deletes across service instances in the same process. Other processes sharing the access group can still modify items. |
| httpRepository | Transient | Supplies the registered loader and fresh decoder to customHTTPRepository. |
| customHTTPRepository | Transient | Uses the supplied loader and decoder directly. |
| log(category) | Transient | Category and backend are captured at construction. |

Register overrides before resolution. Existing objects retain their original dependencies. Use `container.notificationCenter.register { NotificationCenter.default }` when system-wide delivery is needed. URLSession’s default configuration can share system cookie, credential and cache storage. Register an ephemeral session or a generated loader mock when isolation matters.

### Declaring dependencies

Extend `DIContainer` in the module that owns the service. The namespace defaults to `DIContainer.self` across modules. Pass `namespace:` to isolate registrations with identical keys and signatures. The key defaults to the calling property name via `#function`. Pass an explicit `key:` when declaring multiple dependencies in one function or forwarding through a helper.

```swift
import Core

actor SearchCache {}

extension DIContainer {
    var searchCache: Dependency<SearchCache> {
        dependency(scope: .cached) { SearchCache() }
    }
}

let isolated = DIContainer()
let cache = isolated.searchCache()
isolated.searchCache.register { SearchCache() }
isolated.searchCache.resetCache() // Evict the value and retain the override.
isolated.searchCache.reset()      // Restore the original constructor and evict the value.
```

- `DIContainer.shared` is the app default. Each `DIContainer()` owns independent storage. Resolve nested dependencies through `self` so they use the receiving container.
- `Dependency<Value>` is a callable handle. A retained handle observes later changes. The default scope `.transient` runs the constructor on every resolution. `.cached` reuses the result per container until eviction, replacement or reset. Container-wide `resetCache()` and `reset()` have the same semantics as their single-dependency counterparts. Reset cached consumers separately if their dependencies change.
- Use `Dependency<Value>` for Sendable services and `ParameterizedDependency<Parameter, Value>` with `parameterizedDependency` for runtime arguments such as `container.log("Search")`. Use `MainActorDependency<Value>` with `dependency { @MainActor in ... }` for services such as `container.pokemonLibrary()`. For main-actor constructors with arguments, use `MainActorParameterizedDependency<Parameter, Value>` with `parameterizedDependency { @MainActor input in ... }`. Main-actor and parameterized services are transient. Each call passes the current argument to the registered constructor. Override with `container.log.register { category in ... }` and restore with `container.log.reset()`. Weak sharing, custom scopes and injection property wrappers are outside this API.
- Use `ThrowingDependency<Value, Failure>`, `ThrowingParameterizedDependency<Parameter, Value, Failure>`, `ThrowingMainActorDependency<Value, Failure>` or `ThrowingMainActorParameterizedDependency<Parameter, Value, Failure>` for throwing constructors. Resolution propagates the declared error with `try`. Cached services retry after failure and cache only successful values. The corresponding nonthrowing aliases use `Never` and require no `try`.
- The [Core adapter](Sources/Core/DI/DIContainer.swift) keeps FactoryKit private. It identifies registrations by namespace, signature (including any parameter type), value type and static key. Scope is independent of identity. Changing the backend requires updating the adapter and package dependency only.

## Using the services

- Build a custom repository with `container.customHTTPRepository((loader: loader, decoder: decoder))`. Successful data requests return a nonoptional HTTP response. Use the decoding closure for caller-isolated state and the standard decoding overload for work off the caller’s actor.
- Use contextual adapter factories, for example `requestAdapters: [.acceptRequestHeader(), .bearerAuthorizationRequestAdapter(token: token), .queryItemsAdapter(items: items)]`. Credential providers run on each attempt.
- Retries are opt-in. Pass `.counterRetrier(maxRetryCount: 2, retryDelay: .milliseconds(500))` for transient failures on idempotent methods. Timeouts also take Swift Duration, for example `try await withTimeout(.seconds(3)) { … }`. Cancellation is cooperative.
- Use `logger.info("Loaded", arguments: ["source": "cache"])` for structured metadata. Errors default to remote delivery when a backend is configured. Pass `isRemote: false` for local events. Keep secrets out of messages and metadata.
- Use MainActorMessage for actor-local notifications and AsyncMessage for transferable events. Retain the observation token.
- Resolve a file cache by element type and pass its location as a tuple. Each resolution returns a fresh cache or throws a path validation error. Retain one instance per file.

```swift
let fileCache = container.fileCache(for: String.self)
let cache = try fileCache((directory: nil, fileName: "resources", baseDirectoryURL: .cachesDirectory))
```

## Verification

Run `Scripts/dev lint` to check tests and generated mocks. Run `Scripts/dev test` for all tooling integration suites. See [developer commands](Scripts/README.md) for focused checks, formatting and Git hooks.

Open `Package.swift` in Xcode, select `iOS-App-Starter-Package` and press ⌘U to run the `Starter` plan. For Pokédex, open `Example/Pokedex.xcworkspace`, select `Pokedex` and press ⌘U. The [example verification guide](Example/README.md#verification) shows how to run the same plan from the standalone package. Run Starter before Pokédex and wait for each plan to finish. Both plans enable parallel testing internally.

Use Xcode 27.3 and an iPhone 18 Pro simulator running iOS 27.3 to match the UI reference images. Run both test commands from the repository root for full coverage. To focus on UI tests, add `-only-testing:UITests` before `test` in the Starter command.

```sh
Scripts/dev lint
xcodebuild -scheme iOS-App-Starter-Package -testPlan Starter -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.3' test
(cd Example/Modules && xcodebuild -scheme PokedexModules-Package -testPlan Pokedex -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.3' test)
xcodebuild -scheme iOS-App-Starter-Package -destination 'generic/platform=iOS' -configuration Release build
```

Xcode 27.3 can warn about a missing AppIntents framework when building test bundles. To skip metadata extraction for these packages, add `LM_SKIP_METADATA_EXTRACTION=YES` before `test` in the commands above. The Pokédex app target already sets this flag. Remove it before adding App Intents.

Use `@Injected(\.httpRepository) private var repository: any HTTPRepository` to resolve a service once when its owner initializes. The wrapper supports nonthrowing dependencies and main-actor dependencies with a `Void` parameter. Explicit handles remain available for other signatures.

`DIContainer.shared` follows FactoryKit’s task-local container. Add FactoryTesting only to test targets and use its Debug-only `@Suite(.container)` trait to isolate shared overrides. Register generated mocks before constructing consumers. A separate `DIContainer()` retains independent storage. See [tooling instructions](Scripts/README.md) for Release test flags, formatting and hooks.

### UI snapshots

Add `.product(name: "UITesting", package: "Starter")` to the consuming test target and exclude `__Snapshots__` from its sources. The product wraps Point-Free’s SnapshotTesting. Keep it out of app targets. Run the test command above with `-only-testing:UITests` to check the starter UI suites.

```swift
import UITesting

// Inside a main-actor test
assertAppearance(pill)
assertAppearance(pill, usesAccessibilitySize: true)
assertAppearance(screen, configuration: .screen, locale: Locale(identifier: "de"), named: "loaded")
```

Each assertion compares light and dark images. Components use a 320-point width and their ideal height. Screens use a 390 × 844 point viewport. Give different states in the same file distinct names. Each test file owns its references under the adjacent `__Snapshots__` directory. See [Pokédex Settings](Example/Modules/Tests/PokedexSettingsTests/PokemonSettingsScreenTests.swift) for a screen example.

For an intentional visual change, review the image diff first. Move only the affected reference images aside and rerun the affected suite. SnapshotTesting records missing images and fails that first run. Inspect the new PNGs, then rerun the suite to verify the comparisons. Include the reviewed images with the change.

`SearchField` and `FilterScrollView` use interaction and geometry assertions because offscreen snapshots cannot reliably capture their glass effects. For windowless interaction tests, retain a `UIHostingController`, call `mount(host)` for the initial layout, and call `render(host)` after changes. The helper uses SnapshotTesting to render a single frame. Test asynchronous image states separately because the offscreen window is temporary.

### Linking

The starter leaves linkage to SwiftPM. The example links Core into the app executable. If distributing dynamic frameworks, link all clients to one dynamic Core image. Embedding separate static copies of Core in multiple frameworks can duplicate shared state. Keep FactoryKit private to Core. Validate the final app’s link graph when changing packaging.

## Release checks and security defaults

Run `Scripts/verify` from a clean checkout on a macOS CI runner with Xcode and the configured simulator. It runs lint, generator integration tests, both package plans and an unsigned device archive. Generated apps use their own `Scripts/verify` with the local Starter checkout. The archive check verifies that the app manifest matches its source and that Core and UI include their required reasons. Review app-specific API usage, collection and tracking separately before signing and distributing.

Keychain reads and deletion now require `try`. A missing item returns `nil` and deleting it succeeds. Other system failures throw `KeychainServiceError.status` with the original status. Writes use device-only protection while unlocked. Apps requiring background access can register `keychainAccessibility` as `.afterFirstUnlockThisDeviceOnly` before resolving the service. Changes apply on subsequent writes.

FactoryKit 3.7.1 can report a Swift access race in CrossPlatformLock under concurrent resolution. Run `RUN_TSAN=1 Scripts/verify` to include the DI sanitizer suite. The default verification skips that optional diagnostic.

Image disk caching is opt-in. See [image loader policy](Sources/UI/README.md) before enabling it. Existing image cache conformers must implement `removeAll()`. Regenerate mocks after migrating.
