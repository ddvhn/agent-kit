# Agent kit

Project-agnostic agent setup for Claude Code: the working agreement, the lead workflow, subagents, skills, stack rules, and hooks. The kit holds *how we work* and the stack conventions written with placeholders (`Foo`, `FooRepository`). Everything about a particular project — names, paths, libraries it chose, helpers, exceptions, facts, commands — lives in that project's repository.

## Plugins

| Plugin | Enable for | Contents |
| --- | --- | --- |
| `core` | every repository | `working-agreement.md`; rules `architecture-principles` (spec-driven, contract-first, Clean Architecture, DDD scaled to size, TDD with mutation testing on changed logic, offline-first, load / security / compliance), `architecture-principles-code` (SOLID, DRY, KISS, YAGNI, and the other engineering principles with their limits and conflict rules), `same-level-dependencies` (units of one level never inject each other), `minimal-change`, `delivery` (feature branches and task PRs, tests first, local checks and paid services, review as deep as the risk: none for cosmetic PRs, one round for normal ones, rounds until clean in critical zones and audits, required PR sections, merging, merge policy); subagents `architect` (Opus; grooms every M, L, and XL task before code: readiness, questions, technical spec, everything the kit requires, overlap with running work, subtasks with agent, model, tests, and estimate; owns the system's architecture and each project's structure; starts no agents), `developer` (Sonnet; Haiku for mechanical subtasks), `reviewer` (Opus; review rounds and feature audits, findings posted as PR review threads), `ux-designer` (Opus; gives a short fix spec for a UI problem the user reports; designs every M/L UI change before planning: market references, platform guidelines, every state, copy, an HTML mockup, data needs checked with a technical review; reviews built screens), `cost-analyst` (Opus; prices a plan or a feature from the code, the load profile, and current official pricing: monthly delta at the profile and ×10, cliffs, first bottleneck, cheaper options), `process-analyst` (Opus; the kit's self-improvement: weekly measures where time went and what was redone, checks whether earlier improvements helped, and proposes at most three changes to the user), `devops` (Sonnet; deploys, infrastructure, pipelines), `manual-qa` (Opus; brings the app up itself and uses it as a person would, frame by frame, with screenshots stamped with the commit: the gate before a feature merges); skills `auditing-design` (P0–P2 UX audit of an existing flow with a fix spec and a clickable mockup), `laying-out-screens` (grid, spacing, alignment, text bound to its field, and how to measure a screen), `polishing-mobile-feel` (the answer to a touch, motion, gestures, keyboard, a web page on a phone), `previewing-on-long-press` (a row held opens into a preview with actions: behavior, timings, springs, a live sample), `shaping-ux-flows` (the way to the first result, walking as somebody else, promises, small touches), `polishing-web-interfaces` (hover, focus, overlays, widths, surfaces, signs of generated design), `delivering-changes`, `shipping-feature-branch`, `running-review-loop`, `reviewing-branch`, `recording-decisions` (feature specs and ADRs), `adopting-agent-kit`, `scoping-project-rules` (split repository rules by path), `systematic-debugging`, `grinding-until-pass`, `running-mutation-tests` (after full coverage: only the lines each PR or fix changed, older code on request; survivor triage, tools per stack), `careful` (user-invoked: blocks destructive and deploy commands for the rest of the session); hooks: session start (agreement, rules, kit update in cloud sessions), subagent start (rule; repository rules for `Plan`), analyzer on edit, a local log of skill loads |
| `flutter` | Flutter apps (mobile and web from one project) | rules `architecture` (layer packages, feature folders, use cases, platforms and assembly, offline and sync levels, errors), `blocs` (one bloc per action, load / observe / action blocs), `dart` (language, accessibility), `ui` (platform look, per-platform theme, adaptive widgets, skeletons, typed navigation, copy), `data` (contract-first clients, stores, DTOs, caching), `di` (get_it, environments), `testing` (suites, widget and golden tests, screen consistency, coverage gate, local checks); skills for three scenarios — build an app from scratch (`scaffolding-flutter-app`: an empty layered project with templates, scripts, and hooks; `modeling-domain`, `handling-errors`, `theming-flutter-apps`), migrate an existing app (`refactoring-to-kit-architecture`), add features (`adding-flutter-features`) — and the building blocks (`writing-load-blocs`, `writing-action-blocs`, `observing-data`, `paging-lists`, `testing-flutter-apps`, `testing-use-cases`, `writing-widget-tests`, `creating-flutter-repositories`, `generating-api-clients`, `calling-cloud-functions`, `persisting-with-isar`, `queueing-offline-actions`, `syncing-server-changes`, `adding-flutter-auth`, `adding-flutter-routes`, `building-adaptive-widgets`, `bridging-native-code`, `tracking-analytics-events`, `configuring-flutter-flavors`, `releasing-flutter-apps`, `localizing-flutter-apps`, `setting-up-patrol`, `writing-patrol-tests`, `mocking-backend-for-tests`, `driving-flutter-app`, audits, `updating-pub-package`) plus the official Flutter/Dart skills |
| `backend` | every backend (comes with `go` and `firebase-functions`) | short stack-independent rules (procedures live in skills): `backend-architecture` (modular monolith, clean layers, one use case per action, ports and adapters, outbox, adopting a platform), `backend-api` (contract first, errors, pagination, idempotency, tenant header and delta sync when they apply), `backend-security` (baseline, authentication, authorization, Row-Level Security when multi-tenant, secrets, personal data), `backend-data` (schema, append-only, consistency, migrations, retention, time, jobs), `backend-operations` (stages 0–3 from pre-launch to scale, infrastructure, deploys, rollback, incidents, backups), `backend-testing`; skills `designing-api-contracts`, `designing-client-sync`, `isolating-tenants-in-postgres`, `keeping-data-consistent`, `auditing-backend-security`, `planning-backend-load`, `running-backend-operations`, `testing-backends` |
| `go` | Go backends | rules `go`, `go-architecture` (one binary, `internal/<module>/{domain,app,infra,api,jobs}`, strict server, use case structs, depguard, River), `go-data` (pgx, sqlc, goose), `go-testing`; skills `scaffolding-go-backend` (with templates), `adding-go-modules`, `adding-go-endpoints`, `writing-go-use-cases`, `writing-go-migrations`, `writing-go-jobs`, `testing-go-backends`, `updating-go-dependency` |
| `firebase-functions` | TypeScript Firebase Cloud Functions backends | rules `platform` (Firebase as an adopted platform: its overrides of the backend defaults), `architecture`, `data`, `testing`, `typescript`; skills `scaffolding-functions-backend` (with templates), `writing-cloud-functions`, `writing-background-functions`, `creating-firestore-repositories`, `working-with-firestore`, `securing-firebase-data`, `testing-cloud-functions`, `updating-npm-package` |
| `marketing` | a product that is to be promoted | subagent `marketer` (Opus; growth by metrics only: audit, user research, plan with channels, budget, and ranked orders for developers, questions and events for a new feature, tests of ads and offers, the weekly loop with early warnings and a hypothesis log; prepares, but never spends, publishes, or messages people); skills `auditing-growth`, `researching-users`, `planning-growth`, `measuring-growth`, `running-growth-loop`, `running-growth-tests` (with `experiment.py`: test size, result, stop rule, normal range, highest price of an arrival; `ad-accounts.md`: what agents may do in ad accounts, off by default). No rules and no hooks |

`flutter`, `backend`, and `marketing` depend on `core`; `go` and `firebase-functions` depend on `backend`. Claude Code installs dependencies transitively (enabling `go` brings `backend` and `core`). `marketing` is a plugin of its own so that repositories without promotion do not carry its skills. Each stack plugin prints its rules only when its stack is present under the session folder (its `stack-markers` file: `pubspec.yaml` with the Flutter SDK, `go.mod`, a `package.json` that depends on `firebase-functions`; `backend` lists the markers of every backend stack), so enabling or installing a stack plugin where the stack is absent costs nothing. A new stack plugin ships its own `stack-markers`, and a new backend stack also adds its markers to `backend`. Components are namespaced: `core:developer`, `core:reviewer`, `core:manual-qa`, `marketing:marketer`, `/core:delivering-changes`. The exact rule and skill list is the `rules/` and `skills/` folders of each plugin.

## Kit and repository

| Lives in the kit | Lives in the repository |
| --- | --- |
| Working agreement, workflow, subagents, hooks | `CLAUDE.md`: what the project is, Project facts, Verification, Project nuances, Specs, Related repositories |
| Stack rules and skills, written with placeholders | `.claude/rules/*.md`: project conventions on top of the kit rules — real names, paths, layout, chosen libraries and helpers, allowed exceptions |
| | `.claude/skills/<name>/`: skills that fit only that repository |
| | `.claude/settings.json`, `.mcp.json` |

Kit text never names a project, its repositories, paths, or identifiers. When a kit rule needs a project value it points to `CLAUDE.md` → Project facts or to the repository's rules. `tests/run.sh` checks for leaks against a per-maintainer, git-ignored list (`tests/forbidden.local`, one extended regex per line).

### `CLAUDE.md` sections the kit reads

- **Project facts** — platform and apps, integration and release branches (default `develop` for integration, `main` for releases), critical zones (reviewed until nothing is found; other PRs get one round), Merge policy (default: push, PRs, and merges only when the user asks; or what the agent merges itself and which critical changes wait), tech-debt list, required PR sections (for example Load, Compliance), hourly status (on by default; `off`, another interval, or `also while waiting`), test suites, E2E device, launch configs and Marionette URIs, test account and backend for live QA, UI skill, review zones, neighbors to copy.
- **Verification** — static checks, unit / integration / E2E commands, the coverage gate, git hooks (no CI is assumed).
- **Project nuances** — exceptions to the stack rules and project-only "ask first" items.
- **Specs** — where product and feature docs live.
- **Related repositories** — clients, backends, shared modules, and how to open them together.

### Repository rules

`.claude/rules/*.md` are loaded by Claude Code itself: rules without `paths:` at session start, rules with `paths:` when a matching file is read. They reach the main session and the kit's `core:architect` / `core:developer` / `core:reviewer`. The built-in `Plan` agent starts without them, so `core` hands them to `Plan` through a SubagentStart hook (`print-project-rules.sh`). Use the same front matter as kit rules (`description:`, optional `paths:`) and keep each file under 9,000 characters. Loaded rules are re-sent with every step (cheaper when cached, but they always fill the context window), so keep what a typical session loads from a repository (`CLAUDE.md`, rules without `paths:`, and the general rules its first files match) around 25–30 KB and give screens, features, later features, and tools their own path-scoped files (`core:scoping-project-rules`).

A session that starts above the repositories (a folder holding several of them, as cloud sessions over several repositories do) loads each repository's `CLAUDE.md` and its rules without `paths:` (so a neighbor's general rules are in context while working on another repository), but not its rules with `paths:` or its `.claude/skills`. There `core` lists the rules and skills per repository at session start, with the paths each rule covers (`print-nested-repositories.sh`), and the session reads the matching path rules itself. Nothing in the repository needs to change for that.

