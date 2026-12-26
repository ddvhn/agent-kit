---
name: running-growth-loop
description: "Regular growth pass: numbers against goals, early warning, hypotheses closed, next orders, lessons kept. Use for a weekly growth report, on a schedule, or \"are we going the wrong way?\"."
---

# Running the growth loop

An action is expected to move a number; the number says whether it did; the answer chooses the next action. This file keeps that chain running. Single steps are in the other skills: metrics and releases `measuring-growth`, tests `running-growth-tests`, new hypotheses and orders `planning-growth`.

## When it runs

- **Weekly**, soon after the project's week has closed, always on whole weeks; and on request. The brief is the same: Reading mode of `marketing:marketer`.
- **Who schedules it**: the project's orchestrator (the lead when there is none), after the user agreed, with the scheduler the environment offers, in a session that loads this plugin and can read the data. No scheduler → the lead proposes the pass at the first session of a week.
- **Start** when real users arrive and the events are seen. Before that there is nothing to read: one check that measuring works, no weekly reports about zeros.
- **Between passes**, only while an ad runs or in the first days after a release: a short look for BROKEN and for the cost cap, nothing else.
- A pass that found no data twice in a row reports that once and asks whether to pause.

## The pass

1. **Remember**: read the growth log first: open hypotheses, results due, lessons, the actions proposed last time and whether they were done.
2. **Is the measurement whole?** Every event of the funnel arrived on every day it should have, once each; "unknown" sources did not jump. In doubt → BROKEN, and no other verdict on that number.
3. **Compare**: each number of the metric list against its goal and against its earlier weeks. Give people the same time to act; those who came too late are left out.
4. **Signal**: exactly one level per number (below), by the calculator.
5. **Cause**, for a WARNING or BROKEN: measurement → what changed (release, campaign, price, season) → which source, language, or device → which step. Name the first thing that explains it and what would prove it; "cause not found" is allowed.
6. **Close hypotheses**: each one whose date has come is decided by its own rule: **confirmed**, **refuted**, or **not decidable** with the reason. Not due yet → "running", no opinion. One extension at most, with a new size and date; after that it is "not decidable".
7. **Next actions**: at most three, each tied to a signal, a decided hypothesis, or the weakest step. Work for developers is an order (`planning-growth` → Orders for the developers). Something that must stop comes before something new. Never more than five orders open.
8. **Write down** (below), then the report.

## Signals: how much data a warning needs

```
python3 experiment.py watch --goal 20% --before 420/2100 --weeks 41/210,30/195
```

`experiment.py` is in the `running-growth-tests` folder. `--weeks` holds the last whole weeks, oldest first, at most four; `--before` the weeks before those, added up; `--bad high` is for complaints or refunds. It checks the last week and all the given weeks together, so it sees a sudden fall and a slow one.

| Level | When | What happens |
| --- | --- | --- |
| **BROKEN** | events stopped, doubled, or lost their source | told at once; repaired before anything is decided |
| **WARNING** | `watch` says so | told at once, not at the next report: cause, what it costs per week, one proposal |
| **BEHIND** | under the goal, and `watch` is QUIET | a fact, no alarm; four weeks in a row → the goal or the plan is wrong, a question for the user |
| **TOO FEW** | `watch` says so: a fall of a third would not be seen yet, whether the number stands above or under the goal | counts instead of percent, how many weeks until it can be seen, and what users say in talks |
| **FINE** | at or above the goal, and `watch` is QUIET | nothing |

- Two comparisons in one call: a WARNING in either one counts; otherwise the goal decides the level, and the earlier weeks only when there is no goal.
- **Rule of thumb**: to see 20% fall by a third against a goal takes about 330 people in one week or 400 over several, 5% about 1,600 or 1,800; against a short past more. With fewer, watch an earlier step of the funnel or a longer time; do not lower the bar.
- A warning fires falsely in at most 1% of comparisons. Ten numbers read weekly still give about one false one in ten weeks: watch **at most five** numbers for warnings, the main metric and its weakest steps first.
- **Counts** (real users per week) have no "out of": against the earlier weeks use `trend --alpha 1%` with the last week as `--after`, from the seventh week on. "Below normal" is a WARNING; "above normal" is not. "Normal" is FINE only when the low end of the printed range is at least two thirds of the path; otherwise it is TOO FEW, which is the usual case below about a hundred a week. Before the seventh week a count is compared with the goal only, without an alarm. A count of zero where every earlier week had several is BROKEN until somebody has explained it.
- First goals are guesses. Set them again after the first real weeks, once, in the open: the old goal and the reason stay in the log. Never move a goal to make a report look better.

## The growth log is the memory

`CLAUDE.md` → Project facts → Growth; default `docs/growth-log.md`. Add and update rows; hypotheses and readings are never deleted. **The next pass runs in a new session and knows only what was saved**: the lead keeps the log where every session of the project finds it (a folder they share, or the repository by a small `docs/` branch and the project's merge policy) and saves it before the report goes out. A pass that finds no earlier log says so in its first line.

- **Hypotheses**, tests and orders alike, with the card's fields and the states of `running-growth-tests` → The card; a decided one also holds confirmed, refuted, or not decidable.
- **Readings**: one row per pass: week, main metric against goal, signals, what was proposed, what was done.
- **Lessons**: one line each: what we now know, from which test or reading, how sure, where it holds (these users, this channel). A lesson that later data contradicts is marked, not removed.
- A refuted idea comes back only with new evidence, and says which. When the lessons outgrow one page, join those that say the same.

## The report

At most 40 lines; in a quiet week five: the verdict, the main metric, "nothing to decide".

1. **Verdict**: one line: towards the goal, away from it, or too few people to say, and by which number.
2. **For the user to decide**, if anything: the proposal, its cost, your recommendation.
3. **Signals**: BROKEN and WARNING with their cause; BEHIND in one line each; then a small table: number, goal, this week, earlier weeks, level. By source: cost, real users, cost of a real user.
4. **What our actions did**: releases, campaigns, and orders with the number each should have moved, what happened, and how strong the evidence is (split, stages, cohorts, trend). Each campaign and test gets one word: **keep**, **change**, **stop**, or **check the data**.
5. **Next**: at most three actions with who does them and the date they are judged. Then the lesson of the week, if there is one.
6. Facts, guesses, missing.

## What the loop may do alone

Read, calculate, warn, write its documents, and propose; where the project's level for an ad account is "drafts", the lead also pauses an ad by its card's rule (`ad-accounts.md` in `running-growth-tests`). Money, publishing, messages, prices, and orders for developers wait for the user. A project may name kinds of small orders that need no question (`CLAUDE.md` → Project facts → Growth, for example "an event for an existing screen"); the lead then runs them as normal requests, and the report lists them. A pass whose proposal got no answer repeats it once, shorter, and goes on with what does not depend on it.
