---
name: testing-go-backends
description: Write, run, and debug Go backend tests (domain, repositories on Postgres, API, jobs, fuzz, coverage). Use when adding tests, chasing coverage, or fixing flaky runs.
---

# Testing Go backends

Policy: the `backend-testing` and `go-testing` rules. Commands, the database variable, and the coverage gate: `CLAUDE.md` → Verification; read it first. Building the harness from nothing: `scaffolding-go-backend` → test-harness.md.

## Suites

| Suite | Where | Runs with |
| --- | --- | --- |
| Domain unit | `internal/<module>/domain/*_test.go` (package `domain_test`) | `go test -short` |
| Use case unit | `internal/<module>/app/*_test.go`, in-memory `Transactor` and fakes | `go test -short` |
| Integration (repositories, migrations, RLS, constraints) | `internal/<module>/infra/*_test.go`, `internal/platform/migrate` | `testdb`, full run |
| API | `internal/server/*_test.go` through `server.Wire`, fakes, stepping clock | `testdb`, full run |
| Jobs | `internal/<module>/jobs/*_test.go` with River's test helpers | `testdb`, full run |

- Black-box test packages by default. Harness details (`testdb`, `TestMain`, contract validation, Makefile targets): `scaffolding-go-backend` → test-harness.md and project-files.md.
- Providers: every port has a fake (module test helpers or `internal/platform/fakes`) that records calls and can be scripted to fail; fakes have unexported fields and a constructor, live in files tagged `//go:build !release`, and never reach the image; a real adapter's constructor refuses without its live flag and key, and its mapping is tested against `httptest.NewServer` stubs. The live smoke runs only through `make smoke-live` (`go test -tags live ./internal/smoke/...`) with a call budget.

## Authoring workflow (tests first)

1. Pick the owning suite (Suites below). Pure rule → domain; orchestration → use case with fakes; SQL, constraints, RLS → integration; transport, auth, error codes, tenancy → API.
2. Derive cases from the behavior's state machine and the edge-case checklist (`testing-backends` → Edge-case checklist): adversarial first (invalid, unknown, foreign, forbidden, concurrent, boundary times), happy path last. Name each test after the rule it protects (requirement id when there is one).
3. Run and see it fail for the right reason: `go test -short -run TestPublishFoo ./internal/foos/...` (unit) or `go test -count=1 -run TestUpdateFoo ./internal/server/` (needs the database variable).
4. Implement; rerun the narrow test; then `make test` once and `make cover` before the PR.

## Patterns

- **Table-driven** with `t.Run(tt.name, …)`, `errors.Is(err, tt.wantErr)`, `cmp.Diff(want, got)` for structs; `t.Parallel()` only when cases share no state.
- **Time**: `clock.NewStepping(start)`; `clk.Advance(d)` or `clk.Set(t)` to cross deadlines; DST cases in a named zone go through the function that resolves gaps and overlaps by the project's policy, never a bare `time.Date(…, loc)` (Property tests (rapid) → time invariants). Never `time.Sleep`.
- **Builders**, not fixture files: `newFoo(t, func(f *domain.Foo){ f.Status = domain.FooDraft })` returns a valid entity with overrides; API helpers (`e.newTenant`, `a.createFoo`) create state through the API.
- **Test identifiers** from reserved ranges (`+1 555 0100`–`0199`, `example.com`); names with Cyrillic, diacritics (`ñ ø`), and emoji in at least one case per text field.
- **Concurrency**: start goroutines behind a `sync.WaitGroup` and a start barrier (`close(ready)`), each running a real request or transaction; collect results; assert one success and the typed conflict for the rest; run with `-race`.
- **Idempotency** (plus every case the project's idempotency ADR lists): same key twice → identical body; concurrently → one row, the loser replays or gets `409` with `Retry-After`; a failed call then a retry → runs once; a refused call then a retry → evaluated again; a replay after dismissal → refused; different body → `422`; after a simulated timeout (cancel the first call's context mid-flight) → the retry gets the stored result or completes once.
- **RLS**: as the runtime pool without scope → zero rows; with tenant A → no B rows; an insert referencing B → foreign key error; `UPDATE` on an append-only table → error.
- **Census**: the route census iterates `apigen.GetSpec()` paths and operations and fails when an operation has no entry in the RBAC table of the test; the cross-tenant census calls every read with B's ids as A.

## Property tests (rapid)

```go
func TestBalanceIsSumOfEntries(t *testing.T) {
	rapid.Check(t, func(t *rapid.T) {
		amounts := rapid.SliceOfN(rapid.Int64Range(-1_000_000, 1_000_000), 0, 200).Draw(t, "amounts")
		var l domain.Ledger
		for _, a := range amounts {
			l = l.Append(domain.Entry{AmountMinor: a})
		}
		var sum int64
		for _, a := range amounts {
			sum += a
		}
		if l.Balance() != sum {
			t.Fatalf("balance %d, sum %d", l.Balance(), sum)
		}
	})
}
```

Use them for invariants (ordering total and stable, every status reaches a terminal one, encode ∘ decode = identity), not for single examples.

Time invariants (`testing-backends` → Techniques, property-based for time) draw the zone, the date (DST change days weighted in), and the wall time, and assert the policy itself. `time.Date` is no oracle: for a wall time in a gap or an overlap Go does not say which offset it picks (New York's spring gap moves backward, Berlin's fall overlap gives the second occurrence), so the function under test resolves both explicitly. The default policy below: a gap moves forward by its length, an overlap takes its first occurrence.

