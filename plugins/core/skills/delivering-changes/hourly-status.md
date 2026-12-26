# Hourly status

The working agreement → Communication says when it is posted. This file says how it looks and where its numbers come from.

## Form

- **Dashboard** (default): a private page at one link that is updated when there is news and always just before the hour, and one or two lines in the chat at the hour with the link, what changed, and what is needed from the user. How to keep it: `dashboard.md`; read it before the first update.
- **Text**: the message in Format below. Also the fallback by itself when the environment cannot publish artifacts.
- The user chooses: `CLAUDE.md` → Project facts → Hourly status (`dashboard` or `text`), or the user's word, which wins and is then written there. Asked for "the status" in the chat → the same form, updated first.
- When, how things are counted, and where the numbers come from are the same for both.

## When

- At the start of every hour (`:00`) in the user's current time zone while work runs: an agent, review, check, or deploy in progress, or work that needs nothing from the user. The zone comes from the session context or the user's messages, never from the server clock; it follows the user when they travel. Unknown zone → ask once, UTC meanwhile.
- One status covers all work. With several sessions or threads, only the one that talks to the user about the whole project posts it; the others keep their status files (below) current.
- Schedule the next one when posting the current one, with the scheduler the environment offers (a delayed message, a scheduled task). No scheduler → post at the first step after the hour. Work starts mid-hour → the first status is at the next `:00`.
- All work finished, paused, or waiting on the user → say so once, with what is needed, and stop; start again when work resumes. With the project's `also while waiting` setting, keep posting every hour while unfinished work waits on the user.
- Nothing new in the hour → still post, with the reason in one line under the header.
- A blocker, a finished task, or a question does not wait for the hour.
- Off or another interval: `CLAUDE.md` → Project facts → Hourly status (`text`, `off`, `every 2 hours`, `also while waiting`), or the user's word.

## Format

The look of the text form; the rules for the counters, steps, and times below hold for the dashboard's fields too. In the user's language, plain words, readable on a phone: short lines, no tables, no nested lists.

```
**Status 14:00 (Lisbon)**
🤖 3 · 🏁 ~3.5 h

**From you:** nothing.

**1. Export of foos** · ⏱ ~2 h · ~2–3 h left
🤖 2 · 💡 3 · 🔄 3 · 🔴 1 (3) · 🟡 4 · ⚖ 2
✅ Export endpoint · developer (Haiku → Sonnet) · ⏱ 1.5 h · 💡 2 · 🔄 2 · 🔴 0 (1)
⏳ Export button, fixing what the review found, PR 14 · developer (Sonnet) · ⏱ 40 min · ~10–20 min left · 🔄 1 · 🔴 1 (2)
⏳ Empty state, error state, retry button · developer (Sonnet) · ⏱ 15 min · ~20–30 min left
➡ Review of the states · reviewer (Opus) · ~15–20 min
➡ Designer check, alongside the review · ux-designer (Opus) · ~10–20 min
➡ Fix what they find · developer (Sonnet) · ~15–30 min
➡ Final audit · reviewer (Opus) · ~20–30 min
➡ Manual QA · manual-qa (Opus) · ~20–30 min
➡ Full test run and merge · project (Opus) · ~20–30 min

**2. Import of foos** ✋ · ⏱ ~1 h · ~2–3.5 h left
🤖 1 · 💡 1 · 🔄 1 · 🔴 2 · 🟡 0 · ⚖ –
⏳ Import endpoint, fixing what the review found · developer (Opus) · ⏱ 1 h · ~20–40 min left · 🔄 1 · 🔴 2
➡ Second review of the endpoint · reviewer (Opus) · ~15–30 min
➡ Import screen · developer (Sonnet) · ~40–60 min
➡ Review of the screen · reviewer (Opus) · ~15–20 min
➡ Fix what it finds · developer (Sonnet) · ~15–30 min
➡ Full test run and merge · project (Opus) · ~20–30 min

🤖 agents now · 🏁 hours until all is done · ⏱ time spent · 💡 PRs · 🔄 review rounds · 🔴 blockers: open now (found in all), one number = all open · 🟡 other findings · ⚖ decided without you · ✋ waits for you
```

- **Header**: the title; under it 🤖 with the sum over all epics and 🏁 with the hours until everything is finished, only the icons and the numbers; after an empty line **From you**, always there: "nothing", or one concrete question that can be answered from the message alone.
- **🏁 hours until everything is finished**: by the clock, until all work in progress and planned in every epic is done, the last pass over small findings, the audit, the full test run, and the merge included. One number, the upper bound, never a range. Work that runs in parallel counts once, so the longest chain of dependent tasks sets it, across epics too (one that waits for another adds up); it is never the sum of the agents' hours and never less than the largest upper bound of an epic. Time spent waiting for the user is left out. A part without an estimate → `🏁 –`. Recompute it for every status.
- **Epic title**: its name (a feature, or a standalone change), ✋ when it waits on the user, ⏱ how long it has been worked on, and the remaining range, both by the wall clock (`delivering-changes` → Estimate). The range left is the longest chain of the lines below: ⏳ lines run at the same time and count once, never added up, and so do ➡ lines that will run alongside each other. Time worked also counts parallel tasks once and leaves out the idle time when nothing ran on the epic. Never assume the current review round is the last.
- **Counter line**: one per epic, all six counters, always in this order:
  - 🤖 agents working in this epic now: every running subagent, plus the main session (`project`) while it does a task itself, not while it only waits for subagents. It equals the number of ⏳ lines, unless several agents share one task; otherwise one of the two is wrong, fix it before posting;
  - 💡 its PRs, open and merged, in all its repositories; one closed without merging is not counted; 0 until the first is open. It stands before the rounds because they add up over all PRs: 34 rounds over 15 PRs is about two each;
  - 🔄 review rounds finished over all its PRs and the audit; 0 until a review has run;
  - 🔴 blocking findings: open now, then found in all rounds in brackets (`🔴 1 (3)`). The two are equal → one number (`🔴 7`, not `🔴 7 (7)`); all fixed keeps both (`🔴 0 (7)`). The same on task lines. Blocking is what the loop's mode blocks on (P0 for a task; P0 and P1 for a feature audit). Just `0` when none were found;
  - 🟡 all other findings, in all rounds;
  - ⚖ decisions made without the user in this epic. The decisions themselves, with how to undo each, are in the project's decisions log (`CLAUDE.md` → Project facts → Decisions log), not in the status.
