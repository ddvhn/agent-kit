---
name: delivering-changes
description: "Lead workflow from request to reviewed branch: size, plan, tests first, delegate, verify, review. Use before coding any change touching several files or a review zone."
---

# Delivering changes

**North star: right the first time.** The ideal run is one input, every question settled up front, then design, build, verify, and release once, with zero rework. Quality is built in upstream: `core:architect` applies the checklists while grooming the task (`planning.md`), the developer while coding, and the reviewer and QA only verify. Every stage aims to leave the next one nothing to find; a finding at review or after the merge is a miss upstream, tagged with its root stage in the process metrics (`shipping-feature-branch` → Process metrics).

The main session is the **lead**: it has the task groomed, talks to the user, delegates, verifies, commits, and merges for one epic. With several epics, the project's **orchestrator** (the coordinator, or the lead when there is none) decides what runs at once: the PR limit, the heavy test runs per machine, the order across epics. `core:architect` proposes, it never schedules. **Every subagent starts in the background** and the lead ends its step, so messages and the hourly status get through. Project specifics — verification commands, review zones, integration branch, apps, test accounts, Merge policy — come from `CLAUDE.md`. Branches, slices, review rounds, and merging follow the `delivery` rule.

## 0. Size the task

The lead sizes the request to decide whether it needs grooming; the architect confirms the size while reading the code. The size and the estimate are the first line of the plan; the user may change the size. Take the largest row any criterion reaches.

