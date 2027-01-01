---
name: adopting-agent-kit
description: Set up agent-kit in a repository or migrate its own agent instructions (CLAUDE.md, .claude rules, skills) onto the kit. Use when adopting the kit or cleaning up agent setup.
---

# Adopting agent-kit in a repository

Goal: the repository keeps only what is specific to it; everything generic comes from the kit. The split is in the working agreement → Where configuration lives, and in the kit README → Kit and repository.

## 1. Inventory

List every agent-facing file and folder that exists:

- `CLAUDE.md`, `CLAUDE.local.md`, `AGENTS.md`, `README.md` (AI agents section)
- `.claude/` — `settings.json`, `rules/`, `skills/`, `agents/`, `hooks/`, `commands/`
- `.cursor/` — `rules/`, `skills/`, `commands/`, `mcp.json`, `settings.json`
- `.agents/skills/`, `skills-lock.json`, `.mcp.json`
- `docs/` (feature specs, `decisions/`)

## 2. Classify every piece

Read each rule and skill and put every paragraph in exactly one bucket:

| Bucket | Goes to |
| --- | --- |
| The kit already says it (working agreement, `minimal-change`, a stack rule or skill) | delete |
| A fact: platform, apps, entry points, branches, suites, commands, ports, accounts, review zones, neighbors to copy | `CLAUDE.md` |
| A project convention on top of a kit rule: real names, paths, helpers, chosen libraries, allowed exceptions | `.claude/rules/<topic>.md` (topics mirror the kit rules: `architecture`, `dart`, `testing`, `data`, …) |
| What one screen or feature does, a later feature's rules, a tool's harness | its own `.claude/rules/screen-<name>.md`, `feature-<name>.md`, `<topic>-later.md`, or `<tool>.md` with `paths:` on its code and tests (`scoping-project-rules` → Classify) |
| A procedure only this repository needs (a pipeline, a release, a design system) | `.claude/skills/<gerund-name>/SKILL.md` |
| Generic and missing from the kit | propose a kit change to the user; until it lands, keep it in `.claude/rules/` |
| A vendored upstream skill the kit does not ship | `.claude/skills/` with its `LICENSE` and `SOURCE.md` |
| Feature behavior or a past decision | `docs/` (`recording-decisions`) |
| Contradicts the kit | ask the user: repository exception (in `.claude/rules/`, stated as an exception) or drop |

Show the user the classification (what is deleted, moved, kept, proposed for the kit) before deleting anything.

## 3. Settings

