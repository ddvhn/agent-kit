---
description: Delivery rule — branches and merge styles, slice size, visible tests-first, coverage, local checks, paid services, flaky tests, the review loop, required PR sections, merge policy, environments, docs, decisions, and scope
---

# Delivery

How work reaches `develop` and `main`. Project values come from `CLAUDE.md` → Project facts and Verification. Procedures: `delivering-changes`, `shipping-feature-branch` (task PRs, final audit, release, hotfix), `running-review-loop`.

## Branches

Default: `develop` is the integration branch everything is cut from and lands in; `main` holds releases only and production deploys from it (GitFlow without release branches). A project may rename both in `CLAUDE.md` → Project facts → Integration branch (older: "Main branch") and Release branch, or go trunk-based (one branch, no release merge, tags on it); the kit's `develop` and `main` then mean those.

| Branch | Cut from | Lands in | Merge |
| --- | --- | --- | --- |
| `feature/<verb>-<what>` — a large feature | `develop` | `develop`, after the final audit and the manual QA gate | squash |
| `task/<verb>-<what>` — one task of a feature, or a small standalone one | the feature branch, or `develop` | where it was cut from | squash |
| `fix/<verb>-<what>`, `docs/<verb>-<what>` — a standalone change | `develop` | `develop` | squash |
| `develop` (a release) | — | `main`, tagged `vX.Y.Z` | merge commit, never squash |
| `hotfix/<verb>-<what>` — an urgent production fix | `main` | `main` with a patch tag; then `main` → `develop` at once | squash; `main` → `develop` merge commit |

- Names are imperative, lowercase, kebab-case English naming the action (`task/show-foo-list`); no ids, dates, or personal names. A name assigned by the agent environment is used as given.
- A feature spanning backend and client uses one branch name in both repositories: its contract merges first, then backend and client tasks run in parallel (`shipping-feature-branch` → Backend and client).
- Keep a feature branch fresh: merge `develop` into it whenever `develop` moves and before the final audit (never rebase or force-push a shared branch). It lives 1–2 weeks; a longer feature is split.
- Never commit to `develop` or `main` directly.

## Slices

- One task = one PR: about 200–400 changed lines, not counting generated code, translations, fixtures, and golden files. It delivers one user-visible behavior end to end (contract to screen, or the backend equivalent; a contract task is the exception).
- A larger task is split before coding (one layer, use case, or screen state per PR); a PR over the size states why.
- Unfinished behavior stays behind a feature flag (or a draft contract operation); `develop` and the feature branch always build and pass.
- New tasks may run in parallel only when independent of every task in flight; a dependent one waits until the PR it depends on is merged (`shipping-feature-branch` → Per task, step 9).

## Tests first

- Every change, not only domain logic, starts with tests, adversarial cases first (`architecture-principles` → Test-Driven Development); a test names the rule it protects. Where a suite exists the PR opens with a commit of only the failing tests (plus compiling stubs in a typed stack) — the only failing commit, never landing outside its PR — then the implementation (`shipping-feature-branch` → Per task, step 4).
- Coverage never drops in a PR. The gate (for example 100% of handwritten code with a closed exclusion list) is the project's, in `CLAUDE.md` → Verification.

## Checks