| Size | Criteria | Who takes part |
| --- | --- | --- |
| **S** | One small behavior, fix, or copy change, or a question; up to ~50 handwritten lines (tests, translations, and generated files not counted); no new state or screen; no contract or stored-data change; outside critical zones | Lead alone (a UI problem the user reported: `core:ux-designer` in fix mode first, Plan below; other UI changes follow the project's UI skill or the neighboring screens). A bug fix still starts with a test that reproduces it where a suite exists (TDD). Verify with the edit hook and the relevant tests. No plan, no commit unless asked; if the change becomes a PR, `running-review-loop` → How much review applies. Only the look changes (a button moved or bigger, a gap fixed) → the short path: `running-review-loop` → Cosmetic changes. |
| **M** (default) | One PR within the slice size (`delivery` rule → Slices); one user-visible behavior on at most one screen or one operation; clear design; no contract or persisted-schema change used by another repository, except one additive optional field with one consumer (one PR per repository, with Compatibility and rollout) | Lead + `core:architect` (one short pass) + `core:developer`. Per-subtask `core:reviewer` only in a review zone and only when the PR has several subtasks; the PR gets the review its risk needs (`running-review-loop` → How much review). One `core:manual-qa` pass at the end if UI changed. One branch (`task/…` into a feature branch or `develop`, or `fix/…` / `docs/…` into `develop`), one PR. |
| **L** | Any of: more than one PR of work; more than one user flow or screen; a contract, persisted schema, or stored-data change (beyond the M exception); a rewrite of behavior users already rely on in several places; more than one repository with real work in each | As M, plus an independent critic of the plan. A feature branch with one task PR per task, user journeys in the plan, a final audit, and the manual QA gate: `shipping-feature-branch`. |
| **XL** | Genuinely large system-wide work: several user flows across the backend, clients, and shared libraries together with a contract or persisted-schema change that needs a migration. Touching several repositories alone does not make it XL: a small change across repositories stays M or L | As L, run as several coordinated L features (`shipping-feature-branch` → Size XL).

**Estimate**: per task (PR) a wall-clock range for the model that will do it (Choose the model below), review rounds included; which tasks run in parallel (for L, the waves and critical path of the task graph: `shipping-feature-branch` → Plan the feature); the total from the critical path with the parallel cap, the audit and the QA gate, never the sum of tasks (working agreement → Communication). Base every number on the **estimate log**: the project's record of past tasks (`CLAUDE.md` → Project facts → Estimate log; default `docs/estimates.md`), one row per merged task: date, task, size, model, estimate, actual wall-clock, review rounds, blocking and other findings, why it differed. Take the actuals of similar rows for the same size and model, not a guess; after each merge the lead notes the actuals in the epic's status file and commits the rows with the next PR of that repository, and when actuals keep missing the estimate for a kind of work, correct the next estimates by that factor. No log or no similar rows: take three to five similar merged PRs (from the branch's first commit to the merge, gaps of several hours without commits left out), name them, and give a wider range. Work longer than 1–2 weeks is split into several features.

## 1. Plan (M, L, XL)

`core:architect` grooms every M, L, and XL task before any code; the lead does not plan them alone. The procedure, everything a plan must cover, and its format are in `planning.md` in this folder: the architect works by it, the lead opens it only to check a plan. These skip it: S; a task already groomed as part of a larger plan that still matches `develop`; fixes from a review, audit, or QA round; the pass of small findings; a contract follow-up of a groomed feature; a hotfix with a proven cause. For them the architect is called only when the fix needs a design decision.

1. **Brief the architect**: the request in the user's own words, the size you expect, specs and screenshots, the repositories, the **running work** (every open PR and branch, and the plan and status files of other leads), the PR limit and what it counts, how many heavy test runs one machine takes, facts from project memory that bear on it, and the path of the plan file (`plans/<epic>.md` beside the status files, `hourly-status.md`; without a shared folder, your scratch folder, and the plan's Touches list goes to the orchestrator). When the request clearly needs a designer (a reported UI problem, a new screen), call `core:ux-designer` first and put its spec into the brief: that saves a round.
2. **Act on the verdict**:
   - `NEEDS INPUT` → call the specialists it names (`core:ux-designer`, `core:cost-analyst`, `marketing:marketer`, `core:devops`) with its briefs, put its blocking questions to the user in one message, then call it again with the results and the same plan file. At most two such rounds; what is still open goes to the user with a recommendation.
   - `NOT READY` → take the reason and its recommendation to the user; other work goes on.
   - `READY` → check it (next step). A plan may be ready in part: start the tasks it marks ready, the rest waits for what it names.
3. **Check the plan yourself**: read the code it names, since you review against it later (broad "where is X" searches go to `Explore`, which starts without `CLAUDE.md`: put the facts it needs into the brief); every row of its coverage table is answered; no task starts with a blocking question or beside work it overlaps. For L and XL, and for any task in a critical zone, a fresh `core:reviewer` then reviews the plan as an **independent critic** against `planning.md`; the architect answers its blocking points in the plan before any task starts.
4. **Approval**: show the user the plan: size, estimate, branch name, tasks, criteria, review zones, UX (the spec, the mockup, and everything under its "Needs the user's OK"), cost, questions, assumptions. **Approval authorizes creating the branch and committing each finished subtask to it.** Push, PR, and merge stay with the user unless `CLAUDE.md` → Project facts → Merge policy hands them to the agent (`delivery` rule → Merge policy).
5. **Preflight**: run the plan's access checks before the first task; a failure is fixed or becomes a question, never a known blocker you start with.
6. **While it runs**: the orchestrator decides what runs and when; the plan is its map. Ask the architect again (question mode) instead of improvising a design, and for a re-plan when the work stops matching the plan (its Re-plan mode lists when). A re-plan's line for the lessons log goes into its first commit. After each merge note the task's actuals (Estimate above).

**A UI problem the user reports goes to `core:ux-designer` before any code**, at every size, S included: how something looks, moves, is laid out, or reads ("the tabs jump", "I don't get this screen"). The designer decides the solution; the lead does not improvise one, and checking the finished code is not a substitute.

- **Small fix** → the designer's *fix mode*: a short spec, no mockup and no technical round. Brief it with the user's words, screenshots or a recording of the problem, the screen's code, and the project's UI skill; put several reports about one area into one brief.
- The designer says it is bigger than a fix (a flow, a new state, several screens) → the full design (`planning.md` → Specialists).
- The developer builds from the spec; the designer checks the result on screenshots (frames for motion) before the PR merges.
- **The user found what a check should have caught** (QA, a design audit, a review): find out why it was missed (never looked at, looked at without a verdict, no rule), add the missing rule to that check in the kit or the repository in the same turn, and look for the same kind of problem on every other screen, not only the reported one. A cosmetic fix does not wait for this: it ships first, the rest follows as its own work. Tell the user the reason in a sentence.
- Skip the designer only when nothing is left to decide: the user named the exact result ("make it 16", "write X"), or what to change ("bigger", "move it left", "these gaps differ") and the project's grid and tokens leave one sensible value, or the approved spec already defines it and the code does not match.

## 2. Per subtask

1. **Tests first** where a suite exists: write or delegate them (adversarial cases before the happy path), run them, confirm they fail for the right reason. In the PR's first subtask the first commit holds only the failing tests; later subtasks still write tests first but commit them together with the code; in a typed stack add compiling stubs (bodies that throw not-implemented) so the analyzer and pre-commit hook pass and the tests fail at runtime. Keep the red run summary for the PR description.
2. **Delegate** to `core:developer` on the model the plan chose (Choose the model below), with the brief for that model. Every brief: goal (one sentence); files with the neighbor to copy; **what you already read** — paths, line ranges, the key facts — so it does not re-explore; acceptance criteria; tests (given ones must not change) and the command that proves them; out of scope, including later subtasks. The developer already gets the kit rules at its start — do not paste them into the brief. Subtasks on disjoint files may run in parallel; verify and commit them one at a time. Update the epic's status file before each launch and when an agent ends (`hourly-status.md` in this folder).
3. **Verify yourself**: `git diff` of the subtask (not whole files), against criteria, plan, and rules; the narrowest commands from `CLAUDE.md` → Verification, failing lines only. A developer's "tests pass" is not evidence. Two failed rounds → the ladder in Choose the model.
4. **Review zone** → `core:reviewer` with the brief, criteria, and changed files — not your conclusions. Address every Must-fix.
5. **Commit**: only the subtask's files (check `git status`, leave the user's unrelated work alone); imperative subject saying what changed, body with why; follow the repository's message style and any required attribution. A failing subtask is never committed; the red-tests commit in step 1 is the only exception.
6. Continue with the next subtask. Stop only for a "When to ask" question, an unresolvable failure, or a plan that no longer matches reality — then `core:architect` re-plans and you show the updated plan.

