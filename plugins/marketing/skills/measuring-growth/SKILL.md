---
name: measuring-growth
description: "Growth metrics: the funnel and metric list, events a feature must send, where users came from, effect of a release. Use for funnels, tracking plans, source links, or did it help."
---

# Measuring growth

## The metric list

One list per project (`CLAUDE.md` → Project facts → Growth; default `docs/growth.md`), one owner, every number defined once. Every report, dashboard, and test uses its names.

- **One main metric**: how many people really got what the product is for in a period (a shared bill settled, a lesson finished), not visits, installs, or registrations. Revenue is beside it, not instead of it.
- **The funnel to it**, five to seven steps in the user's order: saw → came → first real result (activation) → came back → brought somebody → paid. Each step has: what counts, out of whom, within how many days, the source of the data, today's value or "not measured".
- **Guards**: what must not be sold for growth (complaints, refunds, deletions, load time, cost per active user).
- **Natural rhythm**: "came back" is measured in the rhythm of the need. A product for trips or taxes is judged by the next trip or the next year, not by daily visits.
- **Cohorts**: compare people by the week they came and give each the same time to act. Somebody who still has days left is "too early", not "lost".
- **What judges what**: the product by the main metric; a channel or an ad by the deepest step its size can show, named on its card, with the steps after it watched.
- One metric without a decision behind it leaves the list.

## Questions before events

The marketer names the questions; the architect puts the events into the plan; the developer builds them with tests. For a feature that needs it (`delivering-changes`, `planning.md` → Specialists), write at most **three** rows:

| Question about use or sales | Decision it changes | Event and properties | Already there? | Read on |
| --- | --- | --- | --- | --- |

- Start from what must be decided: does anybody find it, do they finish it, where do they stop, does it bring people back, does it sell. No decision → no event.
- Use existing events and server data first: what the database already knows needs no event.
- The usual minimum for a flow: it was opened, it succeeded (counted where the result is saved, not on the tap), it failed or was left with the reason as an enum. A paid step also needs: offer seen, payment started, paid.
- Properties are ids, enums, counts, and durations. No names, contacts, free text, amounts tied to a person, or message contents. The project's own analytics rules and consent win over any question; a new data receiver is for the user to approve.
- Each event is an acceptance criterion with a test. On the running build manual QA walks the flow once and the events are found in the received data, once each, with the right properties and source.
- "Read on" is a date. On it the marketer answers the question, writes it into the growth log, and proposes to delete events nobody used.

## Where a person came from

- Every link we place carries channel, campaign, and creative as short codes from **one** table in the metric list; one link per place. Check that the landing address still has them after redirects and inside the app that opens it.
- Store the first source once with the new user and never overwrite it; keep the latest one beside it when the purchase needs it.
- An invited person has the source "invitation" and keeps the inviter's first source as the root, so that the full worth of a channel can be seen.
- No code → "unknown", shown as its own row. A large "unknown" is a finding.
- Ask new users "where did you hear about us?" once, optionally, where the product allows it: friends, chats, and videos leave no trace in links.
- Platforms count generously, each in its own window: never add their results together. The number of new and paying users comes from our own data; platforms only explain it. When it matters whether a channel brings people who would not have come anyway, switch it off in some places or weeks and compare.

## The effect of a release or a change

From strongest to weakest; use the strongest the project can afford and name it in the report:

1. **A split**: the feature behind a flag, shown to half (`running-growth-tests`).
2. **A staged rollout**: compare those who have it with those who do not yet, in the same days.
3. **Cohorts**: people who came in the weeks after against the weeks before, the same number of days each.
4. **The trend**: `experiment.py trend` (`running-growth-tests`) with at least six weeks before, eight or more if they exist, and at most half as many after. It carries the path of those weeks on, growth included, and asks whether the weeks after left it. Fix the number of weeks after in advance and give them all in one call; repeating it every week brings false alarms. "No visible change" means only that the effect is smaller than the range.

- The release log gives date and version; every chart and report marks them. Before the release write down which metric should move, in which direction, and when it will be read; a search through all metrics afterwards always finds one that moved.
- Before/after never proves the cause. List what else happened: season, holidays, ads, price, other releases, a change in the tracking itself.
- Many releases in one week cannot be told apart: judge the week, or split the important one.
- People who chose to use a feature are not comparable with those who did not; they were more active before.

## When a number looks wrong

First doubt the measurement: did the event change, is it sent twice, did a filter or time zone change, are test accounts in it. Until that is settled no decision is based on it, and the report says so in its first line.
