---
name: ios-app-starter
description: Use when asked to start or build an iOS or SwiftUI app from iOS App Starter, create an iOS take-home challenge, add a feature or scene, or export a self-contained development or minimal submission for review.
---

Use the directory containing this file as SKILL. Resolve symlinks first. STARTER is two directories above SKILL. Run only on trusted local Swift packages because SwiftPM evaluates manifests. Use Xcode 27.3 and Swift 6.4.

## Choose the scene for each feature

When working in a development export, prefer its bundled skills and use the app’s Packages/Starter as STARTER, even if a global copy is installed. Otherwise use this checkout directly. For a take-home, check the assignment rules, build the requested behavior, verify it, and export a separate reviewer copy unless the user only wants a scaffold or working project. Keep the editable app connected to Starter.

Choose the smallest style that fits. Pass `--style` explicitly to `create`, `add-feature` or `GenerateScene`. The CLI keeps `full` as the compatibility default.

- `simple` uses a screen for static content, bindings or preferences. Settings is the example.
- `medium` uses a screen and observable view model for local state, validation or actions. Keep the model in `@State` and use `@ObservationIgnored @Injected` for services.
- `full` adds a configurator, interactor protocol and implementation, and presenter for complex loading, cancellation, pagination or mapping. Search is the example. Keep `@Injected` in the interactor.

For full scenes, name interactor methods after user or lifecycle events, such as `retryButtonTapped()` and `paginationFooterAppeared()`. Keep a distinct method for every event even when several forward to the same private operation. Views report events, interactors decide what to do, presenters update display state, and views render that state.

Replace the sample and its test together. Test one observable behavior per case. Add separate presenter tests only for meaningful formatting or state decisions.

## Create an app

Choose an UpperCamelCase Swift identifier and a new destination directory. Derive them from the request when clear. Use the supplied bundle identifier or disclose the org.example placeholder. Leave signing to the app owner.

```sh
"$SKILL/scripts/starter" create MyApp "$APP" --style simple --bundle-id org.example.MyApp
```

Read the generated AGENTS.md at the app root. Preserve local additions on subsequent edits. Open MyApp.xcworkspace. Keep the app target thin. Modules owns navigation and feature targets. The manifest references the local Starter checkout by relative path. Update that path if either directory moves independently.

New apps use typed declarations in `Modules/Package.swift`. Declare each module name once in `Module`, reference it with `.module(.myAppReports)` in dependency arrays and use `.testTarget(for: .myAppReports)` to include the tested module automatically. Add Starter products such as `.core`, `.ui` and `.networking` directly to dependency arrays.

Home displays a localized greeting. For a scaffold request, keep it. For a product request, replace the greeting and assertions with the first requested behavior. Use Example/Modules in Starter as an architectural reference. Keep domain models, branding, credentials and persistence specific to the new app.

The generated AppIcon.icon is editable in Icon Composer. Keep the three SVG layers separate when rebranding. The generator combines the original layers into LaunchMark once. When changing branding later, update LaunchMark and the light and dark LaunchBackground colors in Assets.xcassets too. Configuration/Launch.plist defines the native launch screen. Keep launch independent of SwiftUI state and avoid artificial delays.

## Extend the app

For feature UI follow [Starter feature views](../ios-starter-feature/SKILL.md). For API clients follow [stateless repositories](../ios-starter-repository/SKILL.md). For shared caching or data orchestration, follow the [service skill](../ios-starter-service/SKILL.md). Check Starter products before introducing equivalent app code.

```sh
"$SKILL/scripts/starter" add-feature "$APP" Reports --style full
```

This adds MyAppReports, its tests, a package-scoped DIContainer screen factory, a navigation link and a parallel test plan entry. Preserve the feature insertion comments in Package.swift and RootView.swift. For a custom navigation root such as Pokédex, pass --no-route to add-feature, then import the new module and wire its screen into the existing navigation where the requested interaction belongs. Verify the route. If markers are missing, inspect the existing structure and integrate manually without replacing custom code.

For another scene inside an existing feature, run the following from Starter with an absolute APP path.

```sh
swift run GenerateScene Summary --style medium --module MyAppReports --package "$APP/Modules" --dry-run --json
swift run GenerateScene Summary --style medium --module MyAppReports --package "$APP/Modules"
```

Wire its factory and route, localize visible strings in the owning target, and test the behavior. Use Starter UI components before adding app-owned components. Keep services in the owning module and resolve them through Core. Mark protocols needing mocks with `/// @mocked`. Use generated handlers and call counts. Follow the generated Swift Testing suite, sentence and spacing conventions.

## Verify

Run from Starter. Set DESTINATION to override the default iPhone 18 Pro simulator on iOS 27.3. Keep parallel tests enabled.

```sh
swift run GenerateMocks --package "$APP/Modules"
Scripts/dev lint --package "$APP/Modules"
"$APP/Scripts/verify"
```

The generated script runs the package plan, workspace Test action, Release build and a clean unsigned device archive with privacy checks. It passes LM_SKIP_METADATA_EXTRACTION=YES to cover SwiftPM test products as well as the app. For older apps without the script, run the equivalent commands from [the template](assets/verify), replacing __APP__ with the app name, __AUDIT__ with the audit executable path and __RELEASE__ with the path to Starter Scripts/verify-release. If the app adopts App Intents, remove the skip setting from the project and run verification with LM_SKIP_METADATA_EXTRACTION=NO.

Launch the Debug app on the simulator and check Home and any new routes. Report the workspace path, local dependency, verification results and remaining setup.

## Required final audit

The generators run [the Starter audit](../ios-starter-audit/SKILL.md) automatically on writes. After subsequent manual edits, refresh generated mocks and run `"$STARTER/Skills/ios-starter-audit/scripts/audit" "$APP"` before reporting completion. The generated Scripts/verify includes this check. For existing apps without that hook, run it directly. Resolve findings within scope and rerun. Keep build and test verification separate.

Use [Starter testing](../ios-starter-testing/SKILL.md) for test design, generated mocks, snapshots and focused target runs.

## Export a take-home submission

Default to the development export. It includes local Codex skill entries, AGENTS.md, templates, generators and the audit. Use --minimal only when the user requests a lean submission, an app without development tooling, or both versions. For both, create separate sibling destinations. Never remove the reusable foundation disclosure.

Choose a new sibling directory for REVIEW. Write the assignment summary, assumptions, tradeoffs and reviewer instructions in the original app README. Check that the selected app folders contain no credentials, personal files or development-only fixtures. Preserve the reusable Starter disclosure. The export includes app sources, tests, workspace, configuration, local Starter libraries and a standalone verification script. SwiftPM still resolves external dependencies online.

```sh
"$SKILL/scripts/starter" export "$APP" "$REVIEW"
"$REVIEW/Scripts/verify"
```

For a minimal copy, use `"$SKILL/scripts/starter" export "$APP" "$REVIEW" --minimal`. Run its Scripts/verify too. If the user asks for an archive, include hidden directories such as `.agents` and `Modules/.swiftpm` and preserve script permissions. Archive the pristine copy before verifying a separate extraction so build artifacts stay out of the submission.

Inspect the exported README and workspace. Report the output path and verification results. Keep custom resources or scripts outside the standard generated folders under review and include them explicitly if required. Do not send or publish the submission.
