# Hourly status

The working agreement → Communication says when it is posted. This file says how it looks and where its numbers come from.

## When

- At the start of every hour (`:00`) in the user's current time zone while work runs: an agent, review, check, or deploy in progress, or work that needs nothing from the user. The zone comes from the session context or the user's messages, never from the server clock; it follows the user when they travel. Unknown zone → ask once, UTC meanwhile.
- One status covers all work. With several sessions or threads, only the one that talks to the user about the whole project posts it; the others keep their records (below) current.
- Schedule the next one when posting the current one, with the scheduler the environment offers (a delayed message, a scheduled task). No scheduler → post at the first step after the hour. Work starts mid-hour → the first status is at the next `:00`.
- All work finished, paused, or waiting on the user → say so once, with what is needed, and stop; start again when work resumes. With the project's `also while waiting` setting, keep posting every hour while unfinished work waits on the user.
- Nothing new in the hour → still post, with the reason.
- A blocker, a finished task, or a question does not wait for the hour.
- Off or another interval: `CLAUDE.md` → Project facts → Hourly status (`off`, `every 2 hours`, `also while waiting`), or the user's word.

## Format

In the user's language, plain words. Lines with nothing to say are left out, except **From you**.

```
**Status 14:00 (Lisbon)**

**From you:** nothing.

**1. Export of foos** · 2 h 10 min spent, ~1–2 h left
✅ Export endpoint · [PR 12](url) · developer (Haiku → Sonnet) · 🔄 2 · 🔴 1 → 0 · 🟡 3
⏳ Export button · [PR 14](url) · developer (Sonnet) · 🔄 1 · 🔴 2 → 1 · 🟡 0

**Next:**
1. Empty and error states · ~20–40 min · developer (Sonnet) · parallel with 2
2. Translations · ~10–15 min · developer (Haiku)
3. Import screen design · ~15–25 min · ux-designer (Opus)
4. Import of foos · ~1–1.5 h · developer (Opus) · after 3
5. Final audit · ~20–30 min · reviewer (Opus) · after 4
6. Manual QA · ~20–30 min · manual-qa (Opus) · after 5

**Decided myself:** the export is CSV only; undo: revert PR 12.
```

- **From you** comes first: "nothing", or one concrete question that can be answered from the message alone.
- **Task title**: time spent working (idle time excluded) and a remaining range by the wall clock (`delivering-changes` → Estimate). Never assume the current review round is the last.
- **Done and running lines**, at most 5 per task, then "and N more": what was finished this hour, then what runs now. A subtask finished in an earlier hour is dropped.
- **Next**: a separate block under each task, after an empty line: a numbered list of every subtask not started yet, in the order it will start, never cut short. Each has its estimate range and the agent with the model that will do it, plus "parallel with N" or "after N" where it matters. The audit and the QA gate are in the list. Nothing left → no block.

| Part | Meaning |
| --- | --- |
| ✅ ⏳ | done this hour, running now |
| name, PR | what it gives the user, not a branch or file name; the PR as a link once it exists |
| agent (model) | who does or did the work: the subagent's name without the plugin prefix (`developer`, `ux-designer`, `manual-qa`, `devops`), or `project` for the main session (the lead), with its model; `developer (Haiku → Sonnet)` when the model changed, `developer (Sonnet) → project (Opus)` when the agent did |
| 🔄 N | review rounds finished; "round N running" while one runs |
| 🔴 A → B | blocking findings: found in all rounds → still open now. Blocking is what the loop's mode blocks on (P0 for a task; P0 and P1 for a feature audit) |
| 🟡 N | all other findings, in all rounds |

- No review yet → leave out 🔄 🔴 🟡; zeros mean a round ran and found nothing.
- **Decided myself**: choices made this hour without the user, each with how to undo it.

## Where the numbers come from

Never from memory or a guess; an unknown value is left out.

- Agent, model, rounds, findings: the «Review» section of the subtask's PR (`running-review-loop` → Threads and the round summary). A returned finding counts once.
- Before the PR exists, or for work without one (design, QA, a deploy): the agent and model from the plan or the brief that was sent.
- **Next**: order, estimates, agents, models, and dependencies from the plan's task graph (`shipping-feature-branch` → Plan the feature); without one, from the plan's subtasks. The plan changed → the list changes in the next status.
- Remaining time: the estimate log (`delivering-changes` → Estimate).