## How it reaches a session

- **Claude Code** installs the enabled plugins from this repository and keeps them updated (auto-update). Plugins cannot ship `CLAUDE.md` or `.claude/rules`, so kit rules travel through hooks (`scripts/print-rule.sh`, one hook per file, front matter stripped):
  1. **Session start** (`startup`, `clear`, `compact`): `core` prints `working-agreement.md` and its `rules/*.md` (`architecture-principles`, `architecture-principles-code`, `same-level-dependencies`, `minimal-change`, `delivery`); each stack plugin prints its `rules/*.md`. Not on `resume` — the resumed transcript already holds them.
  2. **Subagent start**: the same rules (without the agreement; `core:developer` also without `delivery`) go to `core:architect`, `core:developer`, `core:reviewer`, and the built-in `Plan` as `additionalContext` JSON — plain stdout does not reach a subagent. `Plan` also gets the repository rules; `core:manual-qa` gets the Flutter `dart`, `ui`, and `testing` rules (accessibility thresholds, the platform look, screen consistency), `core:ux-designer` the `dart` and `ui` rules. Other subagents (`Explore`) do not need them.
- **Cloud sessions** also run `scripts/update-kit.sh` at session start: in the background it refreshes the marketplace, updates the installed kit plugins, and installs plugins added since the container was built, logging to `~/.claude/plugins/agent-kit-update.log`. A session resumed from a cached container skips the environment's setup script, so this keeps the kit current; changes apply at the next session. It does nothing in local Claude Code, which auto-updates and installs only the plugins a repository enables.
- **Size limit**: Claude Code caps one hook's output at 10,000 characters and replaces anything longer with a 2,000-character preview, so every rule file and the working agreement stay under 9,000 characters (checked by `tests/run.sh`). A rule that outgrows it is split by topic or moves its procedure into a skill.
- **Edit feedback**: `check-edited-file.sh` runs after every edit, in subagents too, and reports analyzer / ESLint / gofmt and `go vet` errors in the edited file only.

