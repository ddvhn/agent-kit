---
name: testing-flutter-apps
description: "Write, run, and debug Flutter tests: owning suite, scripts, coverage gate, offline chaos, old app versions, live smoke. Use when adding tests, running suites, or changing test infrastructure."
---

# Testing

Policy: the stack `testing` rule (which suite owns which behavior, doubles, coverage). Use cases: `testing-use-cases`; screens, blocs, and goldens: `writing-widget-tests`; the app without a backend: `mocking-backend-for-tests`; Patrol how-to: `writing-patrol-tests`; first-time Patrol setup: `setting-up-patrol`; database round-trips: `persisting-with-isar` → Tests. Suites, harness names, and the project's unit / integration split: `CLAUDE.md` → Project facts and the repository's `.claude/rules/`.

Once a suite exists for a unit, further changes require tests. Automated tests never call a real backend.

## Authoring (test first)

1. Read the target and neighboring tests before designing cases.
2. Pick the suite by the layer that owns the behavior (`testing` rule → Where each behavior is tested): use cases and domain logic in domain unit tests with mocked repositories; stores and repositories as round-trips against a real test database with the API client mocked; screens and their blocs as widget and golden tests; flows across screens in Patrol.
3. Build a state machine from the implementation's branches (widget → bloc → use case → repository → client / DB), not the schema alone. One test per transition; cover empty / error / auth edges and bounds.
4. Write the tests first and run them: each fails, and for the right reason (a missing behavior, not a compile error or a broken stub). A bug fix starts with a test that reproduces the bug.
5. Implement the minimum to pass; refactor with the tests green.
6. Seed only what the case needs (DTO builders, test database, API-client stubs). Assert observable behavior, not private state.
7. Run the narrowest command below, then `flutter analyze` if production code changed.

Prefer the fewest tests that still fail if the logic breaks. No tests beside production files under `lib/`; integration tests keep their own fixtures and mocks and do not import another package's `test/` helpers.

## Commands

- Everything before a push: `scripts/test.sh unit` — format, analyze, layer check, generated code up to date, unit, widget, and golden tests per package with coverage, then the coverage gate (`tool/check_coverage.dart` over `coverage-exclusions.txt`). The pre-push hook runs it.
- One file while working: `flutter test test/path/foo_test.dart` in the package directory; `dart test` in the pure-Dart `domain` and `utils` packages.
- Goldens: `flutter test --update-goldens test/path/foo_page_test.dart`, then look at every changed image.
- Patrol: `scripts/test.sh e2e [patrol args]` on a booted device (`writing-patrol-tests` → Running).
- Live smoke: `scripts/test.sh live` (below), never from a hook or another target.
- Offline chaos with a few hundred seeds: by hand at the feature audit and before a release (Offline chaos below), never from a hook.
- Coverage of one package: `flutter test --coverage` in the package, then `dart run tool/check_coverage.dart modules/<package>` from the root.

## Live smoke

A short manual suite proving the real providers are configured and wired together; the only place a test may call a paid or metered service (`testing` rule → Rules).

- **When:** before a production release; after a provider, key, region, or bundle id change; once for a new environment. Never on a schedule or in a hook.
- **Where:** a real device, the staging flavor, staging keys with provider-side spend limits.
- **What:** one cheap call per provider along the main loop the project lists (sign in with a real one-time code to a team test number, one real push to the test device, one upload to object storage, one AI call on a tiny image, sign out).
- **Cost cap:** the script counts calls and stops at its budget (the project sets it, a handful per provider); `scripts/test.sh live` asks for confirmation before it starts.
- **Record:** the result and the call count go into the release PR or release notes.


## Coverage and edge cases

- Cases come from the implementation's state machine (widget → bloc → use case → repository → store): each branch, each repository outcome (value, empty, each exception), each cache policy, each conversion edge.
- The recommended gate: 100% line coverage of handwritten code per package, from `flutter test --coverage` over unit, widget, and golden tests; coverage never drops in a change. The project states its gate in Verification.
- **Closed exclusion list** in one `coverage-exclusions.txt`, changed only with a reason in the PR: generated code (`*.g.dart`, generated API client and models, localization, routes), `lib/main*.dart` wiring, and thin SDK adapters whose fakes are tested instead (their mapping and error handling stay covered). No `// coverage:ignore` elsewhere.
- Each test file walks the edge checklist that applies: empty / one / many; zero, negative, maximum, maximum + 1; null, missing, unknown enum values; Unicode and very long text in every locale; time boundaries (−1 s / exactly / +1 s, midnight, DST days, another time zone); network lost mid-upload; repeated taps and retries.
- Table-driven tests over the cross product of inputs that matter; property-based tests for invariants (ordering is total and stable, the queue sends each item once and in order; time shown or grouped in a named zone stays right across DST days and a device zone change: the owning entity's day boundaries and wall times come from its IANA zone, never the device's). A property test without a package is a loop over `Random(seed)` that prints the seed; a failing seed becomes an example test.
- A test that fails without a code change is a defect whose cause is fixed at once; never skip, quarantine, or rerun a test to get green.

