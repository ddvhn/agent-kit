---
name: testing-backends
description: "Stack-independent backend test design (edge cases, census, races, API fuzzing, migrations on data, old clients, load). Use when planning backend tests or a test policy; Go how-to: testing-go-backends."
---

# Testing backends

Policy: the `backend-testing` rule. Stack how-to: Go `testing-go-backends`; Firebase `testing-cloud-functions`. The project's gate, review zones, and stage: `CLAUDE.md`.

## Edge-case checklist

Each test file goes through it and covers what applies to the code under test:

- empty, one, many;
- zero, negative, maximum, maximum + 1 (amounts up to integer limits, list sizes, string lengths, file counts);
- missing, null, unknown enum values;
- Unicode: non-Latin scripts, diacritics, emoji, very long text;
- time: deadline − 1 s / exactly / + 1 s, midnight, DST days in a zone with DST and a zone without, month and year end, leap day, a client in another zone;
- repeated and concurrent calls, retries after timeouts;
- permissions: role × own / foreign scope × own / foreign tenant × active / dismissed.

Adversarial cases first, the happy path last; each test named after the rule it protects (requirement id when there is one).

## Techniques

- **Table-driven** over the cross product of the inputs that matter (status × actor × timer state).
- **Property-based** for invariants: balance = sum of entries, every non-terminal state reaches a terminal one, ordering is total and stable, encode ∘ decode = identity.
- **Property-based for time**: generate the zone (one with DST, one without, a half-hour offset, a southern-hemisphere one), the date (DST change days weighted in), and the local wall time, then assert: a local schedule lands on its wall time on every day, and a wall time in a spring-forward gap or a fall-back overlap resolves by the project's one written policy (for example: the gap moves forward, the overlap takes its first occurrence); "next day" keeps the wall time (not + 24 h); a deadline is never before its start; ordering by local wall time equals ordering by instant within one zone, outside fall-back overlaps; UTC → local wall time → UTC is identity outside overlaps (in one it returns the policy's occurrence). The policy is resolved by the code under test, never left to the date library's default for a nonexistent or ambiguous wall time. A failing seed becomes an example test.
- **Fuzzing** for every handwritten parser and decoder the contract validation does not cover (cursors, signed payloads, money, ids, instants).
- **Mutation testing** on changed logic once its coverage is full (money, state machines, and time first); a surviving mutant is a missing test or a recorded equivalent (`running-mutation-tests`).

## Contract and census

- The API test harness validates every response against the contract with a copy of the spec whose response objects forbid extra properties, so hidden fields stay hidden.
- Contract fixtures (`designing-api-contracts`, step 7): every fixture validates against its operation's response schema, and every operation the contract marks as client-facing has them.
- One test per declared error code, provoked through real prior calls for state-based codes; `501` for drafts; a test fails when a stable operation has no handler.
- Route census: walk the router or the spec; each operation needs a policy and an entry in the RBAC table (allowed role + own scope succeeds; foreign scope, foreign tenant, insufficient role, dismissed member refused).
- Cross-tenant census (multi-tenant products): tenants A and B; every read, list, delta, export, and signed link with B's ids as A → `404`. Under the application role: no tenant context → no rows; A's context → no B rows; a reference to B's row fails the composite key; append-only tables refuse `UPDATE` / `DELETE`.

## Schema-driven API fuzzing

Hostile and malformed requests generated from the contract find what hand-picked cases miss. A schema fuzzer (Schemathesis by default: `schemathesis run <contract> --url <base> --checks all --max-examples <n> --seed <s>`, flags per `--help` of the pinned version) runs against the local environment with every provider faked, never against shared or production hosts.

