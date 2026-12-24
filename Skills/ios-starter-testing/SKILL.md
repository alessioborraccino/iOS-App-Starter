---
name: ios-starter-testing
description: Write, extend and run Swift Testing suites for iOS App Starter features, repositories, services and views. Use generated mocks, deterministic concurrency checks, Starter UITesting snapshots and focused package test plans.
---

Resolve this file's real path. STARTER is two directories above the skill folder. APP is the trusted app root containing Modules. Read its AGENTS.md, the implementation, the owning test target and existing generated mocks. Use the existing scene, service or repository generator when creating a new production component. Extend its suites with behavior specific to the feature.

## Decide what to test

Choose observable outcomes and interactions. For a regression, reproduce the failure with a focused test first when feasible.

- Interactors own actions and cancellation. Drive events and assert state changes, stale response handling and calls to generated service mocks. Test presenters with real view models. Test configurators and screens for independent contexts and stable identity.
- Repositories own requests and decoding. Use a fresh DIContainer with URLDataLoaderMock and fixture bytes to check the actual request and decoding. Exercise failures and repeated calls. See [the repository template](../ios-starter-repository/assets/RepositoryTests.swift.in).
- Services own policy. Use generated repository handlers for success, failure and cancellation. Check request counts, invalidation, retry after failure and simultaneous callers. See [the service template](../ios-starter-service/assets/ServiceTests.swift.in).
- Use explicit signals or continuations for ordering. Await work to completion. Avoid sleeps, live network calls, shared mutable fixtures and order-dependent assertions. Create per-test temporary storage and clean it up. Use a fresh DIContainer when possible. For overrides of DIContainer.shared use FactoryTesting's container trait as in Example/Modules/Tests/PokedexSettingsTests/PokemonSettingsScreenTests.swift.

## Write the suite

Replace generated examples with observable behavior. For simple screens, check layout or a user-visible state. For medium scenes, exercise meaningful state transitions on the view model. For full scenes, exercise events through the interactor protocol and assert the resulting display state. Add focused presenter tests for actual presentation decisions. Avoid tests that only assign a value and read it back.

Give each protocol one Swift Testing @Suite named after the protocol with a Tests suffix. Keep tests with the subject. Use backticked lowercase given/when/then sentences, spaces and commas. Leave one blank line after every function opens, including helpers. Use #require for prerequisites and #expect for outcomes. Isolate UI work on MainActor.

Use only generated mocks. Mark missing protocols with `/// @mocked` in the owning production module. Run the following from the app root with STARTER and APP set. Extend the generator for unsupported signatures. Keep generated mocks behind `#if DEBUG || TESTING` and conditional compilation out of tests.

```sh
swift run --package-path "$STARTER" GenerateMocks --package "$APP/Modules"
```

For example, adapt the following test to an existing generated Item service suite.

```swift
@Test
func `given a cached list, when fetching again, then the repository is called once`() async throws {

    let repository = ItemRepositoryMock()
    repository.fetchHandler = { [] }
    let service = DefaultItemService(repository: repository)
    _ = try await service.fetch()
    let items = try await service.fetch()
    #expect(items.isEmpty)
    #expect(repository.fetchCallCount == 1)
}
```

## SwiftUI appearance

For visual contracts use Starter's UITesting product only in the test target. Declare dependencies, fixtures and any __Snapshots__ exclusion in Modules/Package.swift. Use measuredSize(of:) for layout assertions or mount and render for hosting updates. On MainActor, assertAppearance checks light and dark. Use configuration .screen for full screens, the default .component for components, and usesAccessibilitySize: true for large text. Supply distinct names for states in the same file. Pin locale, fixtures and simulator. Inspect new references or diffs before accepting them. Never replace a failing reference solely to pass a test.

## Run and verify

Declare new targets in Modules/Package.swift and register each once in the package test plan with parallel testing enabled. From Starter, run the focused helper with the actual test target. It validates plan membership and runs the audit, including test lint and mock freshness, before xcodebuild.

```sh
Skills/ios-starter-testing/scripts/test-target "$APP" MyAppHomeTests
```

Set DESTINATION for another installed simulator. Set LM_SKIP_METADATA_EXTRACTION=NO when testing App Intents. Confirm the expected suites actually ran. For generated apps run `"$APP/Scripts/verify"` for final package tests, workspace tests and Release build. For older apps use the workspace commands in the app skill. For Starter itself follow the root AGENTS.md and run `Scripts/dev lint`. Report test counts, failures and any unverified behavior.
