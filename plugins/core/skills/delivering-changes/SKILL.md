---
name: delivering-changes
description: "Lead workflow from request to reviewed branch: size, plan, tests first, delegate, verify, review. Use before coding any change touching several files or a review zone."
---

# Delivering changes

**North star: right the first time.** The ideal run is one input, every question settled up front, then design, build, verify, and release once, with zero rework. Quality is built in upstream: the lead and the `Plan` agent apply the checklists while planning (design checklist, compatibility, `minimal-change` → No slop), the developer while coding, and the reviewer and QA only verify. Every stage aims to leave the next one nothing to find; a finding at review or after the merge is a miss upstream, tagged with its root stage in the process metrics (`shipping-feature-branch` → Process metrics).

The main session is the **lead**: it plans, talks to the user, delegates, verifies, and commits. Project specifics — verification commands, review zones, integration branch, apps, test accounts, Merge policy — come from `CLAUDE.md`. Branches, slices, review rounds, and merging follow the `delivery` rule.

## 0. Size the task

State the size and the estimate in the first line of the plan; the user may change the size. Take the largest row any criterion reaches.

| Size | Criteria | Who takes part |
| --- | --- | --- |
| **S** | One file, up to ~50 changed lines; a copy change, a small fix, or a question; no new state or screen | Lead alone (a UI problem the user reported: `core:ux-designer` in fix mode first, Plan below). A bug fix still starts with a test that reproduces it where a suite exists (TDD). Verify with the edit hook and the one relevant test. No plan, no commit unless asked; if the change becomes a PR, `running-review-loop` → How much review applies. |
| **M** (default) | One PR within the slice size (`delivery` rule → Slices); one user-visible behavior on at most one screen or one operation; clear design; no contract or persisted-schema change used by another repository | Lead + `core:developer`. Per-subtask `core:reviewer` only in a review zone; the PR gets the review its risk needs (`running-review-loop` → How much review). One `core:manual-qa` pass at the end if UI changed. One branch (`task/…` into a feature branch or `develop`, or `fix/…` / `docs/…` into `develop`), one PR. |
| **L** | Any of: more than one PR of work; more than one user flow or screen; a contract, persisted schema, or stored-data change; a rewrite of behavior users already rely on in several places; more than one repository | As M, plus a planning exploration with the built-in `Plan` / `Explore` agents. A feature branch with one task PR per task, user journeys in the plan, a final audit, and the manual QA gate: `shipping-feature-branch`. |
| **XL** | Genuinely large system-wide work: several user flows across the backend, clients, and shared libraries together with a contract or persisted-schema change that needs a migration. Touching several repositories alone does not make it XL: a small change across repositories stays M or L | As L, run as several coordinated L features (`shipping-feature-branch` → Size XL).

**Estimate**: per task (PR) a wall-clock range for the model that will do it (Choose the model below), review rounds included; which tasks run in parallel (for L, the waves and critical path of the task graph: `shipping-feature-branch` → Plan the feature); the total from the critical path with the parallel cap, the audit and the QA gate, never the sum of tasks (working agreement → Communication). Base every number on the **estimate log**: the project's record of past tasks (`CLAUDE.md` → Project facts → Estimate log; default `docs/estimates.md`), one row per merged task: date, task, size, model, estimate, actual wall-clock, review rounds, blocking and other findings, why it differed. Take the actuals of similar rows for the same size and model, not a guess; after each merge append the row, and when actuals keep missing the estimate for a kind of work, correct the next estimates by that factor. No similar rows yet: say so and give a wider range. Work longer than 1–2 weeks is split into several features.

## 1. Plan (M, L)

