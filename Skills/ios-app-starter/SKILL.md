---
name: ios-app-starter
description: Use when asked to start or build an iOS or SwiftUI app from iOS App Starter, create an iOS take-home challenge, add a feature or scene, or export a self-contained development copy or reviewer submission.
---

Use the directory containing this file as SKILL. Resolve symlinks first. STARTER is two directories above SKILL. Run only on trusted local Swift packages because SwiftPM evaluates manifests. Use Xcode 27.3 and Swift 6.4.

## Choose the scene for each feature

When working in a development export, prefer its bundled skills and use the app’s Packages/Starter as STARTER, even if a global copy is installed. Otherwise use this checkout directly. For a take-home, check the assignment rules, build the requested behavior, verify it, and export a separate reviewer copy unless the user only wants a scaffold or working project. Keep the editable app connected to Starter.

Choose the smallest style that fits. Pass `--style` explicitly to `create app`, `generate feature` or `generate scene`. The CLI keeps `full` as the compatibility default.

- `simple` uses a screen for static content, bindings or preferences.
- `medium` uses a screen and observable view model for local state, validation or actions. The template generates a separate configurator file, as in Pokédex Settings. Keep the model in `@State` and use `@ObservationIgnored @Injected` for services.
- `full` adds a configurator, interactor protocol and implementation, and presenter for complex loading, cancellation, pagination or mapping. Search is the example. Keep `@Injected` in the interactor.
- Use `--style detail` with `generate feature` or `generate scene` for a destination owned by navigation. Keep `create app` on simple, medium or full. Replace the sample integer ID with the domain ID or pass a summary to the interactor and its stable ID to the view model.

A standalone full screen owns `@State private var viewContext = FeatureConfigurator.context`. The configurator returns a fresh context for each screen. For a detail screen, navigation stores `FeatureScreen.Context?` as the selection. Call `makeContext(for:)` on selection and `makeScreen(_:)` with that existing context in the destination. The screen receives `let viewContext: Context`. Keep separate selections per tab and clear only the dismissed one. Use the navigation view model for coordinated routes. Avoid a second selection ID, route wrapper or rebuilding the context in `body`.

The detail view model exposes an immutable, nonisolated `id`. When the model is identifiable, `ViewContext` uses that ID for identity, equality and hashing. Two independent contexts can compare equal. Check their model and interactor references when testing ownership. Use local `@Bindable` only for controls that need bindings.

Keep initializers limited to storing inputs and dependencies. Restore preferences or run one-time setup in a guarded `viewLoaded()`. Use `viewAppeared()` for work that should repeat. Send parameterless events when the interactor already owns the selected input. Start asynchronous work in SwiftUI tasks and handle cancellation before publishing results.

For full and detail scenes, name interactor methods after user or lifecycle events, such as `retryButtonTapped()` and `paginationFooterAppeared()`. Keep a distinct method for every event even when several forward to the same private operation. Views report events, interactors decide what to do, presenters update display state, and views render that state.

Replace the sample and its test together. Test one observable behavior per case. Add separate presenter tests only for meaningful formatting or state decisions.

## Create an app

Choose an UpperCamelCase Swift identifier and a new destination directory. Derive them from the request when clear. Use the supplied bundle identifier or disclose the org.example placeholder. Leave signing to the app owner.

```sh
"$SKILL/scripts/starter" create app MyApp "$APP" --style simple --bundle-id org.example.MyApp
```

Read the generated AGENTS.md at the app root. Preserve local additions on subsequent edits. Open MyApp.xcworkspace. Keep the app target thin. Modules owns navigation and feature targets. The manifest references the local Starter checkout by relative path. Update that path if either directory moves independently.

New apps use typed declarations in `Modules/Package.swift`. Declare each module name once in `Module`, reference it with `.module(.myAppReports)` in dependency arrays and use `.testTarget(for: .myAppReports)` to include the tested module automatically. Add Starter products such as `.core`, `.ui` and `.networking` directly to dependency arrays.