## Choose the model

The plan names a model per subtask (and per task for L). The cheapest model that can finish on the first try wins: a retry or an extra review round costs more than the price difference. Every model gets everything it needs to succeed; what changes is how much the brief decides for it.

| Model | When | The brief adds |
| --- | --- | --- |
| **Haiku** | Mechanical work with no decision left: renames, imports, localization keys, boilerplate from a named neighbor, a fixture or mock from a given shape, a known one-line fix | Every file and the exact edit in each (before → after, or the template with the values to fill); the exact commands to run and their expected output; known pitfalls of this area (the generator to re-run, the formatter scope, the test that is flaky); "stop and report if anything differs from this brief". |
| **Sonnet** (default) | Design decided: one behavior on a known layer, a bug with a known root cause, tests to a given list | The full spec: the UX spec and mockup for UI (`core:ux-designer`), the contract or data shape, the neighbor to copy for each new file, the given tests (or the exact test cases) and their red run, the edge cases to handle, the review zone and what reviewers will check there. |
| **Opus** | The design is not settled, or a critical zone (`CLAUDE.md` → Project facts → Critical zones; money, auth, migrations, concurrency), or a bug without a known cause, or a subtask that failed twice on a lower model | The goal, the constraints, what was tried and why it failed; it may propose the design, which the lead checks before code. |

- A project may pin the developer model in `CLAUDE.md` → Project facts; without a pin, choose per subtask. Name the reason for a model above the default in the plan.
- **Ladder for repeated failure**: two failed rounds on a model → one model up, with what was tried and why it failed; the top model fails too → `core:architect` re-plans. At each step add the missing piece to the brief template of that kind of work so the next one succeeds lower.
- Reviewers (`core:reviewer`), `core:manual-qa`, `core:ux-designer`, and `core:architect` stay on their defined models: the quality gates are not where tokens are saved.
- Token use per model and per session: `plugins/core/scripts/token-usage-report.sh [days]` (reads local session logs, spends no tokens).

## 3. Finish