- Before planning, check that no other session, open PR, or branch in flight changes the same scope (files, module, contract operation, migration); if one does, help it land first (review, fix, merge) or wait, never build on top of unmerged work.
- Check **project readiness** (`adopting-agent-kit` → Project readiness): a missing or stale piece the plan relies on is fixed in the same PR.
- Read the repository's **code map** first (`CLAUDE.md` → Code map: modules, where things live, key data flows); a change that moves structure updates it in the same PR.
- Use plan mode. Read the code you will change yourself — you review against it later. Broad "where is X" searches go to `Explore`; for L, a `Plan` agent may map the area first. Both start without `CLAUDE.md` (`Plan` gets the kit and repository rules), so the brief carries the project facts they need.
- Split into **subtasks**, one commit each: one purpose, usually one layer or feature piece, typically under ~300 changed lines, ordered so every commit builds and passes (contract and data → repository → state and UI → polish). The one exception is the red-tests commit that opens a task PR: the only failing commit, and it never lands outside its PR.
- Per subtask: files and the neighbor to copy, **acceptance criteria** (observable behavior), **test cases** from the implementation's state machine, and whether it touches a review zone.
- **UI goes through `core:ux-designer` first**: any M or L task that adds or changes a screen, a flow, a screen state, the action layout, or user-visible copy is designed before it is planned. Brief it with the request, the spec and criteria, the platforms, the screens touched (screenshots of today when you can make them), the project's UI skill, and an output folder. Its "Data the design needs" items that are new go to a technical check (a built-in `Plan` agent briefed with the backend and client code they touch: migrations, indexes, queries, load, client sync), and the verdicts go back to the designer for at most two rounds. The approved UX spec and mockup are part of the plan; the user approves UX together with the plan, the open disagreements and new behavior included. Only S changes the user did not report as a problem (a copy fix, a spacing fix) skip it and follow the project's UI skill (`CLAUDE.md` → Project facts) or the neighboring screens.
- **A UI problem the user reports goes to `core:ux-designer` before any code**, at every size, S included: how something looks, moves, is laid out, or reads ("the tabs jump", "I don't get this screen"). The designer decides the solution; the lead does not improvise one, and checking the finished code is not a substitute.
  - **Small fix** → the designer's *fix mode*: a short spec, no mockup and no technical round. Brief it with the user's words, screenshots or a recording of the problem, the screen's code, and the project's UI skill; put several reports about one area into one brief.
  - The designer says it is bigger than a fix (a flow, a new state, several screens) → the full design above.
  - The developer builds from the spec; the designer checks the result on screenshots (frames for motion) before the PR merges.
  - **The user found what a check should have caught** (QA, a design audit, a review): find out why it was missed (never looked at, looked at without a verdict, no rule), add the missing rule to that check in the kit or the repository in the same turn, and look for the same kind of problem on every other screen, not only the reported one. Tell the user the reason in a sentence.
  - Skip the designer only when nothing is left to decide: the user named the exact result ("make it 16", "write X"), or the approved spec already defines it and the code does not match.
