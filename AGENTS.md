## Working tree

Work in the current checkout. Preserve unrelated modifications. Branches and pull requests are allowed. Ask before committing, pushing or creating release tags unless the user has already authorized the action. Build and test changes before finishing.

Run the relevant package test plan from the repository root. For shared changes or a full test run, run both plans sequentially. Run Starter first and wait for it to finish before starting Pokédex. Keep parallel testing enabled within each package.

```sh
xcodebuild -scheme iOS-App-Starter-Package -testPlan Starter -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' test
(cd Example/Modules && xcodebuild -scheme PokedexModules-Package -testPlan Pokedex -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' test)
```

For focused runs, add `-only-testing:UITests` to the Starter command or `-only-testing:PokedexHomeTests` to the Pokédex command before `test`. Add new test targets to their package's plan.

For app scheme changes, also verify the default Test action with `xcodebuild -workspace Example/Pokedex.xcworkspace -scheme Pokedex -destination 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.2' test`. The workspace exposes the SwiftPM test targets to the app scheme. Declare test dependencies and fixtures only in `Example/Modules/Package.swift`. Both Pokédex schemes live in the package so they resolve the same relative target paths. Add new test targets once in `Example/Modules/Pokedex.xctestplan`.

## Developer tools

Run commands from the repository root. See [Scripts/README.md](Scripts/README.md) for setup and usage. Use `Scripts/dev format` for formatting and `Scripts/dev lint` for test conventions and mock freshness. Use `Scripts/dev test` to exercise the tooling, or append `audit`, `scene` or `app` to run a single integration suite. Keep package verification separate.

## Swift unit tests

1. Give each protocol under test its own Swift Testing `@Suite` named `<ProtocolName>Tests`. Keep that protocol’s tests together in the suite, even when they use mocks of other protocols.
2. Name every test function with a backticked, lowercase `given …, when …, then …` sentence. Describe the starting condition, the action, and the expected result. Use spaces and commas in the function name itself.
3. Always use generated mocks. Never hand-write a mock or stub. If a mock is missing, mark the protocol with `/// @mocked` and run `swift run StarterCLI generate mocks`. Extend the generator if needed. Configure behavior through generated handlers and verify interactions with call counts.
4. Leave one empty line after the opening brace of every function in test files, including helpers.
5. Keep test targets free of conditional compilation. Guard mocks in their owning modules with `#if DEBUG || TESTING`.

Run `Scripts/dev lint` before finishing test changes.

```swift
@Suite struct AppLoggerTests {
    @Test
    func `given a logger, when logging twice, then both calls should be counted`() {

        let logger = AppLoggerMock()
        logger.info("first")
        logger.info("second")
        #expect(logger.writeCallCount == 2)
    }
}
```
