---
name: writing-go-migrations
description: "Forward-only goose SQL migrations (expand/contract, backfills, RLS, tests). Use when changing the schema: a table, column, index, constraint, policy, or trigger."
---

# Writing Go migrations

Policy: the `backend-data` rule → Migrations; the `go-data` rule. Tenant table template and isolation tests: `isolating-tenants-in-postgres`. Destructive changes need the user's go-ahead.

## File

`migrations/000NN_<verb>_<what>.sql`, the next number, one concern per file:

```sql
-- +goose Up
-- Adds archiving to foos (expand step: nullable column, old code keeps working).
SET LOCAL lock_timeout = '5s';   -- goose runs each file in a transaction; LOCAL ends with it

ALTER TABLE foos.foos ADD COLUMN archived_at timestamptz;
ALTER TABLE foos.foos ADD CONSTRAINT foos_archived_after_created
    CHECK (archived_at IS NULL OR archived_at >= created_at) NOT VALID;
```

```sql
-- +goose Up
-- The next file: validate without blocking writes (SHARE UPDATE EXCLUSIVE lock only).
SET LOCAL lock_timeout = '5s';
ALTER TABLE foos.foos VALIDATE CONSTRAINT foos_archived_after_created;
```

- Only `-- +goose Up`; never a Down section (rollback is the previous image, which works with the expanded schema).
- Functions, triggers, and `DO` blocks between `-- +goose StatementBegin` and `-- +goose StatementEnd`.
- `CREATE INDEX CONCURRENTLY` (and `DROP INDEX CONCURRENTLY`) in a file of its own that starts with `-- +goose NO TRANSACTION`; name the index; lead with `tenant_id`.
- New constraints on big tables: add `NOT VALID` in one migration and `VALIDATE CONSTRAINT` in the next, so the short exclusive lock and the long scan are never held in one transaction. `SET LOCAL lock_timeout` in every file that touches existing tables (a plain `SET` in a `NO TRANSACTION` file).
- Never edit a migration that ran anywhere shared; add a new one. After editing an unmerged one, rerun the tests from an empty database.

## Expand / contract recipes