- **Checklist**: every task of the epic, in the order of the work, one short line per step (below); tasks one agent does together share one line, names separated by commas, with their counters added up: ✅ done, ⏳ running, ➡ next. No separate "next" block.
  - **One line per step.** Building, merging with the main branch, review, the designer's check, fixing what they found, the audit, manual QA, and the full test run with the merge are lines of their own, each with its own agent and range. The time on a line covers that step only: never "~2–3 h left, review included" on a build line, it reads as a review of 2–3 hours. A step that runs beside another says so ("alongside the review"). The same step for several tasks, done by one agent, may share a line. When a task is finished, its steps become one ✅ line.
  - Name: what it gives the user, not a branch or file name. The PR number only where the user can use it.
  - Agent (model), on **every** line, done, running, and next alike, both parts always. Model not reported → look it up before posting: the model set at the launch, else the one in the agent's definition, else the session's own model. The subagent's name without the plugin prefix (`developer`, `ux-designer`, `manual-qa`, `devops`), or `project` for the main session (the lead); `developer (Haiku → Sonnet)` when the model changed, `developer (Sonnet) → project (Opus)` when the agent did.
  - Time, right after the agent (model): ✅ `⏱` how long the task took; ⏳ `⏱` how long it has been running, then the range left (`⏱ 2 h · ~20–60 min left`); ➡ only the estimate range. ⏱ on a ⏳ line runs from the start of that step; on a ✅ line from the task's first step to its last, its reviews and fixes included. Pauses when nobody worked on it are left out; tasks sharing a line count from the first start to the last end. Running longer than its estimate → give a new range, never "0 left". Round to 5 minutes under an hour, to half an hour above.
  - The task's own 💡 PRs, 🔄 review rounds, and 🔴 blockers, written as on the epic's line, after the time; 💡 only when the line has more than one PR (without it: one PR, or none yet); a counter that is 0 is left out (`🔴 0 (2)` stays: blockers were found). An unknown one is a dash. They stand once, on the task's running or finished line, not on each of its steps. The task counters and the audit's add up to the epic's line. 🟡 and ⚖ are only on the epic's line.
- **Unknown counter or time** → a dash (`⚖ –`, `⏱ –`, `🏁 –`), never a guess and never a 0.
- **Legend**: one line at the end of every status.

## Where the numbers come from

Never from memory or a guess. The poster reads the epics' status files; it does not ask the leads and wait.

**Each lead keeps one status file per epic**: the title line, the counter line, and the checklist with one line per step as above, each task's own counters included, ready to paste, plus the time of the last update. For the dashboard it also names the epic's thread, branches, the epic it merges after, and what the estimate covers when that is only a part. Each step also has its **start and end time in UTC** (and its pauses), written at the moment the step starts, pauses, and ends, never afterwards from memory; the poster computes every ⏱ from them at the time of posting. Its place: `CLAUDE.md` → Project facts → Status files; default `status/<epic>.md` in the folder the project's sessions share. A single session that also posts the status keeps the same lines in its scratch folder.

- **Write before launching**: update the file first (the new 🤖 count, the tasks as ⏳), then start the agents. A lead that waits on agents cannot answer, so the file must already be right.
- Update it at once when an agent ends, a review round finishes, a finding is closed, a decision is made, the plan changes, or the epic starts or stops waiting on the user; not only when asked.
- **Never block on agents**: start them in the background and end the step, so a message or the hour can get through. When the environment has only blocking agents, the file written before the launch is the answer; then also finish what is ready before the launch (a green PR is merged per the Merge policy), and give each agent one step of the work, not a chain, so that messages are read in between.
- **Delays**: below the checklist, one line whenever the epic stood still for more than 30 minutes or did something twice: from–to in UTC, what it waited for or why it was redone. The process retro reads these lines; the poster does not copy them into the status.
- A file older than an hour while its epic runs → check what is really running before posting; if that is not possible, dash the counters and say when they were last known.

🏁 comes from the poster: the longest chain over the remaining ranges in all status files.

Sources for the file: times from the clock when a task starts and ends (a start missed then: the agent's launch or the branch's first commit, else a dash); agents from what the lead started and has not seen end, plus the lead itself when it does a task; PRs from the repositories' PR lists; rounds and findings from the «Review» sections of the PRs (`running-review-loop` → Threads and the round summary), a returned finding counted once; order, agents, models, and estimates from the plan's task graph (`shipping-feature-branch` → Plan the feature) or the plan's subtasks, with a task's estimate split into its steps; decisions from the decisions log.
