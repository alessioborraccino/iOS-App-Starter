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
- Test formatting, conventions and mock freshness use Starter's Scripts/dev lint. Resolve stale mocks with `swift run GenerateMocks --package "$APP/Modules"` from Starter when edits are in scope.
- For review requests report findings with locations and suggested fixes. For generation, correct the source of each failure, rerun the audit and then run the applicable package plan and workspace verification. Never edit unrelated files to force a pass.

These are structural checks. Verify behavior, route reachability, DI lifetimes, visual quality and cancellation separately. A clean audit does not prove correctness.

Use [Starter testing](../ios-starter-testing/SKILL.md) for test design, generated mocks, snapshots and focused target runs.

Scene checks infer the style from the files. A screen alone needs screen tests. A screen with a view model needs view model tests. Any presenter, interactor or configurator marks a full scene and requires all five roles plus interactor tests. Keep focused presenter and screen tests wherever they add behavioral coverage.
