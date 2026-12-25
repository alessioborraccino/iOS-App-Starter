---
name: ios-starter-audit
description: Audit a trusted iOS App Starter app or the Pokédex example after generation or manual edits. Check SwiftPM wiring, Clean Swift scenes, repositories, DI, shared UI, mocks, test plans and schemes with repeatable diagnostics.
---

Resolve this file's real path. SKILL is its directory and APP is the directory containing the app workspace and Modules. Use the Starter checkout referenced by the app. SwiftPM evaluates the manifest, so run this only on trusted local code with Xcode selected.

```sh
"$SKILL/scripts/audit" "$APP"
"$SKILL/scripts/audit" "$APP" --json
```

Choose one output format. Exit zero means no findings. JSON includes passed, counts and findings sorted by path, line, rule and message. A line of zero denotes a file or project check. Invalid inputs and failed tooling are failures. The command does not fix files, regenerate mocks, build the app or run the simulator.

## Interpret results

- The audit expects the Starter workspace layout, one local Starter dependency, standard targets in Modules and package-relative shared test plans. Check direct imports, target ownership, plan membership, enabled parallel tests and default scheme references.
- SwiftSyntax checks scene declarations and nonempty test suites, repository protocol tests and DI registrations, mutable remote repository properties, direct transport use, screen dependencies, conditional test compilation and handwritten mock names. Component duplication means the same view name as a public Starter component. Equivalent behavior under different names requires review.
- For domain protocols ending in Service, the [service convention](../ios-starter-service/SKILL.md) requires Sendable, an actor with an injected same-module repository, a cached DIContainer registration, a generated mock and a nonempty service test suite. These checks recognize the template's direct syntax. Runtime cache behavior requires tests.
- Test formatting, conventions and mock freshness use Starter's Scripts/dev lint. Resolve stale mocks with `swift run StarterCLI generate mocks --package "$APP/Modules"` from Starter when edits are in scope.
- For review requests report findings with locations and suggested fixes. For generation, correct the source of each failure, rerun the audit and then run the applicable package plan and workspace verification. Never edit unrelated files to force a pass.

Repository and service protocols require explicit Sendable conformance and a generated mock in the owning target. The audit rejects direct injection into a scene view model with a matching interactor file. Medium view models can inject dependencies. Verify that observable models mark those properties with `@ObservationIgnored`.

## Review behavior after structural checks

For [remote collections](../ios-starter-feature/remote-collection.md), trace the actual next cursor through failure and retry. Inspect lifecycle tasks for replayed actions, writes followed by failed reads, and tests reading the original context. Confirm that saved items remain reachable when the first request fails. Verify accessibility actions in the running app.

For [selection and persistence](../ios-starter-feature/selection.md), compare the list, progress total, route, detail and storage keys. Flag duplicated catalogs, positional IDs, fallback branches showing another item's content and stale sample labels. Check that tests reach the actual selection handler. Report missing behavioral coverage even when every structural check passes.

Trace a real route from navigation to the dependency and back to the rendered state. Check for sample IDs, placeholder actions and assertions that exercise only the scaffold. Review target dependencies for feature-to-feature coupling. Verify cache lifetimes, cancellation, stale responses, pagination retry and failed writes using the [testing checklist](../ios-starter-testing/SKILL.md#exercise-cross-feature-behavior) where applicable.

Check localized strings in the owning bundle, VoiceOver controls, large text, light and dark appearance, compact and expanded navigation, and back behavior. Review required-reason APIs against the privacy manifest. Report which checks ran, evidence and remaining gaps. A clean structural audit does not prove these behaviors.

Use [Starter testing](../ios-starter-testing/SKILL.md) for test design, generated mocks, snapshots and focused target runs.

Review context ownership separately. Check that full screens retain their own context and detail screens receive the existing navigation selection. Verify that app startup runs once, initializers do no presentation or I/O, and throwing storage failures have a visible state.

Scene checks infer the style from the files. A screen alone needs screen tests. A screen with a view model needs view model tests. Medium scenes may include a configurator. The audit checks its declaration when present. A presenter, an interactor or a configurator without a view model triggers full or detail scene checks for all five roles and interactor tests. Keep focused presenter and screen tests wherever they add behavioral coverage.