- Inputs: valid requests from the schema, values at and past every `maxLength`, `minimum`, `maximum`, `maxItems`, and `pattern`, wrong types, missing required fields, unknown fields, broken JSON, huge and empty bodies, unexpected content types and headers; stateful sequences linked through the contract's ids.
- Every operation runs as a signed-in member of tenant A; a second pass sends A's token with tenant B's ids, and a third sends none.
- Fails on (the last three are custom checks registered through the tool's hooks or config, with B's ids passed as parameter overrides from a seeded fixture): any `5xx`; a response that does not validate against the contract (status, shape, extra fields); an error outside the one error shape or without a stable code; schema-violating input that is not refused with the typed validation error; a body echoing internals (stack traces, SQL, file paths, driver messages, another tenant's ids or data); B's ids answered with anything but `404`; a write that succeeded without its required header (idempotency key, acting tenant).
- When: on every PR that changes the contract or request handling (the changed operations), and at the feature audit (all operations), with a bounded example count; a pinned seed reproduces a failure. Never in a git hook. Each finding becomes a regression test in the owning API suite before it is fixed.

## Migrations on realistic data

Migrations are forward-only; rolling back means running the previous release's code on the upgraded schema (`backend-data` rule → Migrations). A test and a script prove both directions keep the data:

1. **Seed realistic data** under the previous schema from a seed written for that schema version and never changed afterwards (synthetic, never a production copy): several tenants at the project's load profile scaled down, every enum value, nulls in every nullable column, maximum lengths, Unicode, soft-deleted and archived rows, append-only history, rows created by every earlier expand step.
2. **Snapshot** per table: row counts and a checksum of each column the migration must not change.
3. **Migrate.**
4. **Assert no loss**: counts and checksums match; backfilled columns hold the expected values for every seeded case; constraints validate.
5. **Run the previous code** (the last released tag) against the upgraded schema (a script, not a test): its API smoke passes, and a scenario for the touched tables passes against it. The scenario is written in the new branch as HTTP calls that use only operations in the tag's contract (the tag rarely has one, and its own repository and API suites build a database from its old migrations, so they prove nothing here); the rows it writes read back in the new code.

Steps 1–4 are a test; the script runs the same seed, times the migration and records the locks it takes on the largest table (never inside a test, which never reads the wall clock), then runs step 5. Both run on every PR with a migration that touches an existing table; the time, locks, and previous-code result go into the PR's Load section.

## Old clients against the new server

Released apps stay installed for months, so the server keeps every client version it still supports working.

- The project names its minimum supported version of each client; raising it is a user decision and happens only once the release that replaces it is live (`running-backend-operations` → Deploy checklist).
- The backend repository keeps, in one folder per supported client version, the contract that release was generated from and its request list (JSON lines from the client, `testing-flutter-apps` → Old app versions): added when the client release ships, deleted once the minimum supported version passes it; a breaking-change diff against each supported release's contract (`oasdiff breaking <release contract> <new> --fail-on ERR`; without `--fail-on` it exits 0) runs on every contract PR and fails it.
- API tests replay each supported release's recorded client requests (the request list in that release's folder) in order against the new server, signing in through the fake provider and filling each id placeholder from the earlier responses of the same run, so the flow reaches real rows instead of `404`s, and validate the answers against that release's contract: no field the old client requires is missing, no enum value outside what it maps to `unknown` breaks it, no new required header or field.
- The client side of this check (the old build itself against the new backend): `testing-flutter-apps` → Old app versions.

## Retries and races

- Same idempotency key twice in a row, twice concurrently, after a timeout of the first call → one row, one side effect; a different payload → `422`; a refused call retried → evaluated again.
- Two deciders on one item, a write racing a timer, a write racing a period close: real transactions, one winner, a stable code for the loser.
- Stale edits, forced deadlocks, multi-step processes stopped halfway, reconciliation: the list in `keeping-data-consistent` → Tests.
- Jobs: a second delivery changes nothing; a job for an item that changed since scheduling does nothing.

## Coverage gate

- Recommended: 100% statement coverage of handwritten code over all suites together; a closed exclusion list in one file (generated code, entry-point flag parsing, thin adapters to paid providers whose mapping is tested against stubs), changed only with a reason in the PR. The project decides in `CLAUDE.md`.
- An uncovered line is a missing test or dead code.

## Doubles and data

- Every paid or metered provider (SMS, email, push, chat bots, payments, models, maps, error tracking, cloud storage) is a fake behind its port in every suite, load and chaos included; storage tests use a local S3-compatible server.
- Outbound network blocked in the test process, and provider clients built on the transport the block covers (no client with its own transport); real adapters refuse to start unless a live flag and key are set, and the test binary fails if either is present.
- Fake identifiers from reserved ranges (`+1 555 0100`–`0199`, `example.com`); never real people's data or photos.
- The run's logs are scanned for those identifiers, codes, and tokens.

## Live smoke (manual)

- A small suite behind a build tag or flag proves real providers are wired: one cheap call each (one code to a team number, one push, put / signed get / delete of a tiny object, one model call with the cheapest model and a token cap).
- The smoke package has its own test entry point with the inverse guard: it runs only with the live flag and keys set and only against an API base URL on a committed allowlist file of non-production hosts (not a check of the environment name); the network block of the other suites does not apply to it, and no other package may skip that block.
- By hand only: before a production release and after a provider, key, or region change; never in a hook or schedule. The suite counts calls and stops at its budget; staging keys have provider-side spend limits. The result goes into the release PR.

## Load and chaos (stage 3, one scenario from stage 2)

- Staging runs the release build with real adapters on provider sandboxes or test credentials, never in-process fakes; for load, adapters point at the providers' sandboxes or at a stub provider server through their configured base URL.
- Load scripts in the repository against staging: the peak scenario at the profile ×7 (p95, error rate, queue lag), polling at client intervals, notification bursts within provider limits, `429` never shedding critical writes first, a long soak without memory, connection, or dead-job growth.
- Chaos on staging: kill job workers during a burst (nothing lost or sent twice), stop the primary (failover within target, money sums match), stop one app server under load, a provider returning errors and timeouts (fallback), storage down, a deploy under load (smoke never fails).
