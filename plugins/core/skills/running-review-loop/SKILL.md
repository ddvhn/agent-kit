---
name: running-review-loop
description: "How much review a PR needs (none, one round, until clean) and how to run it: fresh reviewer, PR threads, feature audit. Use once a PR's checks pass."
---

# Running the review loop

The policy is in the `delivery` rule → Review loop; this is the procedure. The lead (main session) runs it and does all writing to the PR; the reviewer is read-only. Project values come from `CLAUDE.md`: Verification (checks), Project facts → Review zones, Tech-debt list, and Merge policy.

## 0. How much review

Decide from the whole diff before round 1, and write it in the «Review» section. In doubt, take the stricter row.

| PR | Review |
| --- | --- |
| **Cosmetic**: a small fix of how existing things look (Cosmetic changes below) | None, and no full suite: the short path below |
| **Normal**: every other task or standalone PR outside critical zones | One full round. P0 fixed, each bug with a failing test first; the lead verifies the fixes and merges without a second round. P1 and P2 → known issues |
| **Critical zone** (`CLAUDE.md` → Project facts → Critical zones; default money, billing, and payments, paid-service spend, sign-in and access, security, and code that can lose user data: deleting, overwriting, migrating, or syncing it) | Rounds until one has no new finding and verifies every thread; everything is fixed in the PR. Round 1 is full, later rounds are light (section 2); money and security code stay full in every round |
| **Feature audit** (feature → `develop`) | Section 6, unchanged by the rows above |

### Cosmetic changes

Moving a button, making it bigger, or fixing a gap takes minutes, not a full run. A PR is cosmetic when every line holds:

- it changes only the look of what is already on the screen: size, spacing, alignment, a color, a font style, an icon, a skeleton, or a wording fix that keeps the meaning;
- up to about 50 handwritten lines (golden files and translations not counted); several such fixes reported together go in one PR;
- nothing is added, removed, or reordered, and what a tap does, when a thing shows, and how it moves stay the same;
- no logic, data, navigation, permission, contract, or dependency change; outside critical zones (the wording of a consent, a price, or a payment counts as inside).

Anything else, a whole screen's new look or a pass over many screens included, is a normal PR.

**The short path**, done by the lead alone:

1. Make the change with the project's tokens. Its golden or snapshot is its test: no red-tests commit, no mutation run.
2. Run the static checks and the tests of the changed screens. A shared widget or a theme token changed → the whole golden and widget suite of the UI package, since it shows everywhere. A wording changed → also the tests that look for the old words, end-to-end files included.
3. **Measure, don't eyeball**: take before and after screenshots of each changed screen, look at every changed golden, and check the new gaps, sizes, and alignment edges as numbers against the project's grid and the minimum tap target (how: `laying-out-screens` → Measure it). This replaces the review, so it is never skipped: a golden only proves that the picture is the one saved, not that it is straight.
4. Read the diff against the list above, then merge it per the Merge policy, without the full suite, a batch, or a wait for the turn (`shipping-feature-branch` → When tests run). The PR has one line for each of: what changed, the commands with their results, the measured numbers.

A red test outside the changed look, or a second attempt that still looks wrong, means the change was not cosmetic: it goes on as a normal PR.

A fix that enters a critical zone moves the PR to the critical row. In the pass of small fixes (section 7) it leaves the pass instead.

## 1. Before round 1