- No CI is assumed (none added without the user's go-ahead): checks run locally (`CLAUDE.md` → Verification) and in the git hooks; the PR states the commands and results. A task PR into a feature branch runs the checks of the packages it touches and mutation on its changed lines; the feature audit and PRs into `develop` run everything (full suites, area mutation).
- Never skip hooks (`--no-verify`) to get a commit or push through.
- No test calls a paid or metered provider: suites use doubles; real providers only in the manual live smoke (`shipping-feature-branch` → Release).
- A flaky test is a defect: fixed or deleted within the project's deadline (default 2 working days), never skipped.
- Silencing a check (ignore comment, skipped test, loosened lint, unreviewed golden) needs a reason comment on the spot and a PR mention; never to get green.

## Review loop

Every PR (without one: the finished branch, record in the reply) gets independent review rounds by a fresh `core:reviewer` each round (`running-review-loop`). The loop runs on its own: no round cap and no question to the user; only "ask first" items (working agreement) go to the user.

- **Severity**: P0 (failing check, bug, data loss, security, unmet acceptance criterion), P1 (missing or weak test for changed behavior, a rule violation, a returned finding), P2 (everything else: clarity, naming, small refactors, polish).
- **Task PRs** (into a feature branch, and standalone `fix/` / `docs/` PRs): only P0 blocks: rounds run while a round finds P0, and end at the first round with no new P0 that verifies every P0 fixed (no extra verifying round). P1 and P2 go to the known-issues list tagged with the feature. In a critical zone (`CLAUDE.md` → Project facts → Critical zones; default money, paid spend, auth, security) they are fixed in the PR.
- **Feature audits**: its tasks' open known-issues rows are fixed first, in parallel by area; then round 1 full, later rounds only the fixes, no cap: P0/P1 fixed, P2 if cheap (else known issues); until a round has no new P0/P1 and verifies every thread. No drop after round 3 → design problem: rework.
- Each finding is one labeled thread at `file:line` (in the reply without a PR). The author replies with the fixing commit or an answer; only threads the next reviewer verified are resolved (P2 to known issues excepted). A finding that returns after its fix is fixed next by a stronger model or the lead, with a test that pins it.
- **Known issues**: one list per repository (`CLAUDE.md` → Project facts → Tech-debt list), each row with id, date, commit, `file:line`, severity, and the problem. A weekly triage takes the oldest rows: still real → a task with a test; the code moved on → closed "obsolete since <sha>" (`running-review-loop` → Known issues).

## Pull requests

- The description has: requirement IDs (if used), what changed for the user, tests with the red and green runs, checks with their commands, decisions, docs to sync outside the repository, «Review» (one line per round), and every section `CLAUDE.md` → Project facts → Required PR sections names (for example Load and Compliance: `shipping-feature-branch` → PR description); a required section that does not apply is one line ("Load: no change").
- The final audit PR (feature → `develop`) adds the demo: the manual QA gate's screenshots from its head commit, or the API scenario.

## Merge policy

- **Default:** commit per approved plan; push, open PRs, merge, and deploy only when the user asks (working agreement → Commits and remote).
- **Project override:** `CLAUDE.md` → Project facts → Merge policy may let the agent push, open PRs, and merge task, feature, and standalone PRs once the checks pass and the review loop has ended — except the critical changes the project lists (for example money, paid-service spend, "ask first" items, an unresolved finding), which wait for the user.
- Under an override, before each new feature branch send the user a short note: what in it will wait for them and what the agent merges.

## Environments

Declared in `CLAUDE.md` → Project facts → Environments. Default:

- **local**: any branch, providers faked, demo seed; **preview** (optional): a branch before merge; **staging**: auto-deployed from `develop`, synthetic data only; **production**: `main` after a manual approval.
- Backend and web images go staging → production without rebuilding; app builds are built per environment from the tagged commit (the stack plugin says how).
- A feature reaches staging only through `develop`; branches are verified locally or in preview, the manual QA gate included.
- Any production deploy or production access always waits for the user.

## Decisions and scope

- Docs change in the same PR as the behavior: the spec, the repository's rules, and the README (setup, configuration, run, test, build, deploy).
- No answer in the spec or from the user: pick the best option, record it (a lasting one as an ADR with `recording-decisions`, a local one in the PR description), and continue. "Ask first" items (working agreement, `CLAUDE.md` → Project nuances) are never decided alone.
- A question ("are we ready?", "what is missing?") gets an answer, not code; a new skeleton, feature, or screen starts only on an explicit go-ahead. Out-of-scope findings go into the PR or the reply as follow-ups, not into the diff.