## Writing skills

The same conventions hold for kit skills and a repository's own `.claude/skills`:

- **The description decides when a skill runs.** Claude Code lists every skill as `plugin:name: description` within about 1% of the context window in characters (8,000 at 200k tokens); past that, descriptions collapse to bare names and those skills stop triggering. A description is one line of at most 200 characters: what the skill covers, then "Use when …" with the words a request would use. Details go in the body. `tests/run.sh` checks the length and keeps `core` plus any one stack under 10,000 characters.
- **Gotchas are the most valuable part.** Every skill that has failed in practice ends with a `## Gotchas` list: the concrete trap, then what to do. When an agent hits a failure the skill could have prevented, the fix adds a line there (in the kit when it is generic, in the repository's skill when it names project things).
- **Don't state the obvious.** A skill carries what Claude would not do by default: the house conventions, decisions, traps, and commands; not general programming advice.
- **A skill is a folder.** Material needed only in some situations (a large template set, a reference table, a rarely used procedure) goes in a separate file the SKILL.md points to, with when to read it; repeated mechanical steps become a script in the folder instead of prose.
- **User-invoked skills** (`careful`) set `disable-model-invocation: true`: they cost nothing in the listing, and their `hooks:` apply only for the rest of the session in which the user called them.
- **Measure.** `core` logs every skill load to `skill-usage.jsonl` in the plugin's data folder (local only: date, skill, folder name, agent type). `bash ~/.claude/plugins/marketplaces/agent-kit/plugins/core/scripts/skill-usage-report.sh 30` shows loads per skill and the kit skills never loaded in 30 days: a skill that should have run there needs a better description or a trigger eval. `token-usage-report.sh 7` (same folder) reads the local session logs, spending no tokens, and shows tokens per model, project, main session vs subagents, the top sessions, and the tools whose results fill the context most. `pr-flow-report.sh <owner/repo> 7` (same folder) reads merged pull requests from GitHub and shows where their hours went, by stage and by size, the slowest ones, and the files most of them touch; `core:process-analyst` starts from it. `check-pr-evidence.sh <base> <description file | ->` (same folder) compares a pull request's description with its diff before a review and lists the test and mutation results that are missing or older than the code.

## Enabling it in a repository

In Claude Code, ask to adopt agent-kit: the `adopting-agent-kit` skill inventories the repository's existing agent setup, sorts it into kit / `CLAUDE.md` / `.claude/rules/` / `.claude/skills/`, and writes the files below. Minimal manual setup, `.claude/settings.json`:

```json
{
  "env": { "FORCE_AUTOUPDATE_PLUGINS": "1" },
  "extraKnownMarketplaces": {
    "agent-kit": {
      "source": { "source": "git", "url": "https://github.com/ddvhn/agent-kit.git" },
      "autoUpdate": true
    }
  },
  "enabledPlugins": {
    "core@agent-kit": true,
    "flutter@agent-kit": true
  }
}
```

A Go backend enables `core`, `backend`, and `go`; a Functions backend `core`, `backend`, and `firebase-functions`. Listing the dependencies explicitly keeps the settings readable, though Claude Code would add them. A repository with both an app and `functions/` enables both stacks. `autoUpdate` turns on auto-update for everyone who opens the repository; `FORCE_AUTOUPDATE_PLUGINS` keeps it on where the Claude desktop app sets `DISABLE_AUTOUPDATER=1` for its bundled CLI, which would otherwise skip plugin updates too.

Then write `CLAUDE.md` with the sections above and put project conventions in `.claude/rules/`.

## Cloud sessions

Cloud sessions (Claude Code on the web, the desktop app, and project threads on claude.ai) run in a container built from a **cloud environment**. When a session starts above the repositories, which is how cloud sessions over several repositories start, the container does not read `.claude/settings.json`. Install the kit in the environment's setup script instead.

1. Open the cloud environment's settings. In a claude.ai project: Project settings → Cloud environment → the gear beside the selected environment. For a standalone session: the environment picker → the gear beside the environment.
2. Paste into **Setup script**:

   ```bash
   exec >~/agent-kit-setup.log 2>&1
   set -x
   date
   claude plugin marketplace add ddvhn/agent-kit || true
   for p in $(python3 -c "import json,os;print(' '.join(p['name'] for p in json.load(open(os.path.expanduser('~/.claude/plugins/marketplaces/agent-kit/.claude-plugin/marketplace.json')))['plugins']))"); do claude plugin install "$p@agent-kit" || true; done
   ```

   The script installs every plugin listed in the marketplace, so a new plugin needs no change here. Stack plugins stay silent where their stack is absent. The log goes to `~/agent-kit-setup.log`.
3. Select that environment in every project or session that should get the kit. Environments belong to the account, not the project: one environment serves every project that selects it, and an edit to its script reaches all of them.
4. Start a new session and check that the working agreement is in its context.

If the kit is missing in a new session, check two things:

- Whether the project has the environment selected. Without one, sessions run on the default environment and the script never runs.
- Whether the script was skipped. A new session can resume from a cached container; `/tmp/env-manager.log` then says "Fast resume … Skipping initialization script", and `~/agent-kit-setup.log` is missing. Any edit to the setup script invalidates the cache, so the next session runs it.

### Rules in a claude.ai project chat

The project chat does not load plugins. Its rules are in `plugins/core/project-chat.md`; paste this line once into each project's instructions, and later changes happen only in the kit:

```
At the start of your work, and again each day, read https://raw.githubusercontent.com/ddvhn/agent-kit/main/plugins/core/project-chat.md and follow it as my standing rules.
```

### Hourly status in a claude.ai project

The project chat does not load plugins, so it does not know the hourly status rule. Add a line to the project's instructions: while work runs, post the hourly status described in `https://raw.githubusercontent.com/ddvhn/agent-kit/main/plugins/core/skills/delivering-changes/hourly-status.md`, and read that file before each one. Keep that path stable: projects link to it, and to `dashboard.md` and `status-dashboard/` beside it.

The status is a dashboard by default: a private page at one link, updated when there is news and always just before the hour. The project chat has no GitHub access, so let a thread keep the page and the chat post the line with the link; write "as text" in the instructions to get the message instead.

### Weekly process retro in a claude.ai project

Ask the project to create a weekly scheduled task that starts a new session, runs the process retro (`shipping-feature-branch` → Process retro) with `core:process-analyst`, and brings its proposals to the project chat. The project chat itself loads no plugins, so the retro runs in a session of its own.

### Weekly growth pass in a claude.ai project

With the `marketing` plugin: once real users arrive, ask the project for a second weekly scheduled task that starts a new session, runs the growth pass (`running-growth-loop`) with `marketing:marketer`, and brings its report to the project chat. The session needs read access to the product's numbers and a growth log that outlives it (a shared project folder or the repository).

## One-time setup per machine

1. `jq` installed (preinstalled on recent macOS), and `git`: Claude Code clones this public repository over HTTPS, so no key or sign-in is needed.
2. Open Claude Code in a repository that enables the kit and accept the trust prompt; it registers the marketplace and loads the enabled plugins.
3. Nothing else: Claude Code refreshes the kit within ten minutes after the first message of a session and applies the new version at the next start (or `/reload-plugins`). To pull a change right away: `/plugin marketplace update agent-kit`.

## Changing the kit

This is the kit repository's own process, not the branch model projects follow (`delivery` rule). Every push to `main` reaches every machine at its next session, and kit hooks run as shell scripts there. Keep `main` protected (GitHub → Settings → Branches) and the maintainer list short.

1. Enable the pre-commit check once per clone: `git config core.hooksPath .githooks`, and install `shellcheck` (`brew install shellcheck`). Optionally add `tests/forbidden.local` with the names of the projects you use the kit in. The check runs `tests/run.sh`:
   - plugin validation, JSON and script syntax, shellcheck;
   - skill / agent / rule front matter, unique skill names, one-line descriptions of at most 200 characters and the skill listing budget, every rule under 9,000 characters;
   - the `careful` hook blocking and allowing sample commands; every rule printed by a SessionStart and a SubagentStart hook, identical `print-rule.sh` copies, subagent matchers naming real agents;
   - agent tools: `architect`, `developer`, and `reviewer` can load skills, `architect` cannot start agents, `reviewer`, `manual-qa`, `ux-designer`, `cost-analyst`, `process-analyst`, and `marketer` cannot edit (the designer and the analysts write only their own outputs);
   - references: no removed paths or names (extend the list in the test when renaming), every referenced skill and `plugin:agent` exists; no project names from `tests/forbidden.local`;
   - the growth calculator: known sizes, results, stop points, and the inputs it must refuse;
   - the status dashboard: `update.py` on the example against a fake `gh`, the errors it must refuse, the page's texts;
   - the sync script and the hook outputs against sample repositories, including repository rules and plugin dependencies (a repository enabling only `go` gets `backend` and `core`).
2. Try changes before pushing, from a repository that uses the kit: `claude --plugin-dir ../agent-kit/plugins/core --plugin-dir ../agent-kit/plugins/flutter` (a Go backend: `core`, `backend`, `go`) (the sync then uses this local kit; or set `AGENT_KIT_DIR`).
3. Changed the agreement, a rule, a skill or agent description, or a hook? Run the behavior evals (real model calls, not part of pre-commit):
   ```
   claude plugin eval . --eval-dir evals --ablation none --runs 1 --model sonnet --no-publish --max-cost-usd 5
   ```
   Cases live in `evals/core/`, `evals/flutter/`, `evals/backend/`, `evals/go/`, `evals/marketing/`, and `evals/triggers/` (each names the plugins it loads; `triggers` loads every kit plugin, so its skill listing is over the 200k-context budget as in a real cloud session and shows whether a request still finds its skill), outside the plugins so they do not ship to installed copies. They check that the agreement and rules reach the main session and `developer`, that review and feature requests load `reviewing-branch` and `delivering-changes`, that the `delivery` rule reaches the session, and that a review round loads `running-review-loop`. A single failure is often model noise — re-run that case with `--case <name> --runs 3`. Results go to `evals/results/` (git-ignored).
4. Commit and push to `main`. There is no `version` field on purpose: every commit is a new version, and auto-update delivers it to every repository — the pre-commit check and the evals are the gate.
5. Vendored third-party skills keep a `SOURCE.md` (upstream, commit, local changes); re-apply local changes when updating from upstream.
6. Now and then: `claude plugin details core` (and the stack plugins) shows the always-on token cost; `skill-usage-report.sh` and `/skill-doctor` list skills that never run: sharpen their description, or drop or merge them.
