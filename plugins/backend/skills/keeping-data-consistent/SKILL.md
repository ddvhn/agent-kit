---
name: keeping-data-consistent
description: "Keep data correct under concurrent edits, retries, and failures (version checks, locks, isolation, retry, saga, reconciliation). Use when a write can race, spans providers, or moves money."
---

# Keeping data consistent

Policy: the `backend-data` rule → Consistency. SQL is Postgres; on an adopted platform keep the questions and use its own transactions (Firestore: `working-with-firestore`). Go helpers: `scaffolding-go-backend` → platform-templates.md.

## Workflow

For each write a change adds or touches, answer in the plan:

1. **What must always be true?** (a unique name, no overlapping bookings, balance = sum of entries, at least one owner left.) Which of it can the database itself refuse?
2. **Who else writes the same data** at that moment: a second user, the same user's retry, a job, a timer, an old client?
3. **What if it stops halfway**: the process dies, the answer is lost, a provider times out?

Then take the first row that fits:

| Situation | Protection |
| --- | --- |
| The rule fits a constraint | `UNIQUE` (partial too), foreign key, `CHECK`, `EXCLUDE` for overlaps; the violation maps to a typed error. A `SELECT` before the `INSERT` only makes the message nicer |
| A number changes by an amount | One statement: `SET stock = stock - $n WHERE id = $id AND stock >= $n`; money is a new ledger row instead, and a rule on the balance (never below zero) also locks the account row before the sum and the insert |
| A status moves | Conditional update `WHERE status = $old`; zero rows → typed conflict |
| Read, decide, write on one aggregate | `SELECT … FOR UPDATE` on its root row, then decide |
| A person edits what they saw earlier | Version check (below): a lock cannot span their thinking time |
| The rule spans rows no single lock covers ("at least one left", "at most N") | Lock the parent row every such writer takes; only without one, Serializable |
| The change includes another system | Steps with undo (below) |

## Version check (lost update)

Two people open the same form; the second save silently erases the first. A row lock does not help: each save is alone in its transaction.

- The read returns an opaque `version`; the edit sends back the one it started from as `baseVersion` (an API that already uses `ETag` / `If-Match` keeps it, and answers its standard `412`; one style per API).
- Check and write are one step:

```sql
UPDATE foos SET name = $name, version = version + 1
WHERE tenant_id = $tenant AND id = $id AND version = $base_version;
```

- Zero rows → read again in the same transaction: missing or forbidden → `404`, otherwise `409` with a stable code (`foo.versionConflict`). The version covers everything the edit replaces, child rows included, and every writer of those fields raises it, jobs too.
- The client keeps the user's input, loads the fresh copy, and lets them decide; it never resends with the new version on its own, which is the lost update again.
- Needed for every edit that replaces what a user saw (`PUT`, whole forms, lists saved as one). Not needed for creates, appends, and commands guarded by status. A single-field `PATCH` where the last writer may win says so in the contract.
- On a released operation `baseVersion` is optional (a required field breaks old clients); without it the old behavior stays until those clients are gone.

## Isolation level

| Level (Postgres) | Enough for | Not for |
| --- | --- | --- |
| Read Committed (default) | One statement; conditional updates; read–decide–write after `FOR UPDATE` | A decision on rows read without a lock |
| Repeatable Read | Several reads that must agree (reports, exports, bundles), read-only | Rules across rows: two transactions may each pass the check and together break it (write skew) |
| Serializable | A rule across rows that no constraint or common lock can hold | Hot paths. It protects only if **every** transaction that reads or writes those rows runs Serializable |

A level above the default is named in the PR with its reason.

## Transaction retry

- Retry the **whole** transaction, reads and decision included, on SQLSTATE `40001` (serialization failure) and `40P01` (deadlock): at most 3 attempts, a short random pause between them, in the one transaction helper, never at call sites.
- So the callback may run more than once: no provider call, no publish, no counter kept outside it; its outputs are assigned anew each time.
- Attempts used up → `503` with `Retry-After`; the client repeats with the same idempotency key.
- A connection lost during `COMMIT` is **not** retried here: it may have committed. The idempotency key decides.
- Deadlocks that keep coming are a lock-order defect: every use case locks in one order (parent before child, then by id; several rows with `ORDER BY id FOR UPDATE`). Count retries in a metric.

## Timeouts

- Runtime roles have `statement_timeout`, `lock_timeout` (shorter), and `idle_in_transaction_session_timeout`; jobs with long queries set their own. A timeout is a typed failure, not a retry loop.
- Provider call: a timeout means **unknown**, not "failed". Repeat with the same provider idempotency key only while the provider still keeps it (often about a day, less than a job's full retry schedule); later, or without a key, ask the provider for the state first, never call blindly.

## Steps with undo (saga)

For a change that includes a system outside the database (a payment, a booking, another service), where no common transaction exists:

1. Store the process as a row with an explicit status (`pending` → `charged` → `done`; `cancelling` → `cancelled`) and enqueue the first step in the same transaction.
2. Each step is a job: call the provider with an idempotency key made from the process id and the step, then store the result, move the status, and enqueue the next step in one transaction. Every status move is conditional (`WHERE status = $expected`).
3. Every step before the last has its undo (charge → refund, reserve → release), also idempotent. Order the steps so that what cannot be undone comes last.
4. A permanent failure runs the undo steps backwards. A step with an unknown outcome is settled with the provider first; a success that arrives after `cancelling` is stored and undone too, never dropped. A failed undo is retried, then alerts a person; it is never dropped.
5. A periodic job finds processes stuck in a middle status, asks the provider for the truth, and continues or undoes them.

The user sees the real status ("payment is being confirmed"), never a success the process has not reached. Prefer a design with one outside call: it needs only the outbox and an idempotency key.

## Reconciliation

Constraints and tests miss some errors, so whatever is stored twice is compared on a schedule: a cached balance with the sum of its entries, a counter with its rows, our payments with the provider's report, file rows with stored files.

- A nightly job, per tenant, reading a snapshot; copies changed in one transaction (a balance and its entries) are compared in full; data that arrives later (provider reports, files, async copies) only once older than the longest step, so work in flight raises no alarm.
- It reports ids and the difference, and alerts. It never fixes money by itself: the cause is found first, then a tested forward repair (`backend-operations` rule → Rollback and repair). A cache that can be rebuilt may repair itself, and still counts the drift.

## Replicas, caches, jobs on several servers

- A read that a write depends on, and a user's read of what they just wrote, go to the primary: a replica lags.
- A cache is never the source of truth: name who clears it and how long it may be stale. Permissions and money are not decided from it.
- Several instances: a scheduled job is started by one leader or a unique job key, and is idempotent anyway.
- A lock with an expiry (a lease) can end while its holder still works. The holder gets a growing number with the lease, and every write stores it and refuses a smaller one (`UPDATE … SET …, lease_no = $n WHERE id = $id AND lease_no <= $n`): a fencing token. A row lock in the same transaction needs none of this; prefer it.

## Tests

Write them first, on the real engine with real transactions (`testing-backends` → Retries and races).

- [ ] Two edits from one version: one succeeds, the other gets the conflict code and changes nothing
- [ ] Two concurrent actions that together would break the rule: the rule holds
- [ ] A forced deadlock or serialization failure: the helper retries, one effect; attempts used up → the typed failure
- [ ] The same request twice, at once, and after a lost answer: one effect
- [ ] A saga stopped after each step, and each step failing: it ends done or fully undone, and nothing runs twice
- [ ] Reconciliation finds a planted difference and is silent on work in flight