- **Cost and load go through `core:cost-analyst`** when the change adds or changes a billable path: a new endpoint, query, job, poll, fan-out, stored media, or paid-provider call, or a design choice between options with different running costs. Brief it with the plan or UX spec, the touched code, the project's load profile, providers and plans, and an output folder. Its verdict (monthly delta at the profile and ×10, cliffs, the recommended cheaper option) is part of the plan, and a delta above the project's budget or a new paid provider is approved by the user with the plan. Its Cost section goes into the PR's Load section.
- **Compatibility and rollout** apply when the change touches an API contract, a stored schema or stored data, a shared module, a queue or job payload, or a deep link. The plan then gets a migration plan:
  - **Who runs old code during and after rollout**: released app versions down to the minimum supported one (store apps update late or never), open web tabs, queued jobs and tasks, other repositories, and documents written by every past version.
  - **Steps (expand / contract)**: the server first accepts both shapes, then clients move, and the old shape is removed only after nobody sends it.
  - **Backfill** of existing data: idempotent, resumable, batched, with a dry run that counts what it will change, and its cost and duration at the real data size.
  - **Deploy order** across repositories (for example indexes → backend → backfill → clients), with a flag where behavior must stay off until every part is live.
  - **Rollback** at each step, and when the contract step is safe.
  - **Tests**: old documents read by the new code, old requests and old clients against the new server (the stack's testing skill: old app versions, migrations on realistic data).
  - Anything that cannot stay compatible is an "ask first" item: give options and recommend one.
- **Design right the first time** (M, L):
  - Read the repository's architecture lessons log first (`docs/architecture-lessons.md` unless `CLAUDE.md` names another).
  - The plan answers the **design checklist**: one source of truth for each piece of state; who owns it and who derives from it; failure modes and retries; concurrency (two tabs, two users, a retried request); screen truth (every place a value is shown agrees); migration and old clients (above); cost and load (above).
  - **Pre-mortem**: "this failed in review round 3 — why?" Write the likely reasons and build the answers into the plan.
  - **Riskiest unknown first**: prove it with a tiny spike or test before the task waves start; a failed spike changes the plan, not the code.
  - **Independent critic**: a fresh `core:reviewer` (or `Plan` agent) reviews the plan against the checklist before any task starts; its blocking points are answered in the plan.
  - Every re-plan or design flag from an audit adds one line to the lessons log: the mistake and the rule that would have caught it.
- **Owner inputs needed**: every question for the user goes into the plan, before work starts: access, keys, accounts, paid services, product decisions, open choices (each with a recommended option). The list is settled with the plan; after that the work runs on its own. A new question mid-work is an exception, and the process retro counts it as a planning miss.
- **Preflight** before the first task: one quick pass (minutes) that proves every access the plan needs, without side effects — check the ability to act, not the action: push permission and auth status, deploy tooling present with valid credentials (a list or token check, never a real deploy or version bump), read access to logs and the database, API keys valid, the browser and emulators or simulators start, the test commands run. A failure is fixed or added to Owner inputs; never start with a known blocker.
- Docs: a subtask that changes documented behavior includes the spec update; a choice between real alternatives that is expensive to reverse includes an ADR (`recording-decisions`).
- Ask first about anything under "When to ask" in the working agreement or `CLAUDE.md`.
- Exit plan mode with the plan: size, branch name, subtasks, criteria, review zones, questions. **Approval authorizes creating the branch and committing each finished subtask to it.** Push, PR, and merge stay with the user unless `CLAUDE.md` → Project facts → Merge policy hands them to the agent (`delivery` rule → Merge policy).

## 2. Per subtask

1. **Tests first** where a suite exists: write or delegate them (adversarial cases before the happy path), run them, confirm they fail for the right reason. In the PR's first subtask the first commit holds only the failing tests; later subtasks still write tests first but commit them together with the code; in a typed stack add compiling stubs (bodies that throw not-implemented) so the analyzer and pre-commit hook pass and the tests fail at runtime. Keep the red run summary for the PR description.
2. **Delegate** to `core:developer` on the model the plan chose (Choose the model below), with the brief for that model. Every brief: goal (one sentence); files with the neighbor to copy; **what you already read** — paths, line ranges, the key facts — so it does not re-explore; acceptance criteria; tests (given ones must not change) and the command that proves them; out of scope, including later subtasks. The developer already gets the kit rules at its start — do not paste them into the brief. Subtasks on disjoint files may run in parallel; verify and commit them one at a time. Update the epic's status file before each launch and when an agent ends, and run agents in the background (`hourly-status.md` in this folder).
3. **Verify yourself**: `git diff` of the subtask (not whole files), against criteria, plan, and rules; the narrowest commands from `CLAUDE.md` → Verification, failing lines only. A developer's "tests pass" is not evidence. Two failed rounds with the developer → fix it yourself.
4. **Review zone** → `core:reviewer` with the brief, criteria, and changed files — not your conclusions. Address every Must-fix.
5. **Commit**: only the subtask's files (check `git status`, leave the user's unrelated work alone); imperative subject saying what changed, body with why; follow the repository's message style and any required attribution. A failing subtask is never committed; the red-tests commit in step 1 is the only exception.
6. Continue with the next subtask. Stop only for a "When to ask" question, an unresolvable failure, or a plan that no longer matches reality — then show the updated plan.

## Choose the model

The plan names a model per subtask (and per task for L). The cheapest model that can finish on the first try wins: a retry or an extra review round costs more than the price difference. Every model gets everything it needs to succeed; what changes is how much the brief decides for it.

| Model | When | The brief adds |
| --- | --- | --- |
| **Haiku** | Mechanical work with no decision left: renames, imports, localization keys, boilerplate from a named neighbor, a fixture or mock from a given shape, a known one-line fix | Every file and the exact edit in each (before → after, or the template with the values to fill); the exact commands to run and their expected output; known pitfalls of this area (the generator to re-run, the formatter scope, the test that is flaky); "stop and report if anything differs from this brief". |
| **Sonnet** (default) | Design decided: one behavior on a known layer, a bug with a known root cause, tests to a given list | The full spec: the UX spec and mockup for UI (`core:ux-designer`), the contract or data shape, the neighbor to copy for each new file, the given tests (or the exact test cases) and their red run, the edge cases to handle, the review zone and what reviewers will check there. |
| **Opus** | The design is not settled, or a critical zone (`CLAUDE.md` → Project facts → Critical zones; money, auth, migrations, concurrency), or a bug without a known cause, or a subtask that failed twice on a lower model | The goal, the constraints, what was tried and why it failed; it may propose the design, which the lead checks before code. |

