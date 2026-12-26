---
name: auditing-growth
description: "Growth audit of a product: funnel, tracking, first visit, invitations, payment points, past campaigns; ranked findings. Use before a growth plan or when growth or sales stand still."
---

# Auditing growth

Where does the product lose people and money today, and what do we not see? Read-only: data, code, screenshots, public pages. The result ranks what to repair; the plan comes after (`planning-growth`).

## Go through, in this order

A fault higher up explains the ones below it. Look at what is being built as well as at what is live: every finding says **missing**, **in progress** (where), or **done but not released**.

1. **Can the numbers be trusted?** For each step of the funnel (`measuring-growth` → The metric list): is it recorded, where in the code, once per real event, with the source of the user, without test accounts? Compare one count with the database.
2. **The funnel**: people and share per step, by source and by week of arrival, each group with the same time to act. Fewer than about 30 people in a step → counts only, no percentages compared. No data yet → list the steps with "not measured", and judge the path from the walk (point 4).
3. **Do they come back**, in the natural rhythm of the need? If hardly anybody does, more traffic is not the next step.
4. **The first visit** of a stranger, on the most common device and a slow network, from the screenshots and timings in the brief (`core:manual-qa` walks it). None there → "not walked" among the unknowns and a request to the lead; code shows the steps, never the seconds or the impression: what does the first screen promise, how many steps and seconds to the first real result, what is asked before any value is given.
5. **The promise**: do the link, the ad, the catalog page, and the first screen say the same thing, in the words users use? How does it look beside three alternatives?
6. **Bringing others**: where does ordinary use show the product to a new person, what does that person see, does the link keep its source?
7. **Paying**: every place where an offer appears: who sees it, at which moment, how many go on, what fails; is there anything sold that nobody can find?
8. **Channels and campaigns so far**: money and hours spent, real users brought, what the log says was learned.

## Before the first users

There is no data, so the weakest step is an inference from the code and the walk, and is called so. Check instead:

- Can a stranger say after the first screen what this is and why to use it?
- Does the source survive every way in (direct link, invitation, reinstall, a second device), and are our own people and test accounts marked?
- Do the defaults fit the market: language, currency, time zone, region, formats?
- Does each funnel step have an event or a database count that has been seen arriving?
- Who owns the metric list? Use its names; gaps and contradictions with the server's own definitions are findings. Never start a second list.

## Findings

| Rank | Means |
| --- | --- |
| **P0** | Money or decisions rest on wrong numbers; people are misled; a paid path is broken |
| **P1** | The step that loses the most, or an important step nobody measures |
| **P2** | Smaller losses, batched |

Each finding: what is seen (number, place, date), who is affected and how many, why it probably happens marked as a guess, and what to do: repair, measure, test, or ask users. An unknown is not a fault: it is listed as unknown, with what would settle it. No overall score.

At most 80 lines: the weakest step in the first line, the funnel table, findings P0 to P2, unknowns, the three things to do first.

## Gotchas

- Screens are judged for design in `auditing-design`; here only what they do to the numbers. A design fault goes to `core:ux-designer` with the number.
- A step with a great share and few people is not the strength it looks like; look at how many people it is.
- Never test a paid path with real money or on production; use what the project allows for manual QA.
