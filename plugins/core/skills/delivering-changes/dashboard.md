# Status dashboard

The dashboard form of the hourly status (`hourly-status.md` → Form): one private page at one link, updated when there is news and always just before the hour, and a line or two in the chat at the hour. Counting rules and sources are the same as for the text; this file says how to keep the page.

The template is in `status-dashboard/` next to this file: `index.html` (the page), `update.py` (checks the data, counts GitHub activity), `strings.en.json` (the page's texts), `status.example.json` (made-up data with every field). Installed kit: `~/.claude/plugins/marketplaces/agent-kit/plugins/core/skills/delivering-changes/`. A session without plugins takes the files from `https://raw.githubusercontent.com/ddvhn/agent-kit/main/plugins/core/skills/delivering-changes/`, or from a clone.

## Who updates it

One session updates the page, and it needs three things: to publish artifacts, Python, and `gh` with read access to the repositories. When the session that talks to the user lacks one of them (a project's chat usually has no GitHub), a session that has them keeps the page and, after the update before the hour, sends the poster two or three lines (what changed, what the user has to do, the finish). The poster writes to the user at `:00`.

## Set up, once per project

1. Make the dashboard's folder: `dashboard/` in the folder with the status files (`hourly-status.md` → Where the numbers come from). It holds the project's data only; the page and the script stay in the kit and are never edited in the project, a wish about the look or a chart goes to the kit.
2. Write `status.json` there after `status.example.json`, with the project's settings (Fields below).
3. The user's language is not English → `strings.local.json` in the same folder: every key of `strings.en.json` in that language, the same `{placeholders}`, a plural as an object with the language's CLDR forms (`one`, `few`, `many`, `other`).
4. Run the update below, publish `index.html`, `status.json`, `strings.json`, and `activity.json` as a new private artifact, and write its link and the folder where the next session finds them (`CLAUDE.md` → Project facts → Hourly status, or project memory). Look at the page at a phone's width before the first link goes to the user.

## When to update

- Look for news about every 15 minutes: the status files, then the work that has none. News: a step or a task finished or started, a merge, a blocker, new work, a new estimate, something for the user. Nothing new → no update.
- About five minutes before every hour, update even without news, so that the page is fresh when the chat line goes out.
- Schedule the next look before ending the current one, whatever happened in it; an extra update in between never replaces the one before the hour.
- News on the page is not a message: the chat gets its line at the hour (`hourly-status.md` → When). What the user must know at once is still told at once.
- The user asks for the status, or waits for it → fresh data first, any work on the page itself later.

The page shows when its data was updated, not when somebody last looked: that would take an update each time.

## Update

1. Read `status.json` again and bring in the status files, by the rules in `hourly-status.md`. Work without a status file counts too.
2. `python3 -I <kit>/status-dashboard/update.py <folder>`. An error → fix `status.json`; a warning → fix it or know why it is right. It writes `strings.json` and `activity.json` and copies `index.html` when the kit has a newer page. Never edit these three by hand.
3. Publish the files it names to the **same** artifact, over its current version. Never a new link, never a wider audience: the page names unreleased work. A shared or network folder can lag; wait until the new files are readable.
4. At the hour the chat gets one or two lines: the link, what changed, what is needed from the user. No copy of the page.

When all work is finished, paused, or waits on the user: one last update with the epics' new `state`, then stop (`hourly-status.md` → When). While an epic is `running`, the page warns by itself half an hour after a missed update.

Publishing fails, or there is no artifact tool → post the text form this hour, and say in one line why.

## Fields of status.json

Unknown is `null` (a dash on the page), never 0 or a guess; a counter known only in part is `"12+"`. No tokens, passwords, personal data, or names of internal systems: the page leaves the repository.

- **Settings:** `title`; `language` (a BCP 47 tag, for dates and plurals); `timeZone` (IANA) and `zoneName` (as the user calls it); `repositories` (`name` as `owner/repo`, `label` in plain words; none → no commits and PRs in the charts); `integrationBranches` (the first is where work lands; default `develop`, `main`); `decisionsLog` (default `docs/decisions.md`; its table rows with the status `for review` are counted, working agreement → When to ask first); `updateEveryHours` (default 1).
- `updatedAt`: UTC, `2030-01-31T14:00:00Z`.
- `hoursLeft`: the text form's 🏁 with one difference: it covers the epics that have an estimate, and the page says how many of all that is. `null` only when none has one. `hoursNote`: what the finish does not include, one sentence.
- `fromYou`: what the user has to do, `{text, url, linkText, note, when}`. `when: "later"` folds it away under "Needed later"; the rest is needed now. Do not list decisions to review, the page counts them.
- `news`: what changed in the last hour, `{text, url, linkText}`; drop older items at every update.
- `epics`, in the order of the page:
  - `id` (constant: the history hangs on it), `name`, `url` of its thread, `note`;
  - `state`: `running`, `waiting` (on the user), `done` (then only `name`, `url`, `note`; drop it after a day);
  - `agents`; `spent` in hours; `left` as `[min, max]` in hours;
  - `scope`: only when the estimate covers a part, for example "the mockup". The epic then does not count into the finish;
  - `after`: the `id` of the epic it merges after;
  - `sourceAt`: when its lead last changed the status file, UTC. More than an hour before the update → the page says how old the numbers are;
  - `counters`: `commits` (its own, without merge commits: `git rev-list --count --no-merges <branch> ^origin/<integration branch>`, less the branch it is built on, plus the commits of its merged PRs; `null` when nobody counted), `prs`, `rounds`, `blockersOpen`, `blockersFound`, `findings`, `decisions`;
  - `steps`: `state` (`done`, `now`, `next`), `name`, `who` (`developer (Sonnet)`), `spent` in minutes, `left` as `[min, max]` in minutes, optional `url`, `rounds`, `blockers`.

The page adds up the totals and computes dates and bars itself.

## What the charts show

`activity.json` keeps 15 days by the hour: commits (by author time, from PRs and branches, without merges) and merged PRs from GitHub; agents, open blockers, and every epic's upper bound from `status.json` at the time of the update. A chart of agents or blockers appears after three points, and so does the line that says how far the finish moved in 24 hours; that line compares only epics known at both times, so new work does not look like a delay. Missing hours stay gaps.

Leave out: percent done, commits per agent, lines of code, a finish extrapolated from the pace. They look exact and mislead.
