# Remote collection with offline saves

Use this workflow for a paginated catalog with an independently accessible saved collection. Apply the parts that match the product. A local list filter can work without a separate service. Shared queries, enrichment and cache policy belong in the service layer.

## Define the boundaries first

1. Capture the documented request and a sanitized response. Specify the item ID, nullable fields, cursor type and end condition. Keep wire keys in CodingKeys or private DTOs. Map to Sendable value snapshots. Avoid an unkeyed cached fetch for a changing page request.
2. Keep the next cursor and in-flight work in the interactor. Let the presenter translate loading, failure and results into display state. Do not infer the cursor from visible rows. Duplicate removal, filtering and local deletions can change that count.
3. Keep the saved list available during remote failures. Persist enough display data to render it without a request. Share a cached container and a single writer when several features can edit it. Scope stores to the correct account.

## Exercise a page transition

| Event | Expected behavior |
| --- | --- |
| Appear or return from detail | Load once when needed. Preserve rows, scroll position and cursor on return. |
| Load more twice while pending | One request for the current cursor. Keep existing rows accessible. |
| Page fails | Keep rows and the same cursor. Show a distinct retry action for that page. |
| Page succeeds | Validate the returned page when echoed. Merge by stable ID in order, then adopt the server's next cursor. |
| Repeated or cyclic cursor | Stop automatic loading and surface a recoverable protocol error. |
| Query changes or refresh supersedes a request | Cancel obsolete work. Only the current request may mutate rows, cursor, error or loading state, including in cleanup. |
| Terminal page | Remove the pagination trigger. A valid empty first page gets an empty state. |

Use a lifecycle task for initial work. Dispatch explicit retry and pagination events directly. SwiftUI can restart a task when a view reappears. A retained counter in `.task(id:)` can therefore replay the last button action. For automatic pagination, guard against repeated appearances and provide an accessible action if scrolling is the only trigger.

## Commit and recover

Resolve the throwing dependency at a boundary that can present storage failure. Use a unique domain ID in SwiftData. Fetch the record by ID, perform the transaction and publish the resulting snapshot only after success. A successful commit followed by a failed read needs a reload. Repeating a toggle could reverse the committed change. Keep storage, initial load and pagination errors independent.

For an in-memory test, write through the production library, then fetch with a new `ModelContext(container)`. Constructing another library around the same `mainContext` can observe unsaved objects. For durability, reopen an isolated on-disk store or terminate and relaunch the same installed app without clearing data. Check both save and removal. Verify a failed write preserves the last confirmed state.

## Inspect the running app

- At standard and accessibility text sizes, verify wrapping, vertical growth, reachable controls and the last row. Use a long title and a missing subtitle. Use a fixed-width hosting test for layout regressions.
- Inspect the accessibility tree. Distinguish each row's action with a localized item-specific label, such as `Text("Save \(title)", bundle: .module)`. Expose the changed action or state immediately after saving. Keep the action independently reachable when grouping descriptive content. Hide redundant decorative images.
- Activate save, switch to saved items, relaunch, remove and switch back. Inspect selected state, empty state and retry controls after each transition. Keep the same installed app and simulator for persistence checks.
- Verify the resulting value and filtered rows after operating a switch. A runtime snapshot may expose both a labeled row and a nested switch. A successful simulated tap on the row can leave the switch unchanged. Inspect the actual control and check VoiceOver focus before treating nested nodes as duplicate spoken elements.
- Report automated layout tests, accessibility tree inspection and manual VoiceOver checks separately. A measured height or a visible label cannot prove reading order, spoken announcements, focus movement or gesture usability.

Run the app's verification script and confirm that the relevant suites ran. Record failures and skipped checks separately from the structural audit.