- The PR is open (or, with no PR under the default merge policy, the branch is finished and about to be handed off), the local checks (the touched parts' tests, `shipping-feature-branch` → When tests run) passed once on the head and their commands, commit, and results are in the description, which (on the PR, or prepared for the handoff when there is no PR) has the sections from the `delivery` rule → Pull requests, with an empty «Review» section. Every suite the diff reaches has a result there: "browser tests: before the merge" is not a result, and the review does not start.
- **Check the evidence by script**, here and before every later round: `check-pr-evidence.sh <base> <description file | ->` (`core` plugin's `scripts` folder), in a checkout of the head, with the description on stdin or in a file. It lists runs without a commit or older than the code, changed logic files without a mutation result, and suites the diff reaches without a recorded run. Each gap is closed by making the run, or by a sentence in the description saying why none is needed; never by words that only please the script. The reviewer starts at zero gaps, or with the remaining ones named and explained in the brief. Zero gaps is not proof: the reviewer still samples the claims.
- Pick the mode: **task** (a task or standalone PR) or **feature audit** (the feature → `develop` PR; see section 6). For the audit, merge `develop` into the feature branch first.
- **Where the record lives:** with a PR and posting allowed (the Merge policy allows it or the user asked), findings are inline review threads on the PR. Otherwise the same threads, replies, and verdicts are kept as a list in the reply.

## 2. One round

1. **Brief a new `core:reviewer`** — never reuse a reviewer from an earlier round. The brief:
   - mode (task or feature audit), round number `N`, whether the diff touches a critical zone (`CLAUDE.md` → Project facts → Critical zones; section 0; decide it from the whole diff, and again when a fix enters one), PR link or number, base and head (`origin/develop...HEAD` or `<feature>...HEAD`);
   - requirement IDs and acceptance criteria, the review zones the diff touches, the commands from `CLAUDE.md` → Verification, and the author's recorded runs (commit, commands, results): the reviewer does not repeat green ones, except in a critical zone;
   - from round 2 on: every **open thread** — id, `file:line`, its severity, the finding, and the lead's reply (fixed in `<sha>`, or the answer); and every **resolved thread** — id, `file:line`, the finding in one line, resolved in round K — so the reviewer can flag a finding that came back;
   - not your conclusions, not "this is fine", not a summary of why the code is right.

   The reviewer first reviews the whole diff from scratch (new findings), then verifies each open thread against the current code: fixed, answer accepted, not fixed, or partly.

   **Light rounds** (critical-zone PRs and feature audits; a normal task PR has only round 1). Round 1 is a full blind review of the whole diff. Every later round is light: the fix commits since the last reviewed round and the code around them, plus verifying every open thread; never the whole diff again. The one exception is a **full-review zone**: money (billing, payments, ledger amounts, paid-provider spend), or security code (the section 6 Security list: authentication, authorization and tenancy, input validation at trust boundaries, secrets, personal data in logs, abuse and spend), even where the project's critical zones are narrower; a diff there stays full in every round. The other critical zones (data loss, the product's own areas) get light rounds. Decide it in round 1 from the whole diff, and again whenever a fix enters a full-review zone. **Safety net**: when the fixes since the last full round changed a large part of the PR (roughly more than 30% of its changed lines) or its design, the next round is full and blind again. A blocker round 1 missed in a small diff is caught later by the feature audit's full round 1 and the manual QA gate.

   **Light rounds in a critical zone** have three more safeguards:
   - **Every P0 fix is proven**: a test that failed before the fix and passes after it (both runs in the thread's reply), and a diff mutation run on the changed logic with no unexplained survivor. A fix without them is not verified.
   - **The reviewer reads past the fix**: every caller of the changed code, the state it shares with other code, and the scenarios it can affect: restart, lost connection, retry or a repeated call, two devices or users at once, old stored data. It names the ones it checked.
   - **The next round is full** when the safety net applies, when the fixes change a source file outside the diff of the last full round (tests aside), or when the light round finds a P0.

   In a light round the brief adds `light` and the last reviewed commit. The reviewer reviews only the PR's own changes since then (each commit of `git log --first-parent --no-merges <last reviewed>..HEAD`; a merge of the base branch is left out, except its conflict resolutions) and the code around each open thread, runs only the tests that prove a finding or a doubtful fix (in a critical zone, those of the fixes too), and verifies every open thread as usual. If those changes enter a full-review zone, that is a P1 finding and the next round is full (its thread is resolved as fixed by that full round); in a feature audit, any P0 or P1 finding in a light round, record-only ones aside (step 3), makes the next round full again; in a critical-zone PR, any P0 does. The lead's own checks before the push (step 7) are unchanged.
2. **Read the report.** Verify each new finding against the code; a finding that is wrong gets an answer in its thread, not silence.
3. **Classify** every new finding:

   | Severity | Means |
   | --- | --- |
   | P0 | A failing check, a touched suite that was not run, a bug, data loss or corruption, a security risk, an unmet acceptance criterion |
   | P1 | A missing or weak test for changed behavior, coverage below the gate, a rule violation, a returned finding |
   | P2 | Everything else: clarity, naming, small refactors, extra tests beyond the gate, polish |

   **Record-only findings (feature audit).** The code, the tests, and the runs are right, and only the text about them is wrong or stale: the PR description, a score table, a count, a link, a commit named in a record. The lead checks the claim against its source (the code, the run's output, the PR), corrects the record, replies in the thread with the source and the correction, and resolves it; it never opens another audit round. Not record-only: evidence that does not exist or no longer covers the head (a run never made, a stale demo), a migration, rollout, or compliance statement, a spec, rule, or README text, and a correction that shows the code, a test, or a run is wrong. Those keep their severity. In doubt, it is not record-only.

   The reviewer's Must fix is P0 or P1 (it says which); its Should fix and Nit are P2; its questions become threads too. The lead may raise a severity, never lower one without a reply in its thread (`lowered: <reason>`) the next reviewer can check.
4. **Post** one review with an inline thread per new finding and question (section 3), with personal data, secrets, and tokens removed.
5. **Resolve exactly the threads the reviewer verified as fixed, or whose answer it accepted.** A thread verified "not fixed" or "partly" stays open with a reply quoting the verdict. A finding that comes back after its thread was resolved is reopened (or re-posted with the old id) and escalated.
6. **Fix or answer every open thread, the whole round as one batch.** Wait until every report of the round is in (all lenses; QA and design too when they run then), group the findings by cause and by the files they touch, and fix them in one go: one commit per fix, then one push, one run of the checks, and one next round. Never a push, check run, PR, or review per finding. Only harm that is happening now (a live leak, data being lost, a blocked team) goes ahead of its batch. Fixes go through the subtask cycle (`delivering-changes` → Per subtask): a failing test first where the finding is a bug, then the fix, as new commits — never rewrite reviewed history. Reply in the thread with the fixing commit or the answer; **never resolve a thread on your own judgment**. Record-only findings of an audit are one exception (step 3). The other is a normal task PR, which has no next reviewer: a P1 or P2 is not fixed in the PR but gets a known-issues row at once (section 7), its thread a link to the row; a P0 is fixed, and the lead verifies it (the new test failed before the fix and passes after, the fix's diff read, the static checks green) and replies with the commit and that evidence. The lead then resolves these threads.
7. **Run the static checks and the tests of what was fixed** once for the batch (diff mutation when logic changed), not the whole set again; push (only when the Merge policy allows it or the user asked), and add the round's summary line to the «Review» section before the next round starts.
8. **Decide.** Normal task PR: the loop ends after round 1 once every P0 is fixed and verified by the lead (step 6); no second round. Feature audit: P0 and P1 are fixed; a P2 is fixed when cheap (under about an hour), otherwise it gets a known-issues row; the loop ends at the first round with no new P0 or P1, record-only findings aside (step 3), that verifies every other thread; every other fix gets a verifying round. If the finding count has not dropped after round 3, stop patching: treat it as a design problem, `core:architect` (re-plan mode) writes a short fix plan for the root cause. A fix inside this feature's code is a new task wave on the same feature branch (no pause, no separate feature); the affected tasks adapt in that wave, then one full review of the whole diff. A fix reaching other features is a separate tech-debt feature: this one merges only if it is safe with the limitation documented (spec and known issues), otherwise it waits for that feature. Re-plan at most once per feature; a second design flag goes to the user. Each re-plan adds a line to the architecture lessons log (`delivering-changes`, `planning.md` → Design right the first time). Critical zone: the loop ends at the first round with no new finding at all that verifies every thread. There is no round cap there or in an audit and no question to the user (section 4). Loop ended → merge per the Merge policy (section 5); otherwise start round `N + 1`.

## 3. Threads and the round summary

**On GitHub (or any forge with line reviews):**

- Post one pull request review per round with a review comment per finding on its `file:line` of the PR diff (the forge CLI or API, or a review tool: a pending review plus line comments, then submit). Submit with event `COMMENT`: GitHub refuses `APPROVE` and `REQUEST_CHANGES` on your own PR, so blocking is stated only in the comment body.
- Reply in a thread with a reply comment. Resolve and reopen with `gh api graphql` (`resolveReviewThread` / `unresolveReviewThread` with the thread's GraphQL node id `PRRT_…`, from the pull request's `reviewThreads`) or a GitHub MCP resolve tool.
- An outdated thread (its line changed) is verified against the current code by its finding and can still be resolved.
- A finding outside the diff is anchored on the changed line that causes it and names its real location in the body; never put a finding in the review body only.

**Labels.** Agent comments usually post under the user's own account (through an app or connector), so every comment says who speaks. A project may name a separate bot account in `CLAUDE.md`; the labels stay anyway.

Thread body:

```markdown
**Reviewer, round 2** · R2-1 · Blocking — retry creates a second Foo
`foo_repository.dart:42`: the retry path calls `create` without the idempotency key, so a timeout followed by a retry stores two Foos.
Fix: pass the key from the first attempt; add a test that retries after a timeout.
```

Author replies start with `**Author:**`: `**Author:** Fixed in a1b2c3d.` / `**Author:** Answer: <why it stays>.` / `**Author:** lowered: <reason>` / `**Author:** Tech debt: <row link>`. The reviewer's verdict on a later round, posted by the lead: `**Reviewer, round 3:** verified fixed in a1b2c3d` or `**Reviewer, round 3:** answer accepted` (then resolve), or `**Reviewer, round 3:** not fixed — <what is still wrong>` or `**Reviewer, round 3:** partly — <what is still wrong>` (stays open).

The «Review» section of the PR description holds the agent line, the review level (section 0), and one line per round, nothing more. The agent line names the agent and model that write the code (`developer (Sonnet)`, `project (Opus)` for the main session) and is updated at a handover (`Haiku → Sonnet`); it goes in when the PR opens. The hourly status counts rounds and findings from this section (`delivering-changes` folder, `hourly-status.md`), so update it and the epic's status file in the same step as the round:

```markdown
## Review

- Agent: developer (Haiku → Sonnet), two failed rounds
- Review: normal (one round)
- Round 1: P0 1 / P1 1 / P2 2 — retry duplicates Foo — fixed in a1b2c3d, verified by its test; missing empty-list test, naming, a helper — known issues #14, #15, #16
- Loop ended after round 1: every P0 fixed and verified, no open thread.
```

A cosmetic PR has the agent line and `- Review: none (cosmetic)`.

Finding ids are `R<round>-<n>`; a returned finding names the original (`R3-1, returns R1-1`).

## 4. Stuck loops

The loop is autonomous: the lead unsticks it and does not ask the user, except for an "ask first" item (working agreement).

| When | Do |
| --- | --- |
| A finding returns after its fix (a resolved thread reopened) | The next fix goes to a stronger model (Haiku → Sonnet → Opus) or the lead, with a test that pins the finding |
| The P0 + P1 count did not drop between two rounds | The lead reads the code and writes the fix or briefs it again with what failed; still no drop after round 3 → `core:architect` re-plans (section 2, step 8) |
| Reviewer and author disagree on a design question | The lead decides by the spec and the rules, records it under Decisions in the PR, and the next reviewer checks the reasoning |
| The finding is an "ask first" item | One question to the user (the finding, options, a recommendation); other work continues, this PR waits |

## 5. Merging

- Never merge while any thread is unresolved: each one is resolved by a reviewer's verification or by the lead where section 2 allows it (step 6: a normal task PR; step 3: a record-only finding of an audit).
- The loop ended and the checks pass (into `develop`, unless cosmetic: the full suite too, on the code `develop` will hold, `shipping-feature-branch` → When tests run): under the default policy, report and wait for the user; under a project Merge policy, merge yourself unless the PR is one of the project's critical changes. Release and hotfix merges into `main` need the Merge policy to name them explicitly; otherwise the user merges them.
- Task, standalone, hotfix, and feature → `develop` PRs: squash (one commit per feature on `develop`). `develop` → `main` (a release) and `main` → `develop` after a hotfix: merge commit, never squash.
- Never skip hooks or bypass branch protection to merge.

## 6. Feature audit

The same rounds, threads, summary, and escalation, with a stricter brief: mode `feature audit`, the whole diff `origin/develop...<feature>` after `develop` was merged in, and this checklist in priority order:

1. **Security**: authentication, authorization and tenancy (every new endpoint, query, and screen checks the actor and scope), input validation at trust boundaries, secrets, personal data in logs, abuse and spend (rate limits, paid-provider calls, unbounded fan-out).
2. **Correctness and tests** on the merged result: the recorded test runs cover what changed (the full suite and the coverage gate run once after the audit, `shipping-feature-branch` → When tests run), every task PR's mutation runs recorded (no new run: `running-mutation-tests` → Scope), every acceptance criterion of every task, integration points between the tasks, cross-repository compatibility (`reviewing-branch` → Cross-repo compatibility).
3. **Performance**: requests, queries, payloads, background work against the project's load expectations.
4. **Architecture**: the kit and repository rules across the whole feature, not per task. The PR's Checks state the size of the rules a typical task loads (`shipping-feature-branch` → Finish the feature, step 1); a missing figure is added by the lead like a record-only finding, and a size over the budget never blocks the feature.
5. **Legal and compliance**, when the project defines it in its rules.
6. **Demo and manual QA**: the manual QA gate's closing-round screenshots of every journey, stamped with the commit they ran on, or the API scenario for backend-only work, attached to the PR (in the reply when there is no PR); every QA blocker and major fixed or answered (`shipping-feature-branch` → Finish the feature). Checked in the audit's last round, after the gate: a missing demo, a demo commit other than the PR head, or an open QA blocker or major → blocking.

Task PRs already reviewed are not a reason to skip a file: the audit reads the whole diff.

**Specialist lenses in parallel.** Round 1 of the audit runs one fresh `core:reviewer` per lens the diff touches, at the same time, each briefed with only its lens and the stack's audit skill: security (`auditing-backend-security`, `auditing-flutter-security`, or the stack's equivalent) when the diff touches auth, tenancy, input at trust boundaries, secrets, personal data, or paid calls; performance and load (`planning-backend-load`, `auditing-flutter-performance`) when it adds queries, endpoints, lists, polling, background work, or heavy screens; cost (`core:cost-analyst`, which re-checks the plan's estimate against the merged code and current prices) when it adds or changes a billable path; compatibility and rollout (old clients and stored data against the merged result, the migration plan, deploy order) when it touches a contract, stored schema or data, a shared module, or job payloads; architecture (the kit and repository rules) always; correctness and tests (item 2) always. A lens the diff does not touch is not run, and the summary says why. The lead merges their findings into one set of threads, dropping duplicates. Later rounds use one reviewer that verifies every thread and reads the new commits; a lens runs again only when a fix enters its area. UX and accessibility are not a reviewer lens: `core:manual-qa` and the `core:ux-designer` closing review cover them on the running app (`shipping-feature-branch` → Finish the feature). Task PRs keep one reviewer per round; when a task diff enters a lens's area, the brief names that lens's audit skill for the reviewer to load.

## Gotchas

- Developers tend to call real defects "oddities" or "no defect": ask the reviewer explicitly, for each odd behavior it saw, "is this a bug for the user?", and treat a yes as a finding.

## 7. Known issues

P1 and P2 findings that task mode leaves (each row tagged with the feature), and problems found anywhere that are not fixed now, go to the repository's known-issues list (`CLAUDE.md` → Project facts → Tech-debt list; none named → `docs/known-issues.md`).

- One row each: id, date, commit, `file:line`, severity, the problem in one line, where it came from (PR thread, QA round, audit), and a status (`open`, `fixed in <sha>`, `obsolete since <sha>`, `duplicate of <id>`).
- **Weekly triage** (scheduled by the orchestrator): take the oldest open rows, about an hour's worth. For each, read the code at `develop`'s head: still real → it stays for the next pass (below; a P0 or a critical zone: a PR now, one per area), the row `fixed in <sha>` when it merges; the code moved on or the problem is gone → `obsolete since <sha>` with one line why; same as another row → `duplicate of <id>`. Never fix a row from its description alone.
- **Small findings are the last stage, fixed in one pass.** While the big work of a feature is going on, small findings only collect as rows; nobody opens a PR for them (one in code that is being changed anyway may be fixed right there). When everything big is finished and merged into the feature branch, all of them are fixed in one `fix/…` PR across all areas. Then comes finalizing: one review, one full test run, merge, staging. Rows outside any feature wait the same way, for the end of the current big work in the repository. There is no fixed size: such a PR may exceed the slice size, and is split only when it became too big to review well. What keeps the quality:
  - **Only small, clear fixes**: up to about 50 changed lines, one possible right result, independent of the other fixes. What users see or what harms data goes first, polish after it.
  - **Never in the pass**: a critical zone (section 0), a P0, a contract, schema, or dependency change, or a fix that needs a design decision. They are fixed before the pass, also in batches: one PR per area with every such finding of that area, so one check run and one review loop cover them; split only by a dependency (a contract change first) or when it is too big to review well.
  - **One fix = one commit** naming its known-issues row, with its own test that failed before the fix when there is behavior to test. The PR has a table: row, commit, test (or why none).
  - **One review for the whole pass**, fix by fix along the table: is the problem gone, does the test prove it, what else uses the changed code. In a feature this is round 1 of its audit, which reads the whole diff with these fixes in it, not a separate round; outside a feature, the normal row of section 0. When the look changed, `core:ux-designer` also checks before and after screenshots of each changed screen.
  - **Take out, don't wait**: a fix that fails its test or review, or turns out debatable, is reverted with one commit, its row stays open with the reason, and the rest goes on.
  - The touched parts' tests run once for the pass, and the full suite once before `develop` (`shipping-feature-branch` → When tests run).
- A feature audit starts by closing the rows its feature's tasks added, before any review round: the lead reads each against the code (gone → `obsolete since <sha>`), and the still-real ones are fixed: the small ones in one pass (above), anything bigger or in a critical zone before it, one task per area. Only when all are merged does round 1 start: one full review of the whole diff, those fixes included. Never review in parallel with the fixes (it would review code about to change).