- A project may pin the developer model in `CLAUDE.md` → Project facts; without a pin, choose per subtask. Name the reason for a model above the default in the plan.
- Two failed rounds on a model → move the subtask up one model (or fix it yourself), and add the missing piece to the brief template of that kind of work so the next one succeeds lower.
- Reviewers (`core:reviewer`), `core:manual-qa`, `core:ux-designer`, and planning stay on their defined models: the quality gates are not where tokens are saved.
- Token use per model and per session: `plugins/core/scripts/token-usage-report.sh [days]` (reads local session logs, spends no tokens).

## 3. Finish

1. **UI changed** → one `core:manual-qa` pass over the changed flows and their neighbors on the branch head, local by default (brief: the journeys, the commit, the environment, what it may do, scratch and screenshot folders). Its blockers and majors go through the subtask cycle as new commits, each starting with a failing test of what the screen showed; minors go to the PR's later list; `core:manual-qa` re-checks only the fixed findings. Scenarios that broke or easily could → E2E tests via `core:developer`. For L, the full gate is `shipping-feature-branch` → Finish the feature.
2. **Own check**: the static checks and the touched parts' tests from `CLAUDE.md` → Verification, once, on the branch against the PR's base (`develop` or the feature branch), then the diff-level mutation run on the changed lines once their coverage is full (`running-mutation-tests` → Levels; tests for real survivors go through the subtask cycle), and a read of the whole diff. This is the lead's check, not a review; the independent review is the loop in step 3 (round 1 replaces a separate `reviewing-branch` pass). Fix findings as new commits; do not rewrite reviewed history unless asked.
3. **PR and review loop**: under a project Merge policy, push and open the PR; under the default policy, do that only when asked. The description follows `shipping-feature-branch` → PR description. The review loop with `running-review-loop` runs either way — on the PR, or on the finished branch with the record in the handoff when there is no PR. Before a merge into `develop` the full suite runs once, for a batch of ready PRs together (`shipping-feature-branch` → When tests run). Merge per the Merge policy (task and standalone PRs squash). While the PR is in review, further tasks may run in parallel when independent of every task in flight; a dependent one waits until the PR it depends on is merged (`shipping-feature-branch` → Per task, step 9).
4. **Handoff**: commits (one line each), the PR and its review summary, specs and ADRs touched, what was verified and how, risks, anything not verified.

## Definition of done

A change is done when every line holds (the PR states each):

- Requirement IDs named (when the project uses them); every acceptance criterion covered by a test that failed first (the red run); every new screen state has its golden or snapshot where the stack uses them.
- Edge cases, boundaries, and odd combinations tested (`architecture-principles` → Test-Driven Development); coverage at the project gate and never lower than the base; a diff-level mutation run on the pushed head, every survivor on a changed line killed, excluded as noise, or recorded with its reason, every changed logic file in an area (`running-mutation-tests` → Levels).
- Generated code in sync with its inputs (the contract, schemas, translations); the touched parts' tests passed before review and, for a merge into `develop`, the full suite once before it, each stated with its command and commit (`shipping-feature-branch` → When tests run).
- Every section in `CLAUDE.md` → Project facts → Required PR sections filled (or "no change"); concerns there agreed with the user before implementation.
- The review loop ended (`running-review-loop`): no unresolved thread.
- The repository's rules, specs, and README updated in the same PR; docs outside the repository that need the same change listed.
- Within the slice size, or the reason it is larger stated.

## Token discipline

The working agreement's Token discipline applies. In this workflow: subagents get the brief, not the conversation, so the brief carries what you already read; the full suite runs once, before the merge into `develop`.

## Gotchas

- A subagent brief that tells it to merge its own PR is refused by permission checks and surfaces a confusing prompt to the user. A subagent never merges: push, PR, and merge follow the Merge policy (`delivery` rule), and under the default policy they wait for the user.
- Parallel subagents that share a scratch folder overwrite each other's scripts and results: give each one its own subfolder in the brief.
- A test that only covers a fresh start misses most real bugs: run the change through the state transitions a user hits (the previous flow ended, the app restarted mid-flow, a permission denied, the screen left open in the background) and in the user's real order.