Home displays a localized greeting. For a scaffold request, keep it. For a product request, replace the greeting and assertions with the first requested behavior. Use Example/Modules in Starter as an architectural reference. Keep domain models, branding, credentials and persistence specific to the new app.

The generated AppIcon.icon is editable in Icon Composer. Keep the three SVG layers separate when rebranding. The generator combines the original layers into LaunchMark once. When changing branding later, update LaunchMark and the light and dark LaunchBackground colors in Assets.xcassets too. Configuration/Launch.plist defines the native launch screen. Keep launch independent of SwiftUI state and avoid artificial delays.

For app-wide setup, keep the app target thin. Share one main-actor app context across windows and guard `AppInteractor.viewLoaded()` against repeated appearances, including after failure. Configure cache policy before resolving the cache. Open storage through a cached `ThrowingDependency<ModelContainer, any Error>` and pass the resolved container directly to its consumer. Present loading, ready and storage failure explicitly. Preserve the native launch artwork until ready, then apply any app-specific reveal. Keep per-window navigation and animation state separate.

Expose view modifiers through `View` extensions. Apply `.observingTheme(theme)` and `.observingLanguage(language.locale)` at the appropriate root. Keep branded modifiers such as Pokédex’s `.withPokeballReveal()` in the app.

## Plan a product feature

For networked lists with saved items, follow the [remote collection workflow](../ios-starter-feature/remote-collection.md). Plan offline behavior and independent storage, transport and pagination failures before choosing scene state.

For list-to-detail flows, read [the selection walkthrough](../ios-starter-feature/selection.md). Decide who owns the catalog and its stable identifiers before generating screens. Derive rows, counts and saved selections from that source. Include a navigation test target when routing owns behavior.

Follow Starter naming checks from the first edit. Give types singular names such as `PackingRouter`. Use predicates for Boolean parameters and properties (`isPacked`, `hasLoaded`), plural names for collections (`packedIDs`) and preserve acronyms. Renaming Swift symbols must preserve stored keys and wire values.

Trace one user action from the route through display state, data access and failure recovery before adding modules. The generator creates a starting screen. Replace sample actions, IDs and assertions together. Use the [feature skill](../ios-starter-feature/SKILL.md) for UI and the [testing skill](../ios-starter-testing/SKILL.md) for behavioral coverage.

When multiple features share data, follow the dependency direction in Example/Modules/Package.swift. Put shared domain types, storage and registrations in an app-owned core target. Put reusable domain views in an app-owned UI target. Keep features independent by passing selection and navigation callbacks through configurators. Navigation imports and composes features. Avoid exposing concrete repositories or storage records across modules. Keep code used by only one feature local.

For app preferences, inject an isolated defaults store, restore settings once and propagate changes at the root. Verify that changing language or theme preserves navigation and updates visible content. Check storage failures, offline relaunch and cache scope when applicable. Development exports contain the skills and tools but omit Example, so use the generated guide and these conventions there.

## Extend the app

For feature UI follow [Starter feature views](../ios-starter-feature/SKILL.md). For API clients follow [stateless repositories](../ios-starter-repository/SKILL.md). For shared caching or data orchestration, follow the [service skill](../ios-starter-service/SKILL.md). Check Starter products before introducing equivalent app code.

```sh
"$SKILL/scripts/starter" generate feature "$APP" Reports --style full
```

This adds MyAppReports, its tests, a package-scoped configuring protocol registered on DIContainer with a concrete screen return type, a navigation link and a parallel test plan entry. Preserve the feature insertion comments in Package.swift and RootView.swift. For a custom navigation root such as Pokédex, pass --no-route to generate feature, then import the new module and wire its screen into the existing navigation where the requested interaction belongs. Verify the route. If markers are missing, inspect the existing structure and integrate manually without replacing custom code.