`.claude/settings.json` — merge into what exists:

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
  },
  "permissions": {
    "deny": [
      "Read(**/.env)", "Read(**/.env.*)", "Read(**/*.secret.local)",
      "Read(**/service-account*.json)", "Read(**/*-firebase-adminsdk-*.json)",
      "Read(**/*.jks)", "Read(**/*.keystore)", "Read(**/key.properties)",
      "Bash(git push --force*)", "Bash(git push -f*)", "Bash(firebase deploy*)"
    ],
    "allow": ["Bash(git diff*)", "Bash(git status*)", "Bash(git log*)", "Bash(git show*)"]
  }
}
```

- Stack plugins: `flutter@agent-kit` for Flutter apps; for a backend `backend@agent-kit` plus its stack, `go@agent-kit` for Go or `firebase-functions@agent-kit` for Firebase Functions (they depend on `backend`; list it anyway). A repository holding both (an app plus `functions/`) enables both; the default is separate repositories, linked in Related repositories on both sides.
- `marketing@agent-kit` for a product that is to be promoted: the marketer and its skills. In one repository of the product is enough, the one that holds its growth documents.
- Deny reading every secret file the repository has (check its `.gitignore`); deny deploys and force-pushes. Exclude committed example files from the deny patterns only if the agent needs them.
- Allow the read-only and verification commands listed in `CLAUDE.md` → Verification so they run without prompts.
- MCP servers the stack uses go to `.mcp.json`, and their names to `enabledMcpjsonServers` in `.claude/settings.json` (Flutter: `["dart", "marionette"]`) so nobody is asked to approve them. Flutter example:

```json
{
  "mcpServers": {
    "dart": {
      "command": "dart",
      "args": ["mcp-server", "--disable", "create_project", "--disable", "flutter_driver"]
    },
    "marionette": { "command": "dart", "args": ["run", "marionette_mcp"] }
  }
}
```

  `marionette_mcp` is a dev dependency of the app (`dart run` resolves it there); add `patrol` only when the project configures the MCP runner (`setting-up-patrol`).

`.gitignore`:

```
# Claude Code personal overrides
.claude/settings.local.json
CLAUDE.local.md
```

Delete old generated or copied rule and skill folders the kit now replaces (`.cursor/` rules, skills, and `mcp.json`, `AGENTS.md` that only points to them, `.agents/skills/*` duplicates, `skills-lock.json` entries for skills the kit now replaces; a repository-only upstream skill stays in `.claude/skills/` with its `LICENSE` and `SOURCE.md`). A `.cursor/skills/` that held hand-written skills: move those to `.claude/skills/` first.

## 4. `CLAUDE.md`

```markdown
# <Project>

<One paragraph: what it is, stack, packages / layers, entry points.>

How we work — the working agreement, workflow, subagents, skills, and stack rules — comes from the `agent-kit` plugins `core`, `backend` for a backend, and `<stack>` (`.claude/settings.json`). Project conventions on top of the kit rules are in `.claude/rules/`; this file holds the project facts. If the working agreement is not in your context, the kit is not installed: tell the user (README → AI agents).

## Project facts
- **Platform / apps:** … (entry points, e.g. `lib/main.dart` or `apps/<name>/lib/main.dart`)
- **Packages:** … (e.g. `modules/{domain,data,ui,utils,logger,localization}`)
- **Integration branch:** `develop` (everything is cut from and lands in it; an existing "Main branch" field means the same); **Release branch:** `main` (releases only; production deploys from it). Name others only when the project differs — `delivery` rule → Branches
- **Merge policy:** "default" (push, PRs, and merges only when the user asks), or what the agent may push, open, and merge itself once the checks pass and the review loop has ended, and the critical changes that still wait for the user (for example money, paid-service spend, "ask first" items, production access) — `delivery` rule → Merge policy
- **Environments:** which branch deploys where (default as in the rule: local on any branch with fakes and the demo seed; optional preview for task / feature branches, or "preview: off"; staging auto-deployed from `develop`; production from `main` with a `vX.Y.0` tag (a hotfix: `vX.Y.1` and up) after a manual approval), backend and web images promoted staging → production without rebuilding (app builds per environment from the tagged commit), staging data synthetic only, per-environment app builds and the backend each points to (the stack plugin says how), the hotfix flow, and the deploy windows (peak hours with no production deploy) — `delivery` rule → Environments
- **Critical zones:** areas whose mistakes cost money, security, or user data, reviewed in rounds until nothing is found, while other PRs get one round (default: money, billing, and payments; paid-service spend; sign-in and access; security; data loss); add the product's own areas that must not fail; separate from the critical changes in the Merge policy, though a project may list the same areas in both — `delivery` rule → Review loop
- **Tech-debt list:** the known-issues list where P1 and P2 review findings of task PRs go (a file or an issue label), triaged weekly; a thread moved there is resolved with a link to its row — `running-review-loop` → Known issues
- **Load profile** and **Paid services:** traffic figures (users, actions per day, peak share) and each paid third-party service with its plan, billing unit, budget, and where usage data is read (export, read-only key) — `core:cost-analyst`
- **Growth:** only with the `marketing` plugin: the growth plan with the portrait and the metric list (default `docs/growth.md`), the log of tests and orders (default `docs/growth-log.md`), where product events are read and by which rules they are collected, the release log, the budget and its cap, the day of the weekly pass, the kinds of small orders that need no question (default none), what agents may do in each ad account (none, read, or drafts; default none) — `marketing:marketer`
- **Estimate log:** where past tasks' estimates and actuals are kept (default `docs/estimates.md`) — `delivering-changes` → Estimate
- **Hourly status:** on by default, as a dashboard (its link and folder go here); `text`, `off`, another interval, or `also while waiting` (on the user) — `hourly-status.md` in the `delivering-changes` skill
- **Status files:** where each lead keeps its epic's counters and checklist (default `status/<epic>.md` in the folder the project's sessions share) — the same file
- **Code map:** a short section in `CLAUDE.md`: modules, where things live, key data flows; read first, updated in the same PR when structure changes.
- **Glossary:** one term per concept for code, UI copy, docs, and messages (default `docs/glossary.md`) — `architecture-principles` → Ubiquitous language.
- **Decisions log:** decisions taken without asking that outlive a PR (default `docs/decisions.md`), reviewed at the process retro — working agreement → When to ask first.
- **Process metrics:** one row per merged feature (default `docs/process-metrics.md`), compared in the process retro — `shipping-feature-branch` → Process retro.
- **Process improvements:** the log of proposed, approved, and measured changes to the way of working (default `process-improvements.md` beside the status files) — `core:process-analyst`.
- **Architecture lessons log:** one line per re-plan or design flag (default `docs/architecture-lessons.md`), read before every plan — `delivering-changes`, `planning.md` → Design right the first time.
- **Developer model:** optional pin for `core:developer` (otherwise chosen per subtask) — `delivering-changes` → Choose the model
- **Required PR sections:** extra sections every PR carries, or "none"; for Load, the load profile and performance targets it is measured against; for Compliance, the markets it is checked for (`shipping-feature-branch` → PR description)
- **Flavors and defines:** … (names, define files, which config is production)
- **Test suites:** … (unit per package, integration / E2E folder, device)
- **Live app / Manual QA:** how `core:manual-qa` brings the app up from a clean checkout: the backend (emulators or containers with the demo seed, or staging when allowed), launch configs or commands per target (the agent config with the fixed VM-service port), Marionette URI, simulators or browsers to use, test accounts, data it may create, and what it must never press (paid, outward, production)
- **UI skill:** … (the repository's design skill in `.claude/skills/`, or "none: follow neighbors and the theme")
- **Stack levels:** the levels the stack rules read, with their defaults (for Flutter: "Web", "Offline writes", "Sync", "Device signatures", "Analytics" — `scaffolding-flutter-app` step 4; a backend names multi-tenancy and its platform)
- **Markets:** where the product runs, for the Compliance section and the security rules
- **Neighbors to copy:** …
- **Review zones** (independent review): …

## Verification
Narrowest first: static check, unit, integration / E2E, codegen commands. The coverage gate and its exclusion list (coverage never drops in a PR), and the git hooks that run the checks locally (no CI is assumed). How paid providers are faked in tests, and the manual live smoke command with its spend cap, if the project has paid providers.

## Project nuances
Exceptions to the kit rules and project-only "ask first" items.

## Specs
Feature docs in `docs/` (one line each).

## Related repositories
Backends, clients, shared modules; how to open them together (`claude --add-dir …`).
```

Keep it facts only; no workflow or style rules (those are kit or `.claude/rules/`).

### Git hooks

No CI is assumed, so the hooks are the gate: a setup script or make target sets `core.hooksPath` to a committed hooks folder. Default: **pre-commit** runs the formatter, the static check, and a secret scanner (for example `gitleaks`) on staged files; **pre-push** runs the full local check from Verification (static check, codegen up to date, tests, coverage gate). The live smoke is never in a hook. Nobody skips them with `--no-verify`.

## 5. README

- `README.md` is the newcomer's guide and changes in the same PR as what it describes: prerequisites and tool versions, configuration, running locally, tests and checks, code generation, builds, and deploy once environments exist.
- `README.md` → "AI agents": where the setup comes from, one-time setup per machine (install Claude Code, `jq`, read access to the kit repository (none needed when it is public), stack tools such as the Patrol CLI, run `claude` and accept the trust prompt), how updates arrive, personal overrides.

## 6. Project readiness

On first contact with any repository, new or existing, `core:architect` (Architecture mode) or the lead audits what is there and creates what is missing (each from its default path unless `CLAUDE.md` names another):

- `.claude/settings.json` enabling the kit plugins; `CLAUDE.md` with Project facts, the **code map**, Verification (test, lint, build commands that run), and local startup and manual QA instructions;
- `docs/architecture.md`, when the system spans several repositories or its code map outgrows `CLAUDE.md`: modules and their boundaries, which repository owns each contract, where each kind of data lives, key data flows;
- `docs/infrastructure.md`: environments, hosting, services, secrets locations, consoles, how to read each system's state; a deploy runbook or repository skill `core:devops` follows;
- `docs/glossary.md`, `docs/decisions.md`, the known-issues list, `docs/process-metrics.md`, `docs/architecture-lessons.md`, `docs/estimates.md` (an empty file with its header is fine);
- for UI apps, a design-system page (components, tokens, status colors).

**One folder layout in every project** (the defaults above live here):

```
docs/
  features/        one spec per feature
  adr/             decisions with alternatives (recording-decisions)
  architecture.md  infrastructure.md  glossary.md  decisions.md  known-issues.md
  process-metrics.md  architecture-lessons.md  estimates.md
  design-system.md   (UI apps)
scripts/           setup, test, deploy, mutation entry points
.claude/           settings.json, rules/, skills/
```

The readiness check moves misplaced files into this layout (with `git mv`) and updates every reference in the same PR; a project that must differ, or already keeps specs and decisions elsewhere, names its paths in `CLAUDE.md` and nothing moves.

Report what was created and what still needs the user (credentials, console access) as Owner inputs. On every feature plan, check these for drift against the code (`delivering-changes`, `planning.md` → Read first) and fix it in the same PR.

## 7. Verify

1. Every `.claude/rules/*.md` has front matter (`description:`, optional `paths:`) and stays under 9,000 characters; what a typical session loads stays around 25–30 KB, and each `paths:` glob matches the code and tests it describes (`scoping-project-rules` → Budget, Check).
2. Grep the repository for references to deleted files, old skill names, and old marketplaces; fix them.
3. Ask the user to start a new Claude Code session and check: the working agreement is in context, `core:developer` gets the rules, the commands in `CLAUDE.md` → Verification run.

Commit as one change ("Move agent setup to agent-kit") only when the user asks; stage only these files, never unrelated work in the tree.
