---
name: shaping-ux-flows
description: "UX of a flow: first result, clear states and words, small touches. Use when designing or auditing a flow."
---

# Shaping a flow

Steps for designing a flow and walking it. A plain look at a screen finds the plain faults without this file (two blind tests), so only what a look does not do is here.

## 1. The way to the first result

1. Name the **first result**: the moment the product has proved itself («the bill is split and everybody sees their part»), not «signed up».
2. List **every** step to it from a cold start: screens, fields, choices, permissions, waits. Count them.
3. Without this step, is the first result impossible right now? If not: drop it, fill it in (shown, easy to change), or ask **after** the result.
4. Count again, and count the steps of a repeat, which must be fewer. The numbers go into the spec. No tour unless people were seen to fail without it.

### Never demand what the app can do without

On **every** screen, not only on the way to the first result: for each required field, choice, tap, confirmation, and screen, ask **what breaks if it is skipped**.

- **Nothing breaks** → it is optional or gone, and the main button works without it. A problem report goes out with one tap when the log goes along; words are welcome, not demanded. An expense is saved without a second person when it can stand alone.
- **The app knows or can work it out** (the log, the last choice, the date, a likely default) → it fills it in, shown and easy to change.
- **Something does break** → ask, as late as possible, and say why.
- A disabled main button with «fill in …» beside it is the sign to look for: each one must name what would break.

Stays a question: what can't be undone, moves money, or shares somebody's data. There a guess may be filled in, never carried out.

## 2. Walk it as somebody else

Take the two or three that fit the product.

| Who | How they walk |
| --- | --- |
| In a hurry, one hand | the thumb only, reads the biggest words, taps twice, never scrolls to look |
| Interrupted | leaves in the middle of every step, comes back in ten minutes and the next day |
| Invited by somebody | lands in the middle from a link, knows no word of the product and did not choose it |
| Takes every word literally | does exactly what the label says; asks at each choice what happens if they are wrong |
| Comes back after months | remembers nothing, has old data |

## 3. Wrong but sure

The costliest problem is the one nobody notices: the person is content, and the result is wrong (the wrong person, currency, or day).

- For each flow, write what somebody can get wrong **and still see success**. That screen shows the result in words they can check («Anna pays 30, you get 60 back»), not only «Saved».
- Split the results of a test run into four: right at once, right after a detour, **wrong and did not notice**, gave up.

## 4. Promises the screen makes

- **Refused is not the same as no answer.** After a timeout the result is unknown: never «not saved», but what may have happened, and that a repeat does no harm (only if it is true).
- **Undo promises only what it can take back.** A message that has gone out stays out: say so, and what to do next.
- **Odd is asked about, impossible is refused.** The harmless answer stands where the previous button was, so that a double tap confirms nothing.
- **A number that failed to load is absent or marked, never 0**, and an old one says from when it is.

## 5. Small touches

A useful answer with character, where the person feels something: the first result, the end of a long job, a mistake put right. Settings, forms, and everyday saves get none. It passes only when all are true:

- it tells or saves something, and costs no tap, no wait, and no reading before the next step;
- another product could not take it over unchanged, and it is still pleasant the hundredth time;
- nobody who just lost money, data, or access sees a joke;
- it is clear with sound, motion, and vibration off, and cheap to draw on a weak device.

At most **five** ideas at a time, best first. New product behavior waits for the user's pick (`minimal-change`).

## Sources

In our own words, after: the references `onboard`, `delight`, and `critique-rubric` of [Impeccable](https://github.com/pbakaus/impeccable) (Apache 2.0, b6ac55d); `ux-heuristics` and `microinteractions` of [Wondel.ai skills](https://github.com/wondelai/skills) (MIT, 02440a9); `onboarding` of [Marketing Skills](https://github.com/coreyhaines31/marketingskills) (MIT, 47035bb); `better-writing` of [Jakub Krehel's skills](https://github.com/jakubkrehel/skills) (MIT, e52d6b0); `states` of [Raphael Salaja's skills](https://github.com/raphaelsalaja/skills) (MIT, 80c0b85). Read 2027-01-01.
