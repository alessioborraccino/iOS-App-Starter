# Developer commands

Run these commands from the repository root with Xcode 27.3.

| Command | Purpose |
| --- | --- |
| `Scripts/dev install-skills` | [Install Starter and available Xcode skills](../README.md#installing-skills-for-new-apps) with `--codex` (default), `--claude` or `--dir path`. |
| `Scripts/dev format` | Format Starter sources, tests and tools, fix test spacing and regenerate mocks. Pass file paths to limit Swift formatting. |
| `Scripts/dev lint` | Check Swift naming, test formatting, test conventions and mock freshness. Use `--package <path>` for one package. |
| `Scripts/dev templates` | Link the Scene and Detail Scene Xcode templates and their matching test templates. |
| `Scripts/dev test` | Run all tooling integration tests. Append `skills`, `naming`, `audit`, `scene` or `app` for one suite. |
| `swift run StarterCLI export APP_PATH OUTPUT [--submission]` | Create a development copy by default. Add `--submission` to omit development tools and remove generator instructions. Verify either copy with `OUTPUT/Scripts/verify`. |
| `swift run StarterCLI lint [--package PATH]` | Run the same checks as `Scripts/dev lint`. |
| `swift run StarterCLI lint tests [--fix] DIRECTORY` | Check test conventions and optionally fix spacing. |
| `swift run StarterCLI lint names DIRECTORY` | Check naming conventions. |
| `swift run StarterCLI generate mocks` | Regenerate mocks for Starter and Pokédex. |
| `swift run StarterCLI generate scene` | [Generate a scene](../README.md#creating-a-swiftui-scene) with simple, medium, full or detail style. |

Run `Scripts/dev test naming` to exercise the SwiftSyntax naming rules. The default lint command checks Starter, Pokédex, templates, tools and tests. Package mode checks that package’s Sources and Tests.

Name Boolean values as predicates (`isWide`, `hasItems`, `loadFailed`), collections with plural nouns (`bookmarks`, `summariesByID`), and types with singular nouns. Preserve acronyms in `fileURL` and `selectedIDs`. Test suites, coding keys and dictionaries representing a single HTTP body or query follow their domain conventions. The checks use syntax and common English suffixes. They cannot resolve arbitrary inferred types or distinguish every plural.

See the [verification guide](../README.md#verification) for the package test plans.

## Where to make changes

The tooling uses the Bash and Swift supplied with macOS and Xcode. Bash runs commands and manages temporary directories. Swift handles structured data, validation and file changes. The executable scripts under `Skills/*/scripts` resolve the checkout and forward arguments to [StarterCLI](../Tools/StarterCLI/main.swift). Run `swift run StarterCLI --help` to see the commands.

| Change | Start here |
| --- | --- |
| Create a workspace or change its launch assets | [Workspace.swift](../Tools/StarterCLI/Workspace.swift) and [app templates](../Skills/ios-app-starter/assets) |
| Add a feature or change scene wiring | [Feature.swift](../Tools/StarterCLI/Feature.swift) and [SceneGenerator.swift](../Tools/StarterCLI/SceneGenerator.swift) |
| Generate a repository or service | [Domain.swift](../Tools/StarterCLI/Domain.swift) stages files. [DomainSchema.swift](../Tools/StarterCLI/DomainSchema.swift) validates fields and prepares template values. |
| Add an audit rule | [Audit.swift](../Tools/StarterCLI/Audit.swift) checks project files. [SourceAudit.swift](../Tools/StarterCLI/SourceAudit.swift) checks facts from [SourceInspector.swift](../Tools/StarterCLI/SourceInspector.swift). |
| Change what an export contains | [Submission.swift](../Tools/StarterCLI/Submission.swift) and [verification template](../Skills/ios-app-starter/assets/verify) |
| Check archived privacy declarations | [VerifyPrivacy.swift](VerifyPrivacy.swift) runs directly with Swift so submissions can verify themselves without building the CLI. |

Generators stage changes beside the app package so relative dependencies keep resolving. [Support.swift](../Tools/StarterCLI/Support.swift) publishes the affected paths and restores them if the audit fails. [PackageGraph.swift](../Tools/StarterCLI/PackageGraph.swift) decodes SwiftPM targets and test plans.

Run `Scripts/dev test audit` after changing rules or rollback. Run `Scripts/dev test app` after changing generation or export. It builds a sample app, moves a development export, extends it with its bundled tools and verifies a submission. These are host-side checks. The two simulator test plans cover the libraries and Pokédex.

To refresh the example's search labels, run `swift Example/Scripts/UpdatePokemonNames.swift /path/to/data/v2/csv` with the PokéAPI CSV directory. This replaces `Names.json` and `TypeNames.json` in `PokedexCore/PokemonService/Resources`. Review both diffs.

# Formatting and Git hooks

Run `git config --local core.hooksPath .githooks` once per trusted clone. Hooks require a full Xcode installation.

- Before commit, the hook formats staged Swift files with Xcode's `swift format`, refreshes generated mocks, and runs test lint checks against a temporary copy of the index. If a file needs changes and also contains unstaged edits, the commit stops so you can stage only the intended changes.
- SwiftPM builds the tools inside the temporary snapshot. The hook removes the snapshot and its build products on exit, so later commits may rebuild SwiftSyntax.
- After checkout or branch switch, the hook runs the checked-out branch's generator. Only enable these hooks in trusted repositories. Generated files may change when a branch contains stale mocks.

# Generating mocks

From the package root, run `swift run StarterCLI generate mocks`, or run the **StarterCLI** scheme on **My Mac** with the arguments `generate mocks`. SwiftPM provides SwiftParser and SwiftSyntax for StarterCLI on macOS. The first run may compile these dependencies. Set `DEVELOPER_DIR` to choose a specific Xcode.

Add a standalone marker directly above a top-level protocol in a Swift file under `Sources/<Target>/` or `Example/Modules/Sources/<Target>/`.

```swift
/// @mocked
public protocol RemoteLogger: Sendable {
    func logToBackend(_ message: String, with level: Logging.Logger.Level)
}
```

Regenerate each target's `Sources/<Target>/Mocks.generated.swift`. Run `swift run StarterCLI generate mocks --check` in CI to fail on stale output without writing files. Removing the last marker deletes that target's generated file on the next generation.

```swift
let mock = RemoteLoggerMock()
mock.logToBackend("Saved", with: .info)
#expect(mock.logToBackendCallCount == 1)
```

Mocks live in their original modules behind `#if DEBUG || TESTING`. Debug tests work out of the box. For Release tests, pass `ENABLE_TESTABILITY=YES 'SWIFT_ACTIVE_COMPILATION_CONDITIONS=$(inherited) TESTING'` to xcodebuild. Ordinary Release builds exclude mocks.

Each method or getter has a handler and call count. Setters have separate names such as `stringSetHandler` and `stringSetCallCount`. Setters do not store values. Overloads append argument labels, using the local name for an unlabeled argument.

Configure non-Void handlers before use, including optional results. Missing handlers for those calls trigger a precondition failure. Void methods and setters count calls even without a handler. Calls that throw also count.

Each mock is Sendable. Each call increments its counter and snapshots its handler under one lock, then releases the lock before invoking the handler. Concurrent invocations may overlap. Use concurrency-safe captured state and weak captures when referencing the mock from its own handler. No argument history is retained.

The generator supports this package's instance methods, properties, async and throwing requirements, MainActor isolation and conditional members. Generic support covers the typed notification signatures below and the throwing Decodable metatype pattern in HTTPRepository. A mismatched response throws DecodingError. Keep protocol declarations at file scope outside conditional blocks. Simple associated types with conformance constraints become generic mock parameters. Associated type defaults and where clauses, arbitrary generic signatures, inherited application protocols, and overloads that differ only by type are unsupported.

## Typed notifications

Each generated `AppNotificationCenterMock` uses its own private Foundation notification center. Posting, registering and removing observers work without configuration. These calls never use the default center unless a test explicitly routes them there.

```swift
let mock = AppNotificationCenterMock()
mock.setPostAsyncMessageHandler(for: DraftSaved.self) { message in
    #expect(message.revision == 7)
}
mock.post(DraftSaved(revision: 7))
#expect(mock.postAsyncMessageCallCount == 1)
mock.setPostAsyncMessageHandler(for: DraftSaved.self, handler: nil)
```

A handler replaces forwarding for one concrete message type and overload. Pass nil to restore forwarding. Call counts include all message types for that overload. Main-actor posts preserve actor isolation. Subject-specific posting uses the `WithSubject` suffix.

Registration handlers receive the optional subject, message type and escaping observer. When forwarding registration to another center, also route `removeObserverHandler` to that center so it can remove its tokens.

## Release verification

Run `Scripts/verify` on a macOS runner from a clean Starter checkout. The default destination is iPhone 18 Pro on iOS 27.3. Set `DESTINATION` to select another installed simulator. Tests run with parallel testing enabled. Each package plan, the optional DI sanitizer run (`RUN_TSAN=1`) and the device archive use separate temporary build directories.

For the example alone, run the following command from the repository root.

```sh
(cd Example && ../Scripts/verify-release Pokedex UserDefaults=CA92.1)
```

Generated apps run the same archive check from their own `Scripts/verify`. The app manifest starts with an empty list of required-reason APIs. Starter supplies separate Core and UI manifests. Add app-specific declarations as features change. To enforce a declaration, append a category and reason such as `UserDefaults=CA92.1` to the generated release command. The check compares the archived manifest with the source, validates the requested reasons and verifies both package manifests. Temporary archives are unsigned and removed after verification.
