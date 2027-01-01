---
name: shaping-ux-flows
description: "UX of a flow: first result, clear states and words, small touches. Use when designing or auditing a flow."
---

# Shaping a flow

What the lenses of the audit and the designer's checklist do not say. Layout is in `laying-out-screens`, the hand in `polishing-mobile-feel`.

## 1. The way to the first result

1. Name the **first result**: the moment the product has proved itself («the bill is split and everybody sees their part»), not «signed up».
2. List **every** step to it from a cold start: screens, fields, choices, permissions, waits. Count them.
3. Each one must defend itself: without it, is the first result impossible right now? If not: drop it, fill it in, or ask **after** the result.
4. Put what is left in the order of the person's own story and count again. Both numbers go into the spec.

- **No tour** by default. The first screen shows the one next action, and the hint stands where it is needed. A tour comes only after people were seen to fail without it.
- **Never ask** for what the product knows, can work out, or was told a screen ago. A guess is shown filled in and easy to change; it is never applied in silence.
- **The second time is shorter than the first**: the last choice is offered where it is likely to be right. Count the steps of a repeat too.

## 2. Walk it as somebody else

Each of these finds what a careful walk does not. Take the two or three that fit the product.

| Who | How they walk |
| --- | --- |
| In a hurry, one hand | the thumb only, reads the biggest words, taps twice, never scrolls to look |
| Interrupted | leaves in the middle of every step, comes back in ten minutes and the next day: what was typed is there, and it is clear where they were |
| Invited by somebody | lands in the middle from a link, knows no word of the product and did not choose it |
| Takes every word literally | does exactly what the label says; asks at each choice what happens if they are wrong |
| Comes back after months | remembers nothing, has old data |

## 3. Wrong but sure

The costliest problem is the one nobody notices: the person finishes, is content, and the result is wrong (the wrong person, currency, or day). Nobody complains and every funnel is green.

- For each flow, write what somebody can get wrong **and still see success**. That screen must show the result in words they can check before or right after the action («Anna pays 30, you get 60 back»), not only «Saved».
- Rank by people × how often × what it costs them. Between two of one size, the one they cannot see goes first.
- Split the results of a test run into four: right at once, right after a detour, **wrong and did not notice**, gave up. «Finished» alone hides the third.

## 4. Promises the screen makes

- **Refused is not the same as no answer.** After a lost connection or a timeout the result is unknown: never «not saved», but what may have happened, and that a repeat does no harm (only if it is true).
- **Undo promises only what it can take back.** List what the action sets off. A message that has gone out stays out: say so, and what to do next.
- **Odd is asked about, impossible is refused.** No error while somebody is still typing. An unusual value is kept and asked about, with the likely one offered; nothing is changed in silence. The harmless answer stands where the previous button was, so that a double tap confirms nothing.
- **Leaving is as easy as joining**: turning off, leaving, deleting, and declining take no more steps than the way in, and «No» is worded without guilt.
- A switch is named by what happens when it is **on**.

## 5. Small faults a walk passes by

- **What can be changed looks changeable.** A big sum that may be typed over, drawn like a headline, is taken as fixed, and the whole amount is recorded instead of a part: a field, a caret, or a word beside it.
- **A whole that is being divided stays in sight** beside its parts: «1,000 of 1,000 shared, 0 left», not only «all shared».
- **The likely answer is one tap away.** A calendar opened on the 1st hides yesterday behind a small arrow: «Today» and «Yesterday» stand first.
- **A confirmation says who and what**: «Anna checked this number today», not «Confirmed».
- **What was just done is there to be found**: the new record with its state, and a way to open, correct, or take it back. A row that waits for somebody else is not a dead row.
- **A name put into a sentence** must survive the language's cases and genders; word the sentence so that the name stands alone.
- **The way out is called the same** on every sheet, and beside a payment never «Cancel» when it only closes.
- **Empty is three things**: nothing yet (what will be here, and the first step), all done (calm), nothing found (what was searched, and a way to clear it). Never shown while still loading.
- **A number that failed to load is absent or marked, never 0**, and an old one says from when it is.
- **The third same failure** says something new and offers another way.

## 6. Small touches

A touch is a useful answer with character, not decoration. Look for it where the person feels something: the first result, the end of a long job, relief after a worry, a wait, a mistake put right. Settings, forms, and everyday saves get none: there, fast is the nicest thing.

It passes only when all are true:

- it tells or saves something: without it the screen is poorer, not just plainer;
- it costs no tap, no wait, and no reading before the next step, and never holds back a result;
- another product could not take it over unchanged;
- it is still pleasant the hundredth time. What comes many times a day is nearly invisible; what comes once a trip or a year may be bigger;
- nobody who just lost money, data, or access sees a joke;
- it is clear with sound, motion, and vibration off, and cheap to draw on a weak device.

At most **five** ideas at a time, best first: the screen, what happens, what it gives the person, what it costs to draw. New product behavior waits for the user's pick (`minimal-change`).

## Sources

In our own words, after: the references `onboard`, `delight`, and `critique-rubric` of [Impeccable](https://github.com/pbakaus/impeccable) (Apache 2.0, b6ac55d); `ux-heuristics` and `microinteractions` of [Wondel.ai skills](https://github.com/wondelai/skills) (MIT, 02440a9); `onboarding` of [Marketing Skills](https://github.com/coreyhaines31/marketingskills) (MIT, 47035bb); `better-writing` of [Jakub Krehel's skills](https://github.com/jakubkrehel/skills) (MIT, e52d6b0); `states` of [Raphael Salaja's skills](https://github.com/raphaelsalaja/skills) (MIT, 80c0b85). Read 2027-01-01.
