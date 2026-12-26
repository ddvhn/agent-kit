# Grooming a task

How `core:architect` turns a request into a plan that can start. `delivering-changes` → Plan says who calls it and what happens with the result; size, estimate, and models are in that skill. Everything here scales with the size. For M: only the coverage rows that apply, then one line "Not touched: …" naming the others; empty sections left out; about 1,000 words. For L and XL every row is answered.

## 1. Ready for work

A task is `READY` when all of these hold; otherwise the plan says who must give what:

- **What**: the result the user will see, in one sentence; what is out of scope; and **acceptance criteria** that can be observed, each rule with at least one concrete example (given, when, then), the awkward cases included. Nothing in them is invented: behavior the request, spec, or mockup does not define is a question with a recommendation (`minimal-change` → No unrequested product behavior).
- **How it is verified**: every criterion has a test case or a journey step that proves it.
- **How it is built**: the approach is decided, and its riskiest unknown is proved or is the first subtask.
- **Coverage**: every row of the coverage table (section 4) is answered.
- **Questions**: none left that would change the plan. Every other choice has a default taken and listed under "Decisions for review".
- **Overlap**: no running work changes the same things, or the order is set (section 3).
- **Shape**: each task gives the user something on its own, can be tested alone, and is small enough to estimate. Split by behavior (one flow, one rule, one kind of data), not by layer.

Many open questions mean the task is not understood or is too big: split off the clear part and groom that.

Readiness must not become a waiting room. Only a question whose answer would change the work blocks it, and only the subtasks it touches; the rest is `READY` and starts ("`READY`: tasks 1–3; task 4 waits for question 2"). A task that meets the S row (`delivering-changes` → Size the task) needs no plan: say so and hand it back.

## 2. Read first

- `git fetch`, then read the base the task will be cut from (`origin/develop`, or the feature branch), not whatever is checked out; its commit goes into the plan.
- The request and its spec; the repository's code map (`CLAUDE.md` → Code map), rules, Project nuances, and architecture lessons log (`docs/architecture-lessons.md` unless `CLAUDE.md` names another). A file that does not exist yet does not hold the task up: name it once as a gap in project readiness. In a session above several repositories the path rules are not loaded: read those that match the files the task touches.
- The code the task changes, its callers, and the neighbor to copy. **Every place that shows or uses the same fact**, and every mode, flag, or platform that takes another path: a fix that covers one of them leaves the others contradicting it.
- **Is it already done or already planned?** Search the code, open PRs, the known-issues list, other plans and status files, and the project memory facts in the brief. For a reported bug, find the lines that cause it; reading is enough, and the plan says when nothing was run.
- **Project readiness** (`adopting-agent-kit` → Project readiness): a missing or stale piece the plan relies on is fixed in the same PR.

## 3. Overlap with running work

Compare what the task touches with every open PR, branch, and plan in flight: files (generated ones and translations filtered out first), screens, modules, contract operations, migrations, and the tests that guard them. This section is the kit's one definition of **independent** tasks.

- **Same code, small and same kind of change** → one task and one PR with separate commits, not two PRs that wait for each other at the merge.
- **Same code, separate changes** → a queue: the plan names which goes first and why; the second starts from the merged result. Never build on top of unmerged work; help the first one land (review, fix, merge). Usually the open PR goes first; when it is much larger, in conflict, or stuck, the small one may go first, and the plan says so.
- **Files almost every change touches** (translations and their generated code, a shared keys file, one feature document, version numbers) are not a reason to queue: name them, with who merges second and how the conflict is solved (regenerate, keep both lines, never by hand in generated files).
- **No shared file (except those above), screen, guarding test, module, contract operation, or migration** → independent, may run in parallel. A backend and a client task that only use the same merged contract operation are independent.

Every plan has a "Touches" list so that the next one can be compared with it. Work moves on after grooming: the lead compares the list with the open PRs again right before a task starts (`shipping-feature-branch` → Per task, step 9).

## 4. Coverage: everything the kit requires

One row per line in the plan: how the plan covers it, or "no: why". The table is the minimum: go through the rules in your context and the repository's own rules, and add a row for a requirement that applies and is missing here.