## Offline-first cases

Where the app queues actions (`architecture` rule → Offline and sync): a retry with the same idempotency key creates one item; a restart and an app update keep the queue; a full session offline then network sends every item once and in order; another user never sends the queue; a refusal rolls back, a network error retries; online-only actions are never queued; an expired cursor reloads the bundle; nothing optimistic shows a server verdict.

## Offline chaos

Where the app queues actions (`queueing-offline-actions`), a chaos suite in `data/test/` proves the queue under a hostile network and clock. It complements the requirement tests there; it never replaces them.

- **Harness:** the real queue, repositories, and a real database in a temp folder; the API client over a chaos HTTP adapter (a wrapper of the stub HTTP session) in front of an in-memory server double that applies writes by idempotency key and keeps what it applied; a steppable clock with separate wall and monotonic time; fake connectivity.
- **Faults**, scheduled from a seeded `Random`: the request dropped before the server; the response lost after the server applied it (the case that creates duplicates); a timeout; `5xx` and `429` with `Retry-After`; the same request delivered twice; an upload cut mid-file; connectivity flapping during a flush; the app killed mid-flush (close and reopen the database and the queue between steps).
- **Clock skew:** the device clock hours or days off, jumping back and forward during an offline session, a time zone change, and a DST change while offline; the monotonic clock and the server-time anchor keep running.
- **After the network heals and the queue drains, assert:** every user action applied on the server exactly once; per-entity order kept; nothing stuck (the queue is empty or holds only refused items, shown to the user); local rows equal the server's copies; no optimistic state shown as a verdict; the recorded monotonic and anchor values ignore device clock jumps; retries stayed within the backoff cap.
- **Run:** the seed count comes from a define (`--dart-define=CHAOS_SEEDS=<n>`, default a small fixed set that keeps the unit suite within its time budget, no sleeps); at the feature audit and before a release the same tests run by hand with a few hundred (`cd modules/data && flutter test --dart-define=CHAOS_SEEDS=300 test/queue/chaos/`), never from a hook; the seed of a failure is printed and becomes an example test before the fix. Real airplane mode and process death stay in Patrol on devices.

## Old app versions

Released builds stay installed, so each backend change is checked against every release from the project's minimum supported version on (`testing-backends` → Old clients against the new server says how it is raised). The server side (contract diff, replay of old requests): `testing-backends` → Old clients against the new server. The client side:

- **Fixture replay:** in a worktree of each supported release tag (`git worktree add ../app-<version> <tag>`, tags from `releasing-flutter-apps`), copy in the new contract's response fixtures and a parse-only test kept in the current branch (it decodes each fixture with the generated client's deserializer by response schema name, so it names no model class and compiles against the tag's generated code), then run it: the generated decoding never throws, unknown enum values map to the generated unknown value, additive fields are ignored. The tag's hand-written `toDomain` mapping is covered by its Patrol flows against the new backend (next item). The tag's own mapping tests are not reused: they assert the values of its own fixtures. Run it on every contract PR the client follows.
- **Old build against the new backend:** the tag's main Patrol flows in their backend mode (not the mock app), on web when the app ships web and on an Android emulator otherwise, with the tag's dev configuration pointed at the new backend's local environment and signed in through its fake sign-in provider, at the backend feature's integration pass and before a backend release. A failure blocks the backend change, not the old app.
- **Handover at each store release:** the client exports the contract it was generated from and its request list, recorded by a capture interceptor that only the dev build of the backend-mode Patrol flows turns on: one JSON line per request in flow order (method, path, headers, body), with tokens dropped and every id from an earlier response written as a named placeholder (`{{fooId}}`, with the response field it came from) and adds them in a PR to the backend repository's folder for that version (`testing-backends` → Old clients against the new server), which replays them.
- A failure is fixed on the server (additive contract) or by raising the minimum supported version, a decision for the user; never by editing the released app.

## Checklist

- Tests written first and seen failing for the right reason.
- No real backend; paid providers mocked; the network is blocked in the Flutter packages' tests (`flutter_test_config.dart`).
- Every new screen state has its widget test and golden; coverage gate green.
- New API-client methods stubbed in every integration test that reaches them.
- Targeted command passes; failures reported exactly.

## Gotchas

- A transition test that waits "eventually" hides a stuck state: assert the state is reached within a bound, and start from the real intermediate state the app passes through, not a shortcut.
- Restarting a local Auth emulator invalidates every running app's session: re-sign the apps (simulators, devices) before reading their failures as bugs.
- `google_fonts` loads weights at runtime; a weight that lands between layout and paint trips text-size asserts in widget, golden, and Patrol tests. Bundle the fonts for tests or preload them in the harness.
