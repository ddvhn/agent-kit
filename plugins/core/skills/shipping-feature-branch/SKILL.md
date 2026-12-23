---
name: shipping-feature-branch
description: "Ship a size-L feature on a feature branch: task PRs, parallel tasks, final audit, manual QA gate, release, hotfix. Use when a request is sized L or a feature branch is asked for."
---

# Shipping a feature branch

The `delivery` rule sets the policy (branches, slices, tests first, merge styles, Merge policy); this is the procedure for a size-L change from `delivering-changes`. Project values come from `CLAUDE.md`: the integration branch (`develop` by default, `delivery` rule → Branches), Verification, Review zones, Merge policy, Tech-debt list, required PR sections, Related repositories.

## 1. Plan the feature

- `core:architect` plans it (`delivering-changes` → Plan; the procedure is `planning.md` in that skill's folder), with these additions:
  - the feature branch name `feature/<verb>-<what>`, and for two repositories the same name in both, with the contract task first and then backend and client tasks in parallel (Backend and client below);
  - **tasks**, one PR each, within the slice size (`delivery` rule → Slices); each task lists its subtasks (commits), acceptance criteria, test cases, review zones, and its branch `task/<verb>-<what>`;
  - the **task graph**, one row per task: id, repository, size, the agent that does it (`developer`, `ux-designer`, `devops`, or `project` for the main session), model (`delivering-changes` → Choose the model), **estimate** (wall-clock range for that model, review rounds included, from the estimate log: `delivering-changes` → Estimate), **depends on** (task ids, each with its reason: they are not independent, `delivering-changes`, `planning.md` → Overlap with running work, or it needs the other task's merged behavior), and the brief's inputs it still waits for (UX spec, contract). From it the plan derives the **waves** (wave 1: tasks with no dependencies, which start together; wave N: tasks whose dependencies are all in earlier waves) and the **critical path** (the longest chain of dependent tasks by estimate), which sets the feature's estimate: the critical path plus the audit and the QA gate, with the parallel cap applied, never the sum of all tasks. Split a task that blocks many others so the shared piece merges first; a dependency without a reason is not one;
  - flags for behavior that stays unfinished between tasks;
  - the **UX spec and mockup** from `core:ux-designer` (its data needs checked by the architect) for every screen the feature adds or changes (`delivering-changes` → Plan);
  - **user journeys**: the from-scratch paths a real user takes through the finished feature (start state, steps in the user's order, what the screen must show after each step, the real-life detours: reload, Back, two tabs, offline, double tap). They are written before coding from the spec and acceptance criteria, approved with the plan, and become the script of the manual QA gate (Finish the feature).
- A plan longer than 1–2 weeks of tasks is split into several features.
- Under a project Merge policy: with the plan, send the user the **feature note** — which tasks or PRs wait for them (the project's critical changes) and what the agent merges itself. Under the default policy the note is the plan itself: every push, PR, and merge waits.

## 2. Start

- `git fetch origin develop`; cut `feature/<verb>-<what>` from `origin/develop`. Push it when the Merge policy allows or the user asked.

## 3. Per task

1. **Branch**: cut `task/<verb>-<what>` from the current feature branch.
2. **Read** the task, its requirement IDs and acceptance criteria, the related rules, and the neighbor to copy.
3. **Contract**: regenerate from the current contract; anything missing → a small contract PR comes first (Backend and client below), never a guessed shape.
4. **Tests first, visibly**: write the tests (adversarial cases before the happy path), run them, confirm they fail for the right reason, and **commit them alone** (`Add failing tests for <behavior>`). In a typed stack the commit includes compiling stubs (bodies that throw not-implemented) so the analyzer and the pre-commit hook pass and the tests fail at runtime; never `--no-verify`. This is the only failing commit, and it never lands outside its PR. Save the red run summary: command, counts, the first failing lines.
5. **Implement** through the subtask cycle (`delivering-changes` → Per subtask): delegate, verify, commit per subtask; refactor with the tests green.
6. **Local checks**: the static checks and every command in the plan's "Tests before review", browser and end-to-end included, plus any suite the final diff reaches that the plan missed, once, with their coverage (never lower than on the feature branch); not the full suite (When tests run below). Then the diff-level mutation run against the feature branch (`running-mutation-tests` → Levels): tests for real survivors, the rest recorded; rerun it on the new head after a review fix that changes logic. Save the green run summary with its commit and the mutation result: the PR carries them, and the reviewer relies on them.
7. **Open the PR** into the feature branch with the description below when the Merge policy allows it or the user asked; otherwise prepare the description for the handoff.
8. **Review loop** with `running-review-loop` (task mode; how much review: its section 0).
9. **Parallel tasks while others are in review.** With the plan split into small tasks, start further tasks while earlier ones are in review, several at once, as long as each is independent of every task in flight. **Independent** is defined in `delivering-changes`, `planning.md` → Overlap with running work: screens and the tests that guard them count, not only files. Right before starting a task, compare its Touches list with every open PR and running plan again, other epics included. A dependent task waits until the PR it depends on is merged — never stack it on an unreviewed branch. Each parallel task gets its own `task/…` branch and its own worktree (`git worktree add`), cut from the current feature branch, and its own review loop. **The PR limit** (how many are in flight at once, in progress or in review, over all repositories) has no kit default: the project's orchestrator (the project coordinator, or the lead when there is none) decides it, keeps the number with its reason and date in project memory (without one, in the plan), and tells the leads. **Finish before starting**: merging what is open comes before new work, and a new feature that touches the same code as an open one waits for it; only work in different areas runs side by side. The limit follows what slows the project now. Lower it when open PRs pile up unmerged, conflict, or wait for each other, or when test runs die or fail; raise it when PRs merge quickly, test runs are short and stable, and the ready tasks touch different areas. What to look at: machines the test runs share (runs that starve each other of memory fail and start over, which costs more than waiting), the review queue, token quota, conflicts between tasks, urgency. It reads the number before starting a task and changes it without asking the user; a limit the user states wins. Beside it the orchestrator keeps **how many heavy test runs one machine takes** (browsers, emulators, simulators, mutation, a full suite) and gives leads that share a machine their turn. **When heavy runs queue on one machine** and the environment can start a session with its own, the orchestrator moves an independent part of the plan there, within the PR limit and when that machine can run the part's checks, and hands over the branch, the plan file, and the facts that are not in it. **An overlap found mid-work**, or in the files almost every change touches (`delivering-changes`, `planning.md` → Overlap with running work): the orchestrator names which PR merges first as soon as it is seen, not when both are ready. Review-round fixes on a PR in review come first whenever a round finishes.
   **The graph drives the schedule.** After every merge and every finished review round, start every task whose dependencies are all merged, up to the PR limit, critical-path tasks first; never leave a free slot idle while a ready task waits. A dependency found during work (a conflict, a shared file the plan missed) is added to the graph at once, with its reason, and the waves and the estimate are recomputed (`core:architect` when it changes more than the order); the status the user sees shows the waves (done, in flight, waiting on which task).
10. **Merge** (squash into the feature branch) per the Merge policy once the review loop has ended. A task merging after another one first merges the fresh feature branch into its task branch and runs the static checks and the tests of the parts both changes touch (a red check, or a conflict outside translations and generated files, means it was not independent: fix it on the task branch; in a critical zone the fix reopens the review loop, so one more verifying round runs before the merge; elsewhere the lead verifies it); delete the task branch when the Merge policy allows it or the user asked. Default policy: report the PR and wait.
11. When `develop` moves: merge `origin/develop` into the feature branch (a merge commit), run the static checks and the tests of the parts it touched, fix conflicts as a task of their own.

## When tests run

Each test run has one owner and one moment; nobody repeats a green run on unchanged code.

| When | Who | Runs |
| --- | --- | --- |
| Before review, once | the author (lead) | static checks, the tests of the touched parts (unit, integration, and E2E files the diff reaches), diff-level mutation; commands, commit, and results go into the PR |
| Review | the reviewer | nothing that is already green in the PR; only what proves a finding. In a critical zone it reruns the touched parts' tests itself (in a light round, those of the fixes) |
| After a fix | the author | static checks and the tests of what was fixed; diff mutation when logic changed |
| Before the merge into `develop` | the lead | the full suite on the merged result: every suite in `CLAUDE.md` → Verification and the coverage gate, on the exact code `develop` will hold |
| After the merge, and for a staging deploy | nobody | nothing again: that code already passed. A deploy runs the static checks and its smoke check |
| Once a day, when `develop` changed, and on every release commit | the orchestrator (scheduled) | every suite there is, the slowest end-to-end ones included |

- **Always before `develop`, never after it.** A feature: one full run at its end (Finish the feature, step 5); its task PRs never run the full suite. The one exception is a documentation-only PR (Markdown and the like; nothing that code, a build, a generator, or a test reads): it merges without a test run.
- **Standalone PRs go in a batch**, owned by one lead: before a lead starts a full run it asks the orchestrator which other PRs of that repository are ready or nearly, other leads' included, and one of them runs the batch for all; several leads each running the full suite on almost the same `develop` is the waste this avoids. Collect the PRs that are ready (review ended, needed approvals given), merge them together on one temporary local branch from fresh `origin/develop`, and run the full suite there once. Green → merge every PR of the batch into `develop`, in the same order, and delete the temporary branch; it is never merged itself. A single urgent PR is a batch of one; do not hold ready PRs for long to fill a batch.
- **Red** → find the PR that causes it. It leaves the batch, or gets the fix on its own branch; then rebuild the batch and run the failed tests and those of the changed parts, not everything again. Repeat the full run only when more than about a fifth of the tests failed or shared wiring (DI, routing, test harness) changed.
- **A flaky test** (fails, then passes on the same code) costs every later run, so whoever hits it fixes the cause at once (`systematic-debugging`), in its own `fix/…` PR when it is unrelated to the current one. Rerunning until green, a longer timeout without a proven cause, or a skip is not a fix; delete the test only when another one guards the same behavior.
- **What was tested is what lands.** Merge fresh `origin/develop` in before the full run and note the tree (`git rev-parse HEAD^{tree}`). Right before merging, fetch again: `develop` moved → no merge; merge it in and run the full suite again (static checks are enough when only documentation, or an app's version number, came in). While a batch runs, nobody else merges into that `develop`: the orchestrator gives the turn to one lead, and what becomes ready meanwhile goes into the next batch. After the last merge `develop`'s tree must equal the noted one; a difference is a full run on `develop` at once.
- **No repeat after the merge.** A deploy looks up the recorded run of its commit's tree instead of running the suite again. No record for that tree (or for one that differs only by documentation and the version number) → the full suite runs before the deploy.
- **The daily run** takes `develop`'s head with every suite. A project may name in Verification its slowest end-to-end suites that a pre-merge run leaves out, except the files the diff reaches; the daily and the release run never leave them out. Every suite already green on that same tree → skipped. Red → the day's first work: the cause is found among the day's merges and fixed before other merges, and a miss that a pre-merge run should have caught gets a line in the process improvements log.
- Record the full run (commit, tree, commands, counts, the PRs in the batch) in each PR's Checks.
- A hotfix into `main` gets its full run before that merge.

## Size XL (several repositories)

- **One plan across every repository**: `core:architect` writes it; an independent critic reviews it before any task starts (`delivering-changes` → Plan).
- **Split** it into L features, one per repository or vertical slice, each with its own feature branch, audit, and QA gate; the XL plan holds their order and milestones.
- **Contract first** in the owner (the shared library or the backend): additive and versioned; every consumer builds against the merged contract.
- **The same feature branch name** in every repository; a **repository order** (shared library → backend → clients) with the shared-library pin bumped in each consumer per wave, never pointing at an unmerged commit.
- **Compatibility and rollout** for old clients, migrations, backfill, and flags (`delivering-changes`, `planning.md` → Compatibility and rollout).
- **A cross-repository journey test** on the local stack (emulators or local services, every client against the real backend) before any audit.
- **Audit per repository, then one cross-repository review** of the seams: contract use, versions and pins, error codes, deploy order, flags.
- **Deploy order** (by `core:devops`): indexes and schema → backend → backfill → clients, each version upward.
- **Tasks**: each a vertical slice from the plan with acceptance criteria and tests written first; the shared contract's fixtures are used by both sides' tests, so a seam drift fails a test.
- **Drift check per wave**: `core:architect` (re-plan mode) reads the merged diff against the XL plan; drift is fixed or the plan is updated on purpose.
- **A milestone and a demo per wave**, walked from scratch by `core:manual-qa` (screenshots or the API scenario) so the work never runs blind for long; the process metrics get one row per L feature plus one for the XL.

## Backend and client

A feature that spans a backend and a client does not wait for the backend: the contract is the line between them.

1. **Contract task first.** The first task PR (in the repository that owns the contract, usually the backend) adds every operation, schema, and error code the feature needs, additive only, each operation `draft` (answering `501` until implemented; `designing-api-contracts`). It ships **contract fixtures**: example responses validated against the contract for each scenario the client shows (success, empty, maximum, each declared error). For a stack without draft operations (for example callables) the contract is the request and response schemas plus the fixtures, and the client code stays behind the feature's flag. The contract PR carries no behavior, so it is exempt from the end-to-end slice rule; over the slice size it is split by flow into several contract PRs, each merged before the client tasks that use it. It goes through the review loop like any task and is reviewed for both sides: can the backend build it, does it carry everything the screens need.
2. **Then in parallel.** Once it merges, backend tasks implement the operations (`draft` → `stable`), and client tasks regenerate the client from the merged contract and build against a mock backend made from the fixtures (the stack skill, for example `flutter:mocking-backend-for-tests`). Client unit, widget, and end-to-end tests run on the mocks. A client task and the backend task for the same operation are independent once the contract merged (step 9); the PR limit covers both repositories. Client code for a draft operation stays behind the feature's flag; the client's contract sync after a backend task flips an operation to `stable` is the signal that it is real, and the flag turns on only after the integration pass.
3. **Contract changes found later.** The backend work finds a missing field or a wrong shape: a small contract PR (additive, fixtures updated) first, then a small client follow-up PR that regenerates and updates the mocks. Never edit generated code or fixtures toward a guess, and never let the two sides drift: the fixtures are the only source the mocks use.
4. **Integration pass before the audit.** When every operation the feature uses is `stable` on the backend feature branch, run the client against the real backend locally (or on a preview): the same end-to-end scenarios the mocks covered, then a capture of real responses compared with the fixtures. A mismatch is a defect: fix the side that breaks the contract, with a regression test, and correct the fixture through a contract PR if the contract was wrong. The pass is recorded in the client's feature PR: the scenarios run, the captures compared with the fixtures, and each mismatch with its fix PR. Only then the final audits (Finish the feature); the backend feature lands in `develop` first.

## 4. PR description

```markdown
## Summary
<Requirement IDs, if the project uses them.> <What changed for the user, in one to three lines.>

## Tests
- Added: <test files or cases, adversarial ones first>
- Red run (commit <sha>): `<command>` — <N failed>, <first failing lines>
- Green run (commit <sha>): `<command>` — <N passed>, coverage <x>% (gate <y>%)
- Mutation: the diff-level line with its file count and commit (`running-mutation-tests` → Record) or an area's score with its base; tests added for survivors; accepted survivors with their reason; survivors on unchanged lines as follow-ups (or "no logic changed")

## Checks
- `<command>` (commit <sha>) — pass, one line per suite the diff reaches, browser and end-to-end included

## Decisions
- <choice> — <why> (ADR: <link>, when lasting)

## Docs to sync
- <spec, mockup, or document outside the repository> — <what changes> (or "none")

## Migration and rollout
- Old readers and writers (app versions, tabs, jobs, repositories, stored documents) and how each keeps working; expand / contract steps; backfill (dry-run count, resumable); deploy order; flag; rollback per step (or "no contract, schema, or stored-data change")

<Every section the project's CLAUDE.md or rules require, for example Load or Compliance.>

## Manual QA
<Feature PRs only: one line per round: commit, verdict, findings with their fix PRs; then the demo (closing-round screenshots per journey, the commit they ran on) and the «Later» list.>

## Review
<One summary line per round (`running-review-loop` → Threads and the round summary); the findings live in the PR's review threads.>
```

Silenced checks (`delivery` rule → Checks) are listed under Checks with their reason.

### Required sections: Load and Compliance

A project turns these on in `CLAUDE.md` → Project facts → Required PR sections (with its load profile, performance targets, and markets). When on, every PR has the section; a PR that does not touch its subject writes one line (`Load: no change`, `Compliance: no change`).

- **Load** — for a change to requests, polling, queries, endpoints, jobs, payloads, images, local storage, or background work: what it costs on the project's load profile and where it breaks first. Check the usual bottlenecks: requests per screen or per call (no N+1), polling intervals and jitter, payload and page sizes (no unbounded lists), hot queries and their indexes (`EXPLAIN` on realistic data), locks and long transactions, fan-out (one event → many sends or rows), queue backlog and job duration, calls to external providers, work on the UI thread, memory and battery in the background, bundle size and first load. A performance concern or trade-off (a slower query accepted, a new hot path, a raised limit, a new cache) is agreed with the user before it is implemented.
- **Compliance** — for a change to personal data, stored or cached data, logging, retention, a data flow, a third-party SDK or provider, device permissions, consent or notices, user-visible copy, or an automated decision visible to a person: for each market the project runs in, what data is collected and why (minimization), consent and notices before collection, where it goes and which provider receives it, where it is stored and for how long, monitoring rules, automated decisions, and the mandatory interface language. A new provider or SDK that receives personal data needs the user's go-ahead. A case the project's legal analysis does not answer is not decided by the agent: it goes to the user (and their list of questions for lawyers), and the change waits or ships behind a flag that stays off in the affected markets.

## 5. Finish the feature

The order is fixed: big tasks merged → one pass of small fixes → audit → manual QA gate → full test run → closing QA round and demo on the head → merge. The feature is verified on its own branch, locally (or on preview or staging only when `CLAUDE.md` → Project facts → Environments allows a branch there); `develop` gets it only after the gate.

1. All tasks merged, then the small findings collected on the way fixed in one pass (`running-review-loop` → Known issues); merge `origin/develop` into the feature branch; static checks, the tests of the parts that merge touched, and area-level mutation runs of every touched area on the merged result (`running-mutation-tests` → Levels; scores into its README). Measure the rules a typical task loads in each repository the feature changed (`scoping-project-rules` → Measure before) and put one line in Checks: KB on `develop` → KB on the feature branch, against the budget. Over it → a tech-debt row, and the trimming is its own documentation PR after this feature lands (`scoping-project-rules`), never part of the audit. When the feature changed the structure, `core:architect` (Architecture mode) compares the code map with the merged code, and its document fixes go into the feature branch.
2. Open the feature → `develop` PR: the summary of all tasks (one line each with its PR link), the journeys, the checks, and empty «Manual QA» and «Review» sections.
3. **Final audit** with `running-review-loop` (feature audit mode) until it ends on checklist items 1–5; its demo item waits for the gate. Fixes land as task PRs into the feature branch or as new commits on it; round 1 reads the whole diff, later rounds the fix commits and the open threads (`running-review-loop` → Light rounds).
4. **Manual QA gate** (user-visible features; backend-only work runs the API scenario instead): brief `core:manual-qa` with the journeys, the acceptance criteria, the approved UX spec, the PR head commit, the environment, what it may do, and scratch and screenshot folders. It brings the app up itself and walks every journey from scratch, frame by frame.
   - **FAIL** → the round's blockers and majors are fixed as one batch, one fix task PR per area into the feature branch: for each a failing screen-consistency test of what the screen showed first, then the fix; one review loop per PR. Fix tasks run in parallel by `core:developer` while `core:manual-qa` goes on with journeys the fixes do not touch (independence as in Per task, step 9). Minors go to a «Later» list in the PR, not into fixes now; the report's ideas go to the user, best first. After the fixes merge, the audit runs one verifying round over the commits since its last round, then a `core:manual-qa` recheck round on the new head.
   - Repeat until a round has no open blocker or major, then the full test run (step 5) and the **closing round**: every journey again from scratch on the final head (a first round that walked every journey on the head and found none counts as closing). Its screenshots also go to `core:ux-designer` in review mode against the approved spec; a deviation it marks major is a finding like any other.
   - Record each round in «Manual QA»: round, commit, verdict, findings with their fix PRs. Escalate to the user when a finding returns after its fix or round 3 still fails.
5. **Full test run**, once: the full suite and the coverage gate (When tests run) on the head, when the audit ended and no QA blocker or major is open, before the closing round. A red test is fixed like a QA finding. When the first QA round is likely to be the closing one, run it before that round. **Demo** = the closing round's screenshots per journey, stamped with the commit they ran on, attached to the PR (or the API scenario with requests and responses for backend-only work). The demo commit must equal the PR head at merge: any later commit, a merge of `develop` included, makes it stale and needs a new closing round. One more audit round after the gate checks this and the fixes (`running-review-loop` → Feature audit).
6. **Merge** by squash (one commit on `develop` per feature), per the Merge policy (a project may require the user's OK on the demo first); for two repositories the integration pass (Backend and client) has run and the backend feature lands first. Default policy: hand off and wait.
7. **Handoff**: the PRs (one line each), what was verified and how, the review and QA record, tech debt and the «Later» list, risks, anything not verified.
8. **After the merge**: a bug found in the feature on `develop` is a `fix/…` PR as usual, and also a hole in the gate: look for the same kind of problem on the other screens, and add the journey or detour that would have caught it to the feature's spec, and a line to `CLAUDE.md` → Project facts → Manual QA or the stack skill's Gotchas. More than three such fixes for one feature → tell the user the gate leaked and why.

9. **Process metrics**: right after the merge, append one row to the repository's process metrics log (`CLAUDE.md` → Project facts → Process metrics; default `docs/process-metrics.md`): feature, merge date, agent-kit version and commit, estimate vs actual wall time, wall time per stage (plan, build, review, QA, deploy, waiting on the user) and rework loops per stage, tokens and cost (`plugins/core/scripts/token-usage-report.sh` over the feature's days), review rounds per task and audit rounds, P0/P1 found in review vs found after the merge (QA, the user, production), post-merge fixes, re-plans, questions to the user after the plan (planning misses), known issues opened and closed, and the root stage of every P0/P1 from review or after the merge (counts for plan missed it / development / review missed it). Each later bug found in the feature updates its row.

## Process retro

The kit improves itself through this loop: measure, propose, the user decides, apply, measure again. `core:process-analyst` does the looking; its file has the method, the report, and the improvements log.

- **When**: weekly while work runs, scheduled by the orchestrator (a scheduled task or session where the environment has one). Sooner on a signal: the user complains about speed or quality or asks how to work better, the same delay or miss happens twice, or an epic ends far over its estimate. No work at all since the last retro (no merges, open PRs, or commits) and no signal → skip it and say nothing.
- **Brief** `core:process-analyst`: the repositories, the period, the folder with status files, plans, and decisions, the deploy log, the improvements log, the process metrics, estimate, and architecture lessons logs when they exist, facts from project memory with the user's complaints in their words, the output folder. It measures from pull requests and git history, so a missing log never stops it. An urgent finding goes to the lead it concerns at once.
- `core:architect` (Architecture mode) compares the code map with the code when the structure changed since the last retro.
- **The user gets** one message: the verdict line, what the earlier improvements brought, and at most three proposals, each to be decided from the message alone, with a recommendation; then the decisions log's `for review` rows in one list: confirmed → status `confirmed` and, when it is a standing rule, a line in the repository's rules or the kit; rejected → an undo task.
- **Apply only what the user approves**, one change per proposal so that its effect can be measured; record the decision and the commit in the improvements log, and tell running leads the changed rule. Following a rule that already exists needs no approval: remind the lead at once.
- An improvement that did not move its number is undone or reworked at a later retro. The kit gets rules removed as well as added.

## 6. Release and hotfix

Branch names, environments, and whether preview exists come from `CLAUDE.md` → Project facts (`delivery` rule → Environments). Every step here that pushes, tags, or deploys waits for the user unless the Merge policy says otherwise; a production deploy always does.

- **Release**: `develop` is green on staging (staging tests and the feature demos passed there) and a full mutation run (`running-mutation-tests` → Levels) refreshed every area's score. Open `develop` → `main`, merge with a merge commit, tag `vX.Y.Z` on `main`. After the user's manual approval, promote the backend and web images that passed staging without rebuilding; app builds are built per environment from the tagged commit and go out as a staged rollout where the store supports it, stopped when crash or error rates rise. A client release that calls new operations ships only after the backend release that makes them `stable` is deployed to production, or with their flag off until it is.
- **Live smoke** (when `CLAUDE.md` → Verification has one): a small manual suite against staging that proves the real paid providers are configured and wired (one cheap call each: an OTP to a team test number, one push to a test device, a storage put / signed get / delete, one AI call on a tiny input). Run it by hand before each production release, after a provider, key, region, or bundle id change, and once per new environment; never from a hook, a schedule, or another target. It counts its calls and stops at the project's spend cap; staging keys have provider-side limits. The result goes into the release PR.
- **Deploy** (backend): migrations run as their own step before the code and abort the deploy on error; they are forward-only and expand / contract, so the previous code works with the new schema and a rollback never needs a down migration. A new feature ships behind a flag, turned on for one pilot first. Deploy outside the project's peak windows (`CLAUDE.md` → Project facts → Environments) and never with an open critical incident. After the deploy: the smoke scenario, then a watch of errors, latency, and job lag; the project's thresholds roll it back.
- **Rollback**: redeploy the previous image, or turn the feature's flag off. Broken data: stop the writing feature with its flag, then a fixing migration forward; never hand-edit production rows or rewrite append-only records (corrections are new entries). A mobile release cannot be rolled back: stop the staged rollout, turn the feature off, ship a fix, and raise the minimum supported version only once the fix is live in every store.
- **Hotfix**: cut `hotfix/<verb>-<what>` from `main`; tests first as for any task; one PR into `main` with the review loop; squash it (so the red-tests commit never lands on `main`) and tag the next patch (for example `v1.4.2` → `v1.4.3`); deploy after approval. Then merge `main` into `develop` at once (a merge commit) so the fix is not lost by the next release.