For a selected item, run `"$SKILL/scripts/starter" generate feature "$APP" ReportDetail --style detail`. Generated navigation holds a separate optional context for each destination. Replace the sample button and ID 1 with the real selection. Older roots without the feature properties and destinations markers require `--no-route` and manual wiring.

For another scene inside an existing feature, run the following from Starter with an absolute APP path.

```sh
swift run StarterCLI generate scene Summary --style medium --module MyAppReports --package "$APP/Modules" --dry-run --json
swift run StarterCLI generate scene Summary --style medium --module MyAppReports --package "$APP/Modules"
```

Inject `@Injected(\.configureSummary) private var summaryConfigurator: any SummaryConfiguring` in navigation and call `summaryConfigurator.makeScreen()` for a standalone route, localize visible strings in the owning target, and test the behavior. Use Starter UI components before adding app-owned components. Keep services in the owning module and resolve them through Core. Mark protocols needing mocks with `/// @mocked`. Use generated handlers and call counts. Follow the generated Swift Testing suite, sentence and spacing conventions.

## Verify

Run from Starter. Set DESTINATION to override the default iPhone 18 Pro simulator on iOS 27.2. Keep parallel tests enabled within each package. Run Starter first and wait for it to finish before starting Pokédex when both plans apply.

```sh
swift run StarterCLI generate mocks --package "$APP/Modules"
Scripts/dev lint --package "$APP/Modules"
"$APP/Scripts/verify"
```

The generated script runs the package plan, workspace Test action, Release build and a clean unsigned device archive with privacy checks. It passes LM_SKIP_METADATA_EXTRACTION=YES to cover SwiftPM test products as well as the app. For older apps without the script, run the equivalent commands from [the template](assets/verify), replacing __APP__ with the app name, __AUDIT__ with the audit executable path and __RELEASE__ with the path to Starter Scripts/verify-release. If the app adopts App Intents, remove the skip setting from the project and run verification with LM_SKIP_METADATA_EXTRACTION=NO.

Launch the Debug app on the simulator and check Home and any new routes. Report the workspace path, local dependency, verification results and remaining setup.

## Required final audit

The generators run [the Starter audit](../ios-starter-audit/SKILL.md) automatically on writes. After subsequent manual edits, refresh generated mocks and run `"$STARTER/Skills/ios-starter-audit/scripts/audit" "$APP"` before reporting completion. The generated Scripts/verify includes this check. For existing apps without that hook, run it directly. Resolve findings within scope and rerun. Keep build and test verification separate.

Use [Starter testing](../ios-starter-testing/SKILL.md) for test design, generated mocks, snapshots and focused target runs.

## Export a take-home submission

Default to development for continued work. This copy includes StarterCLI, templates, skills, agent instructions and the audit. For a final handoff or a project without AI tooling, use `--submission`. This removes Starter’s development instructions, generator markers and unused optional libraries while retaining tests and generated mocks. Preserve attribution and required AI-use disclosures. If both copies are requested, use separate sibling destinations.

Choose a new sibling directory for REVIEW. Write the assignment summary, assumptions, tradeoffs and reviewer instructions in the original app README. Check that the selected app folders contain no credentials, personal files or development-only fixtures. Preserve the reusable Starter disclosure. The export includes app sources, tests, workspace, configuration, local Starter libraries and a standalone verification script. SwiftPM still resolves external dependencies online.

```sh
"$SKILL/scripts/starter" export "$APP" "$REVIEW"
"$REVIEW/Scripts/verify"
```

For a submission, use `"$SKILL/scripts/starter" export "$APP" "$REVIEW" --submission`. Run its Scripts/verify too. If the user asks for an archive, include hidden directories such as `Modules/.swiftpm` and, for development copies, `.agents` and preserve script permissions. Archive the pristine copy before verifying a separate extraction so build artifacts stay out of the submission.

Inspect the exported README and workspace. Report the output path and verification results. Keep custom resources or scripts outside the standard generated folders under review and include them explicitly if required. Do not send or publish the submission.