1. **UI changed** → one `core:manual-qa` pass over the changed flows and their neighbors on the branch head, local by default (brief: the journeys, the commit, the environment, what it may do, scratch and screenshot folders). Its blockers and majors go through the subtask cycle as new commits, each starting with a failing test of what the screen showed; minors go to the PR's later list; `core:manual-qa` re-checks only the fixed findings. Scenarios that broke or easily could → E2E tests via `core:developer`. For L, the full gate is `shipping-feature-branch` → Finish the feature.
2. **Own check**: the static checks and every command in the plan's "Tests before review", browser and end-to-end included, plus any suite the final diff reaches that the plan missed (no plan: the touched parts' tests from `CLAUDE.md` → Verification), once, on the branch against the PR's base (`develop` or the feature branch), then the PR mutation run on the changed lines once their coverage is full, and after a later logic fix a run on its own lines only (`running-mutation-tests` → Scope; tests for real survivors go through the subtask cycle), and a read of the whole diff. This is the lead's check, not a review; the independent review is the loop in step 3 (round 1 replaces a separate `reviewing-branch` pass). Fix findings as new commits; do not rewrite reviewed history unless asked.
3. **PR and review loop**: under a project Merge policy, push and open the PR; under the default policy, do that only when asked. The description follows `shipping-feature-branch` → PR description. The review loop with `running-review-loop` runs either way — on the PR, or on the finished branch with the record in the handoff when there is no PR. Before a merge into `develop` the full suite runs once, for a batch of ready PRs together (`shipping-feature-branch` → When tests run). Merge per the Merge policy (task and standalone PRs squash). While the PR is in review, further tasks may run in parallel when independent of every task in flight; a dependent one waits until the PR it depends on is merged (`shipping-feature-branch` → Per task, step 9).
4. **Handoff**: commits (one line each), the PR and its review summary, specs and ADRs touched, what was verified and how, risks, anything not verified.

## Definition of done

A change is done when every line holds (the PR states each):

- Requirement IDs named (when the project uses them); every acceptance criterion covered by a test that failed first (the red run); every new screen state has its golden or snapshot where the stack uses them.
- Edge cases, boundaries, and odd combinations tested (`architecture-principles` → Test-Driven Development); coverage at the project gate and never lower than the base; mutation runs covering every changed logic line up to the pushed head, every survivor on a changed line killed, excluded as noise, or recorded with its reason, every changed logic file in an area (`running-mutation-tests` → Scope).
- Generated code in sync with its inputs (the contract, schemas, translations); the touched parts' tests passed before review and, for a merge into `develop`, the full suite once before it (not for a cosmetic PR), each stated with its command and commit (`shipping-feature-branch` → When tests run).
- Every section in `CLAUDE.md` → Project facts → Required PR sections filled (or "no change"); concerns there agreed with the user before implementation.
- The review loop ended (`running-review-loop`): no unresolved thread.
- The repository's rules, specs, and README updated in the same PR; docs outside the repository that need the same change listed.
- Within the slice size, or the reason it is larger stated.

## Token discipline

The working agreement's Token discipline applies. In this workflow: subagents get the brief, not the conversation, so the brief carries what you already read; the full suite runs only right before the merge into `develop`, and not for a cosmetic PR.

**Short sessions.** Each step sends the session's whole history again, so the same step costs more in an old session than in a new one, with no gain in quality.

- **New work → a new session**: the next feature or epic, a standalone fix, a follow-up on work that already landed in `develop`. That the old session "knows the code" is no reason to go on in it: the code, the plan, and the rules are in files.
- **Unfinished work stays in its session** until it lands in `develop` and is handed off: an epic's remaining tasks, review rounds, audit and QA fixes, the merge, its process metrics. So does a question about it. Exception: a part the plan or the orchestrator gives its own session (`shipping-feature-branch` → Per task, step 9).
- **Hand over in writing**: the brief for the new session names the goal, the branch, the plan file, the decisions made, and the traps found, by link where a file holds them. What the next session would have to ask again goes to the plan or project memory before the old one ends.
- The orchestrator keeps its own session and starts the new one where the environment allows it. Otherwise the lead gives the user the brief and suggests a new session in one line, without waiting: no answer or "go on here" → go on.

## Gotchas

- A subagent brief that tells it to merge its own PR is refused by permission checks and surfaces a confusing prompt to the user. A subagent never merges: push, PR, and merge follow the Merge policy (`delivery` rule), and under the default policy they wait for the user.
- Parallel subagents that share a scratch folder overwrite each other's scripts and results: give each one its own subfolder in the brief.
- A test that only covers a fresh start misses most real bugs: run the change through the state transitions a user hits (the previous flow ended, the app restarted mid-flow, a permission denied, the screen left open in the background) and in the user's real order.