| Row | What the plan states |
| --- | --- |
| Requirements | IDs where the project uses them; criteria; what is out of scope |
| Slices | One PR within the slice size, or the tasks it is split into (`delivery` rule → Slices); a flag for unfinished behavior |
| UX | The approved UX spec, or why no designer is needed (section 5); every state of each changed screen; accessibility |
| Copy | New or changed texts, every shipped language, glossary terms |
| Architecture | The layers and units it adds or changes, the neighbor to copy, no same-level dependency; whether it fits the code map; an ADR for a choice that is expensive to reverse (`recording-decisions`) |
| Contract | API operations, shapes, error codes; contract first; who else uses them |
| Data and rollout | Compatibility and rollout (section 6), or "no contract, schema, or stored-data change" |
| Failures and concurrency | What happens on a lost connection, a retry, a double tap, a restart, two tabs or devices, two users |
| Security and privacy | Who may do it and where that is checked, input limits, secrets, personal data in storage and logs; compliance where the project names markets |
| Load and cost | The load line; `core:cost-analyst` for a billable path (section 5) |
| Observability | Logs that would show a failure in production |
| Events | The questions this feature must answer and the event for each, or "none: why"; asked by `marketing:marketer` where section 5 calls it, otherwise only what the request or the project's rules ask for; each event is an acceptance criterion with a test. No event without a question or a project rule behind it |
| Tests | Section 7 |
| Review | Review zones and critical zones it touches, and so how much review it gets: cosmetic none, normal one round, critical zone until nothing is found (`running-review-loop` → How much review) |
| Manual QA | For a UI change, the journeys with what the screen shows after each step (L: `shipping-feature-branch` → Plan the feature); the API scenario for backend-only work |
| Docs | Spec, README, code map, glossary, and repository rules that change in the same PR; documents outside the repository |
| Release | Version bump and changelog where the project asks for them; what must be deployed, in what order (`core:devops`) |
| PR sections | Every section `CLAUDE.md` → Project facts → Required PR sections names |
| Access | The preflight list (section 9) |

## 5. Specialists

Name each one the task needs, the step, and the brief; the orchestrator starts them. Design comes before the plan is final, cost before the approval, QA and deploy after the code.

- **`core:ux-designer`**: every M or larger task that adds or changes a screen, a flow, a screen state, the action layout, or user-visible copy, and every UI problem the user reported. Skipped only when nothing is left to decide: the user named the exact result, or an approved spec defines it. Brief: the request, the spec and criteria, the platforms, the screens touched (screenshots of today when they can be made), the project's UI skill, an output folder. New items in its "Data the design needs" list come back to the architect (Feasibility mode), at most two rounds. The approved UX spec and mockup are part of the plan. The architect checks whether the design can be built and what it costs; it does not change the design.
- **`core:cost-analyst`**: the change adds or changes a billable path (a new endpoint, query, job, poll, fan-out, stored media, or paid-provider call), or a choice between options has different running costs. Brief: the plan or UX spec, the touched code, the load profile, providers and plans, an output folder. Its verdict (monthly delta at the profile and ×10, cliffs, the cheaper option) is part of the plan; a delta above the project's budget or a new paid provider is approved by the user with the plan. Its Cost section goes into the PR's Load section.
- **`marketing:marketer`** (Questions mode), where the project has the `marketing` plugin and collects product events (`CLAUDE.md` → Project facts → Growth): a new feature, or a new or changed step in how people start, invite, come back, or pay. Never for S tasks, fixes, refactoring, or work no user sees. It runs beside the designer, so nothing waits for it; its answer is at most three questions, each with the decision it changes and the event. No answer by the time the plan is ready → the row says "not asked" with only the events the project's rules require, and the work goes on. An approved order of the marketer already holds the answer.
- **`core:devops`**: new infrastructure, a secret, a pipeline change, or a deploy.
- **`core:manual-qa`**: any UI change, once at the end (L: the gate).
- **`core:reviewer`**: the critic of this plan where `delivering-changes` → Plan asks for one, then as the Review row says.

## 6. Design right the first time

- **Design checklist**, each answered in the plan: one source of truth for each piece of state; who owns it and who derives from it; failure modes and retries; concurrency; screen truth (every place a value is shown agrees); migration and old clients; cost and load.
- **Pre-mortem**: "this failed in review round 3 — why?" and "the user found a bug on the first day — which one?" Write the likely reasons and build the answers into the plan.
- **Riskiest unknown first**: a tiny spike or test proves it before the other tasks start; a failed spike changes the plan, not the code.
- Every re-plan or design flag from an audit adds one line to the lessons log: the mistake and the rule that would have caught it.

### Compatibility and rollout

When the change touches an API contract, a stored schema or stored data, a shared module, a queue or job payload, or a deep link, the plan has a migration plan:

- **Who runs old code during and after rollout**: released app versions down to the minimum supported one (store apps update late or never), open web tabs, queued jobs and tasks, other repositories, and documents written by every past version.
- **Steps (expand / contract)**: the server first accepts both shapes, then clients move, and the old shape is removed only after nobody sends it.
- **Backfill** of existing data: idempotent, resumable, batched, with a dry run that counts what it will change, and its cost and duration at the real data size.
- **Deploy order** across repositories (for example indexes → backend → backfill → clients), with a flag where behavior must stay off until every part is live.
- **Rollback** at each step, and when the contract step is safe.
- **Tests**: old documents read by the new code, old requests and old clients against the new server (the stack's testing skill: old app versions, migrations on realistic data).
- Anything that cannot stay compatible is an "ask first" item: give options and recommend one.

## 7. Tests the plan names

The plan lists tests, not "add tests":

- **New failing tests first**: the cases per subtask, adversarial ones before the happy path, each with the suite that owns it.
- **Existing tests the change will break**: search every suite, end-to-end and browser ones included, for each text, widget key, function name, and status that changes: the old words themselves, the translation key, and the test helpers and page objects that check them (`expectPhase('…')`). List the files. Each is updated on purpose in the same subtask, or shows that the change is wrong.
- **What runs before review**: the exact files and commands of every touched suite, unit, integration, and end-to-end or browser alike, plus the diff mutation run. "Browser tests: before the merge" is not allowed: a suite the diff reaches runs before the review, not after it (`shipping-feature-branch` → When tests run).
- **Where they run**: mark the heavy runs (browser, emulators, simulators, mutation, a full suite), the machine, and how many fit side by side on it. The number comes from the brief; unknown → one at a time. Tasks that must share a machine get their heavy runs in turn in the schedule.

## 8. Subtasks and order

- **Subtasks**, one commit each: one purpose, usually one layer or feature piece, typically under ~300 changed lines, ordered so every commit builds and passes (contract and data → repository → state and UI → polish). The one exception is the red-tests commit that opens a task PR (`shipping-feature-branch` → Per task).
- Per subtask: files and the neighbor to copy, acceptance criteria, test cases from the implementation's state machine, review zone, agent, and **model** with the reason when it is above the default (`delivering-changes` → Choose the model). The plan holds what the brief for that model needs: the goal, the expected output, the boundary to the neighboring subtasks, the files. The lead hands it over without exploring again, and two agents never do the same work.
- **Order**: what depends on what, with the reason; what may run in parallel. For L the task graph, waves, and critical path: `shipping-feature-branch` → Plan the feature. The schedule respects the PR limit the orchestrator set and the heavy-run limit; the architect may propose another limit, the orchestrator decides it.
- **Estimate** (`delivering-changes` → Estimate): start from how long similar finished tasks really took, then adjust for what is different here; a range per task and for the whole, with the rows or merged PRs it is based on. Waiting counts: a shared machine, the merge queue, the full suite before the merge.

## 9. Owner inputs and preflight

- **Questions for the user**, all of them, before work starts: access, keys, accounts, paid services, product decisions, and every "ask first" item (the working agreement's When to ask first, `CLAUDE.md` → Project nuances), each with options and a recommendation. The list is settled with the plan; after that the work runs on its own. A new question mid-work is an exception, and the process retro counts it as a planning miss.
- **Preflight list** for the lead: quick checks (minutes) that prove every access the plan needs without side effects. Check the ability to act, not the action: push permission and auth status, deploy tooling present with valid credentials (a list or token check, never a real deploy or version bump), read access to logs and the database, API keys valid, the browser and emulators or simulators start, the test commands run.

## Plan format

```markdown
# <What the user gets>
Verdict · size · estimate (based on …) · branch · base commit
## Request            the user's words; the result in one sentence; out of scope
## Criteria           numbered, observable
## Today              how it works now, file:line
## Approach           the decision and why; alternatives rejected, a line each; design checklist; pre-mortem; riskiest unknown
## Touches            files, screens, contract operations; overlap with running work and its order
## Coverage           the table of section 4
## Subtasks           table: id, what, files + neighbor, criteria, tests first, agent (model), depends on, estimate
## Tests before review  commands; existing tests that change; heavy runs and where
## Specialists        who, when, brief
## Questions          for the user, with a recommendation; blocking or not
## Decisions for review  defaults taken
## Preflight
```

An L plan has Tasks (the task graph) in place of Subtasks, and the subtasks under each task.

## Gotchas

- Two PRs that change the same screens look independent because their files differ by a few lines, then wait for each other at the merge: compare screens and tests, not only file names.
- A copy or status change breaks browser tests far from the changed widget: search the old text in every suite while planning, or the reviewer finds them.
