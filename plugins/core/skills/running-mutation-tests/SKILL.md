---
name: running-mutation-tests
description: Mutation testing on changed files after full coverage, survivor triage, score in the PR. Use before pushing tested logic, or when asked how good the tests really are.
---

# Running mutation tests

Coverage says a line ran; it does not say a test would notice if the line were wrong. A mutation tool makes small mechanical edits to the code — a flipped comparison (`<` → `<=`), a negated condition, a removed statement or call, `+` → `-`, `true` → `false`, an emptied return — and reruns the tests against each one. A mutant the tests kill is guarded code; a mutant that **survives** is behavior no test checks.

Policy: core `architecture-principles` → Test-Driven Development. The project's tool, configs, and command: `CLAUDE.md` → Verification and the repository's rules.

## When

- **Order**: tests first (red, then green), then full line coverage of the changed code, then mutation testing on top. Mutating uncovered code only reports what coverage already showed.
- **Locally, on new lines only** (Scope below): each PR mutates the lines it changed, a review fix only the lines it changed. Older code is mutated only when the user asks to cover a module or everything. No CI is assumed; the run script is the tool.
- **Where it pays**: domain logic, state machines and their transitions, calculators, money, time and deadlines, parsers and mappers, repositories with rules in their queries, controllers that decide. Skip generated code, thin SDK adapters, DI wiring, and pure layout widgets.
- **Only suites fast enough to run per mutant**: unit tests and fast widget or emulator tests. E2E and device tests (Patrol, browser flows) are too slow; behavior they alone guard needs a unit test first.
- **CI**, when the project has one, at most checks that the score of a configured area did not drop below the recorded one. It never runs the full mutation suite on every push.

## Scope