| Change | Release 1 (expand) | Release 2 | Release 3 (contract, user's go-ahead) |
| --- | --- | --- | --- |
| Rename a column | Add the new column; write both; backfill in batches | Read the new one | Stop writing the old; drop it |
| Change a type | Add a column of the new type; write both; backfill | Read the new one | Drop the old |
| Make a column required | Add with a default or backfill; `CHECK (col IS NOT NULL) NOT VALID`; validate | `SET NOT NULL` (uses the validated check) | — |
| Drop a table | Stop using it in code | Drop | — |
| Split a table | Create the new table; write both; backfill | Read the new | Drop the old columns |

Backfills of large tables run as a job or a maintenance step in batches by id (`UPDATE … WHERE id IN (SELECT id … LIMIT 5000)`), never one statement over millions of rows inside the migration.

## New tables

- Schema of the owning module; a new schema gets `GRANT USAGE ON SCHEMA foos TO app_runtime` in the same file. Tenant tables per `isolating-tenants-in-postgres` (`tenant_id`, `UNIQUE (tenant_id, id)`, composite foreign keys, `ENABLE` + `FORCE` RLS, policy, grants).
- Enums as `text` + `CHECK (status IN (…))`; adding a value later is `DROP CONSTRAINT` + `ADD CONSTRAINT … NOT VALID` in one file and `VALIDATE CONSTRAINT` in the next.
- Money `bigint` + `char(3)` currency with a `CHECK (currency ~ '^[A-Z]{3}$')`; instants `timestamptz`; `created_at` default `now()`.
- Append-only tables: `GRANT SELECT, INSERT` only and the `platform.refuse_change()` trigger for `UPDATE` and `DELETE`.
- Large time-ordered tables: `PARTITION BY RANGE (created_at)` with partitions created by the maintenance command ahead of time and dropped by retention.
- Grant the runtime role exactly what the queries need (`SELECT, INSERT, UPDATE`, rarely `DELETE`); global tables `SELECT` only.

## Running

- Files are embedded (`migrations/embed.go`: `//go:embed *.sql`) and applied by `app migrate` through `goose.NewProvider(goose.DialectPostgres, db, migrations.FS)` as the migrator role; River's schema follows with `rivermigrate` in the same subcommand, then the runtime role is granted River's tables (`scaffolding-go-backend` → platform-templates.md); a River upgrade that adds a table is covered by the same grant step.
- Roles come from the installation's bootstrap script (`scaffolding-go-backend` → project-files.md), never from migrations.

## After writing

1. `make migrate` locally (or let `testdb` apply it), then `make generate` (sqlc reads `migrations/`).
2. Tests:
   - the migration test applies every migration to an empty database and runs maintenance;
   - a realistic-data test when the migration touches an existing table (below);
   - constraints exist and bite: a row violating the new `CHECK`, the composite key, or the policy is refused; append-only `UPDATE` fails;
   - the tenant census (every tenant table has forced RLS) still passes.
3. PR: the expand / contract step this is, what the previous code version does with the new schema, the lock taken and its duration on the largest table (Load section), and for destructive steps the user's go-ahead.

## Realistic-data test

Policy and the steps: `testing-backends` → Migrations on realistic data. In Go:

```go
func TestMigration00042_KeepsFoos(t *testing.T) {
	db := testdb.NewAtVersion(t, 41)                  // goose provider UpTo(ctx, 41): the previous schema
	testdb.ExecFile(t, db.Admin, "testdata/00042_seed.sql") // synthetic rows written for version 41
	cols := []string{"id", "name", "status"}
	before := tableDigest(t, db.Admin, pgx.Identifier{"foos", "foos"}, cols...)

	testdb.MigrateTo(t, db, 42)

	if diff := cmp.Diff(before, tableDigest(t, db.Admin, pgx.Identifier{"foos", "foos"}, cols...)); diff != "" {
		t.Fatalf("untouched columns changed (-before +after):\n%s", diff)
	}
	// then: backfilled values for every seeded case, constraints validate, RLS census passes
}

// tableDigest returns the row count and an md5 of the listed columns in id order.
func tableDigest(t *testing.T, pool *pgxpool.Pool, table pgx.Identifier, cols ...string) [2]string {
	t.Helper()
	quoted := make([]string, len(cols))
	for i, c := range cols {
		quoted[i] = pgx.Identifier{c}.Sanitize()
	}
	//nolint:gosec // G201: identifiers are test constants, quoted by Sanitize
	q := fmt.Sprintf(`SELECT count(*)::text, coalesce(md5(string_agg(row(%s)::text, ',' ORDER BY id)), '')
	                  FROM %s`, strings.Join(quoted, ", "), table.Sanitize())
	var d [2]string
	if err := pool.QueryRow(t.Context(), q).Scan(&d[0], &d[1]); err != nil {
		t.Fatal(err)
	}
	return d
}
```

- The test lives in `migrations/migrations_test.go` (package `migrations_test`), so the seed path is relative to `migrations/`. `testdb.NewAtVersion`, `testdb.MigrateTo` (thin helpers over the goose provider's `UpTo`), and `testdb.ExecFile` are added to the harness once.
- **One seed file per migration**, `migrations/testdata/<version>_seed.sql`, written against the schema just before it, so it never changes when later migrations land and every older test keeps working. Synthetic only (reserved identifiers, `testing-go-backends` → Patterns); volume from `generate_series` scaled down from the load profile; every case `testing-backends` → Migrations on realistic data lists. Rows the migration does not touch are still seeded, so the digest proves they stayed.
- **Timing and locks** come from the script below (it times `migrate` on a seeded database), not from the test: tests never read the wall clock.
- **Previous code on the new schema** (the rollback path): in a worktree of the last release tag (`git worktree add ../prev <tag>`), build its binary and start only its `api` against a database the new code migrated (never its `migrate`), then run that tag's local smoke and the scenario for the touched tables (written in this branch as HTTP calls using only operations in the tag's contract, for example under `migrations/testdata/<version>_compat`); finally read the rows it wrote with the new code. Script it once as a `make migration-compat TAG=<tag>` target (seed, time the new `migrate`, start the old `api`, run its checks, read back) so every migration PR runs the same steps and its PR gets the timing.