```go
// Zones whose DST shift is one hour (the overlap check below relies on it).
var zones = []string{"Europe/Berlin", "America/New_York", "Asia/Kolkata", "Australia/Sydney", "UTC"}

func TestDailyDeadlineFollowsDSTPolicy(t *testing.T) {
	rapid.Check(t, func(t *rapid.T) {
		loc, err := time.LoadLocation(rapid.SampledFrom(zones).Draw(t, "zone"))
		if err != nil {
			t.Fatal(err)
		}
		days := allDays(loc, 2026, 2027)
		if changes := offsetChangeDays(loc, 2026, 2027); len(changes) > 0 && rapid.Bool().Draw(t, "onChangeDay") {
			days = changes
		}
		day := rapid.SampledFrom(days).Draw(t, "day")
		wall := domain.WallTime{Hour: rapid.IntRange(0, 23).Draw(t, "h"), Minute: rapid.IntRange(0, 59).Draw(t, "m")}

		got := domain.DeadlineOn(day, wall, loc) // the function under test
		local := got.In(loc)
		asWritten := time.Date(day.Year(), day.Month(), day.Day(), wall.Hour, wall.Minute, 0, 0, time.UTC)
		shown := time.Date(local.Year(), local.Month(), local.Day(), local.Hour(), local.Minute(), 0, 0, time.UTC)
		shift := shown.Sub(asWritten)
		_, offBefore := got.Add(-shift).In(loc).Zone()
		_, offAt := local.Zone()
		switch {
		case shift == 0: // the wall time exists; in an overlap it must be the first occurrence
			if earlier := got.Add(-time.Hour).In(loc); earlier.Hour() == local.Hour() && earlier.Minute() == local.Minute() {
				t.Fatalf("%v on %s in %s: %s is the second occurrence", wall, day.Format(time.DateOnly), loc, got)
			}
		case shift > 0 && time.Duration(offAt-offBefore)*time.Second == shift: // in a gap: moved forward by its length
		default:
			t.Fatalf("%v on %s in %s: shown as %s", wall, day.Format(time.DateOnly), loc, local)
		}
		if next := domain.DeadlineOn(day.AddDate(0, 0, 1), wall, loc); !next.After(got) {
			t.Fatalf("next day's deadline %s is not after %s", next, got)
		}
	})
}
```

`allDays` and `offsetChangeDays` are small test helpers: midnight of every day in the years, and the days whose UTC offset at their end differs from the one at their start (Go has no API listing transitions). Import `time/tzdata` in the test binary so zones load on any machine. A project with another policy asserts its own the same way.

## Fuzz tests

```go
func FuzzParseCursor(f *testing.F) {
	f.Add("")
	f.Add(validCursor)
	f.Fuzz(func(t *testing.T, s string) {
		c, err := domain.ParseCursor(s)
		if err != nil {
			return // refusing is fine; panicking is not
		}
		if again, err := domain.ParseCursor(c.String()); err != nil || again != c {
			t.Fatalf("round trip %q → %v, %v", s, again, err)
		}
	})
}
```

Run `go test -fuzz=FuzzParseCursor -fuzztime=60s ./internal/changelog/domain` when the decoder changes; commit any crasher it writes under `testdata/fuzz/`.

## Schema-driven API fuzzing

Policy: `testing-backends` → Schema-driven API fuzzing. In Go, against `make dev` (fakes for every provider):

- One target, `make fuzz-api` (optionally `OPS=<operationIds>` and `SEED=<n>`): it signs in two members of two tenants through the local fake sign-in, then runs the schema fuzzer three times over `api/openapi.yaml` (A's token, A's token with B's ids from a seeded fixture, no token) with the tool's pinned Docker image (`docker run --rm --network host -v "$PWD:/work" -w /work -e PYTHONPATH=/work -e SCHEMATHESIS_HOOKS=fuzz.hooks schemathesis/schemathesis:<version> run …`, with `host.docker.internal` instead of host networking on macOS; Docker is already needed for `make dev`, so no Python toolchain), loads the custom checks from a committed hooks file (`SCHEMATHESIS_HOOKS`), and exits non-zero on any failed check.
- A server-side assertion the fuzzer cannot make: the API run's logs hold no panic recovery and no `500 internal`; the target greps them after the run.
- Each finding: reproduce with the printed seed or the curl line, add the case to the owning API test in `internal/server/`, see it fail, then fix.

## Coverage

- `make cover` (or `go test -coverpkg=./... -coverprofile=cover.out ./...`); `go tool cover -func=cover.out | sort -k3 -n | head -40` lists the weakest functions; `go tool cover -html=cover.out` shows lines.
- An uncovered line is a missing test or dead code: add the case or delete the code. Never widen `coverage-exclusions.txt` without a reason in the PR.

## Debugging failing runs

- One failing test: `-run '^TestX$/^case$' -count=1 -v`; logs: set the project's test-log variable to mirror `slog` to stderr.
- Integration failure about permissions or empty results: the transaction lacks the tenant scope, or the test used the admin pool for something the runtime role must do.
- Flaky: rerun with `-count=20 -race`; look for shared state between parallel tests, wall-clock time, map iteration order, or a missing `t.Cleanup`. Fix the cause at once; never skip or rerun until green.
- Contract failure in `checkContract`: either the response or the contract is wrong; fix the one that disagrees with the design, never loosen the validator.
- `personal data in logs`: find the log call that prints the value and log the id instead.
