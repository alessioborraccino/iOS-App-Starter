---
name: ios-starter-repository
description: Add or extend a stateless Swift API repository in an iOS App Starter app using Starter Networking, Core dependency injection and generated mocks. Use for API contracts, endpoints, DTO mapping and repository tests.
---

Resolve this file's real path. STARTER is two directories above the skill folder. APP is the consuming app's absolute root. Inspect its Modules/Package.swift and existing repositories before editing. For a working reference, read Example/Modules/Sources/PokedexCore/PokemonService/PokemonRepository.swift and Example/Modules/Sources/PokedexCore/Container+PokedexFeature.swift in Starter.

## Contract and ownership

Use the supplied API spec, sample payloads or existing client to determine the method, host, path, query, authentication, body, response and error semantics. Ask about missing contract details that affect correctness. Do not invent a production endpoint or send credentials to probe one.

Use the existing domain target, or the feature target for a private API. Add direct Core and Networking product dependencies from Starter to that target. Add Networking to its tests when importing mocks. Keep dependencies in Modules/Package.swift. Prefer internal access, using package access for cross-target contracts, model properties and DI registrations.

Keep repository construction free of requests. Pass the selected input to the detail interactor at context creation. Start requests from a lifecycle or user event and handle failures before presenting results. For a throwing constructor, retain the dependency handle and resolve it with `try` where errors can be handled.

## Generate a repository

For a fixed HTTPS GET endpoint returning one flat object or an array of flat objects, use the generator from Starter. Use the actual model name, module, URL and schema. The command below illustrates an array.

```sh
Skills/ios-starter-repository/scripts/add-repository "$APP" Item --module MyAppItems \
  --url https://api.example.com/items --list --field id:Int --field name:String --dry-run
```

Check the proposed paths and repeat without `--dry-run`. Omit `--list` for one object. Specify each decoded field explicitly in declaration order. Supported scalar types are Int, Double, String and Bool, optionally followed by `?`. Quote optional fields in the shell. Use valid Swift identifiers and match JSON keys exactly.

The script supports typed and legacy generated features with a companion test target. It edits inline dependency arrays and adds one to a typed test target when needed. It wires Starter products, generates the model, repository, DI registration and offline tests, and refreshes mocks only for the owning module. Verify the test target is included in the app plan. The dry run evaluates the trusted local manifest and writes only temporary output.

For nested responses, existing models, variable paths, query parameters, authenticated requests, writes or customized manifests, adapt [the repository template](assets/Repository.swift.in) and [the test template](assets/RepositoryTests.swift.in) directly. Do not silently drop unsupported contract details. Reuse an existing model or repository when it represents the same resource. Validate against representative sanitized payloads where available. Synthetic fixtures check the declared shape only.

- Declare the repository protocol Sendable and mark it with `/// @mocked`. Keep the remote implementation internal and inject its HTTPRepository through the initializer. Store immutable collaborators only. Pass pagination and filters per call. Keep caching, persistence, task ownership, retries across operations and observable state outside the repository.
- For paginated APIs, preserve server pagination metadata and stable IDs during mapping. Test the first page, a nonzero offset or cursor, the terminal page and a malformed item. Verify escaping of user input and repeated query keys against the actual URL. Keep localized display names separate from API identifiers.
- Inspect Sources/Networking/HTTPModels and HTTPRepository for current builders. Pass decoded values to ordinary paths and queries. Use explicit percent-encoded variants only for already encoded input or repeated keys. Use existing body encoders and request adapters.
- Decode directly when wire and domain models match. Otherwise keep DTOs private and map explicitly. Use the void overload for empty responses and sendDataRequest for raw bytes or headers. Preserve cancellation and errors. Enable retriers only when the operation can safely repeat.
- Resolve through the owning module's DI registration. Reuse an existing service for shared policy. A simple interactor can consume the repository directly.

For shared caching or data orchestration, follow the [service skill](../ios-starter-service/SKILL.md).

## Verify offline

For [paged resources](../ios-starter-feature/remote-collection.md), verify the exact page or cursor, page size and requested fields using URLComponents and generated loader handlers. Include a repeated ID across pages, a nullable field and an invalid echoed page. When following a server link, validate its origin before forwarding credentials. Preserve opaque tokens without double encoding. Use the contract's end marker even when the final page is full.

From Starter run `swift run StarterCLI generate mocks --package "$APP/Modules"`. Follow Example/Modules/Tests/PokedexCoreTests/PokemonRepositoryTests.swift. Use a fresh DIContainer and URLDataLoaderMock with dataHandler to assert the actual request and return fixture data through Starter decoding. Verify two calls reach the loader twice, malformed responses fail, and cancellation propagates. Use HTTPRepositoryMock for isolated forwarding tests and the generated domain mock in consumer tests. Check call counts. Never handwrite mocks or use live network tests.

Keep tests in a Swift Testing @Suite named after the protocol with a Tests suffix. Use backticked lowercase given/when/then sentences with spaces and commas and a blank line after each function opens. Run `Scripts/dev lint --package "$APP/Modules"` from Starter and `"$APP/Scripts/verify"` for generated apps. For older apps use the package test plan and workspace scheme described in ../ios-app-starter/SKILL.md.

## Required final audit

The generators run [the Starter audit](../ios-starter-audit/SKILL.md) automatically on writes. After subsequent manual edits, refresh generated mocks and run `"$STARTER/Skills/ios-starter-audit/scripts/audit" "$APP"` before reporting completion. The generated Scripts/verify includes this check. For existing apps without that hook, run it directly. Resolve findings within scope and rerun. Keep build and test verification separate.

Use [Starter testing](../ios-starter-testing/SKILL.md) for test design, generated mocks, snapshots and focused target runs.