| Run | When | Mutates | Gate |
| --- | --- | --- | --- |
| **PR** | every PR that changes logic: after its checks pass, before the first push | the changed lines of the changed source files (`git diff <merge-base>`, base = the PR's base branch), against the owning areas' tests | every survivor on a changed line killed, excluded, or recorded; without the run a PR that changes logic does not pass review |
| **Fix** | a review fix or any later commit that changes logic | only the lines changed since the last mutated commit (`--changed <that sha>`), never the whole PR again | the same, on those lines |
| **On request** | only when the user asks to cover a module, an area, or everything, in the scope they name | those areas whole (`run.sh <area>…` or `--all`) | the same, plus each area's score not lower than its base; scores refreshed in the README |

Nothing else runs mutants: not the feature audit (its lines were mutated in their task PRs), not a release, not a background run after a merge. Every line that reaches the integration branch was mutated in its PR, so a whole-area run only repeats that work; it is worth its hours only when the user wants old code brought up to the bar.

### Diff mode of the run script

`run.sh --changed [<base>]` (the project's command: `CLAUDE.md` → Verification):

1. Takes the merge-base with `<base>` (default: the PR's base branch, the feature branch for a task PR; for a fix, the last mutated commit) and lists the changed source files (`git diff --name-only --diff-filter=AM <merge-base>`), skipping tests, generated files, and the config's exclusions.
2. Maps each file to the area config that lists it. **A changed logic file in no area fails the run**: the PR adds it to an area (or a new area with its README row), or lists it in the exclusions as not logic (wiring, layout, a thin adapter) with the reason.
3. Takes the changed line ranges from `git diff -U0 <merge-base>` and runs a temporary config limited to them: Dart `mutation_test` `<lines begin="" end=""/>` inside each `<file>`; Stryker `--mutate 'src/foo.ts:10-25'`; Gremlins `--diff <base>`; a tool without ranges mutates the whole file and the script gates only survivors on changed lines.
4. Runs each touched area's test command, prints every survivor as `file:line` with its mutant, and exits non-zero while one is left.

Survivors on unchanged lines of a changed file are not the PR's gate: list them as a follow-up in the PR; they become blocking only in a run the user asked for. A PR without logic changes (tests, docs, copy, layout) records "no logic changed".

## Cost and scope

Every mutant reruns the selected tests, so a run costs `mutants × test time`. Keep it small:

- **One config per area** (a feature, a state machine, a group of related files), each listing its source files and only the tests that guard them. A PR runs its areas' tests but mutates only its changed lines; the whole area runs only on request, when its recorded score is refreshed.
- Fast tests first, slower ones after, so a killed mutant stops early (staged test commands).
- A **per-test timeout** (about 10 s, well above the slowest test's normal run): a mutant that makes a loop hang must fail fast instead of waiting for the runner's default.
- Exclude noise in the config, not in triage: logging calls, debug-only branches, `assert`s, string literals (copy), generated files.
- Some tools (Dart `mutation_test`, Cosmic Ray, mutmut 2, go-mutesting) edit source files in place while they run: start from a clean tree for the mutated paths, restore them on exit (also on Ctrl+C), and run two configs in parallel only in separate checkouts or worktrees. The others work on a copy or in memory.
- Tests that share external state (an emulator, a database) run with one worker per state: concurrency 1, or one project or database per worker.

## Triage

Open the report and sort every survivor into exactly one bucket:

| Survivor | Action |
| --- | --- |
| **Real gap** — the mutant changes behavior a user, caller, or stored record could see | A test that fails on the mutant and passes on the original; adversarial first, named after the rule it protects. A real bug the mutant exposes follows the bug rule (failing test committed alone, then the fix). |
| **Equivalent** — the mutant computes the same result for every reachable input (`>= length` where only `-1` reaches the guard; `% n` where the value is never negative; whitespace or formatting) | Record it with the reason. If the original is misleading, simplify the code so the mutant disappears; never add a test that only pins an implementation detail. |
| **Noise** — logging, debug output, analytics labels, purely visual widget properties (padding, color, an icon) | Exclude the pattern in the config; a visual change belongs to golden or snapshot tests, not to mutants. |
| **Timing** — killed in some runs and surviving in others | Either a race in the code (a real gap: a test with provider hooks or a steppable clock) or a flaky test: fixed or deleted, never recorded as accepted (`delivery` rule → Checks). Never rerun until green. |

A survivor is never "accepted" because a test would be hard to write: a hard-to-reach branch is a design smell (extract the decision into a pure function and test that). A test added for a survivor still respects the owning-suite rule and asserts behavior, not internals.

## Record

- **In the repository**: the run script, one config per area, and a short README beside them with the command, each config's files and score (killed / total, with the date), and a table of accepted survivors (`file:line` at the time of the run, the mutant, why it is not a gap).
- **Score** = killed ÷ (total − recorded equivalents), as a percentage. A PR or fix run has no base: its gate is every survivor killed, excluded, or recorded. "Not lower than the base" compares whole-area runs only (on request, a CI check); a new area has "base: none".
- **In the PR**, under Tests: `Mutation (diff vs <base>, <head sha>): <n> files, <killed>/<total>, <score>%` (one line per fix run, `diff vs <last mutated sha>`), changed logic files left out by name with the reason (`excluded: foo_page (layout only)`), the tests added for survivors, the survivors accepted with their reason, and survivors on unchanged lines as follow-ups; for a whole-area run `Mutation (area <name>): <killed>/<total>, <score>% (base <score>% or none)`. A whole-area score never drops without a recorded reason.

## Tools by stack

Pick the stack's established tool; install it as a dev tool, not a runtime dependency, pinned to a version.

| Stack | Tool | Scope to changed files |
| --- | --- | --- |
| Dart / Flutter | `mutation_test` (pub.dev, global activate) | XML config per area: `<files>`, `<exclude>` regexes for logging and asserts, `<commands>` with the staged `flutter test --timeout` call; `--exclude-strings`, `--format html` |
| TypeScript / JavaScript | Stryker (`@stryker-mutator/core` with the Vitest or Jest runner) | `--mutate` globs or `mutate` in the config, `--incremental` to reuse earlier results, `thresholds.break` for a CI floor, `ignoreStatic` for module-level code |
| Python | mutmut or Cosmic Ray | `paths_to_mutate` per area, the pytest command narrowed to the area's tests |
| Go | Gremlins (`gremlins unleash`) or go-mutesting | packages whose tests need no database (domain, app), or database tests split off by a build tag (`--tags`); `--diff <base>` to mutate only changed code |
| JVM (Kotlin, Java) | PIT (`pitest`) with the Gradle or Maven plugin | `targetClasses` / `targetTests` per area, `withHistory` for incremental runs |
| Swift | Muter | `muter.conf.yml` `exclude` and the test command per scheme |

Flutter example layout: `scripts/mutation/run.sh <area>... | --all | --changed [<base>]` (installs the pinned tool, refuses a dirty `lib`, restores it on exit; one area, every area, or the diff mode), `scripts/mutation/<area>.xml` per area, `scripts/mutation/flutter_test_stages.sh` (runs `flutter test --no-pub --timeout 10s` in stages split by `--`), and `scripts/mutation/README.md` with scores and accepted survivors. The same shape fits any stack: a run script, a config per area, a README with the scores.

## Done when

- Every PR that changes logic: a PR run, then a fix run for each later logic change, so every changed line up to the pushed head was mutated once, after its tests reached full line coverage; every changed logic file belongs to an area or is excluded with a reason.
- A run the user asked for: the areas they named, whole.
- Every survivor is killed by a new test, excluded as noise in the config, or recorded as equivalent with its reason.
- The score is in the PR; accepted survivors are in the README table; when the whole area ran, the score is also in the README and not lower than the base.

## Gotchas

- Dart `mutation_test` skips a mutant only when its start or end lies inside an `<exclude>` match: start each exclude pattern at the preceding `;`, `{`, or `}`, or the logging mutant survives anyway.
- A log-only `catch` exclude must stop at the log call's own `;` (`log\.\w+\([^;]*\);\s*\}`). A lazy `\(.*?\);` with dot-all can run past it and swallow real code, so whole methods go unmutated and the score is inflated.
- A new test file joins the run only when it is added to the config's staged test command; otherwise every mutant it kills still shows as a survivor.
- Timeouts are caught mutants (a hung test failed), even where the tool lists them next to undetected ones; read the categories before triaging.
- A killed run can leave the mutated file or the tool's temp files behind: restore the source and delete the leftovers before the next run, or an unmodified run fails.
- Coverage output (`lcov.info`, `coverage/`) produced for the run never goes into a commit.
- The diff base of a task PR is its feature branch, not the integration branch: diffing against `develop` mutates every earlier task's lines again. Use the merge-base (three-dot), so lines that arrived by merging the base in are not counted.
- Line ranges belong to one commit: a fix after the run shifts them. Run the fix with `--changed <last mutated sha>` so only its own lines run; the PR lines name each sha. Rerunning the whole PR after every fix is the waste this avoids.
- Runs often take hours: start them detached (`nohup … &`, under `setsid` where it exists; macOS has none) with a done-file to poll; a background shell with a time cap kills them halfway.
- A report full of logging or debug-only survivors is noise to the user: exclude them in the config and report only behavioral survivors, each with a plain example of the bug it would hide.
