---
name: running-growth-tests
description: "Small A/B/C tests of ads, offers, and features: hypothesis, size, stop rule, launch sheet, next round. Use to plan a test, compare banners, or ask which variant won or whether to stop."
---

# Running growth tests

One loop for everything that is meant to bring, keep, or earn from users: a question, a hypothesis, the smallest honest test, a decision by the rule written before the start, the next test. `marketing:marketer` runs it; the lead uses this file for a quick question ("which banner won?", "can we stop?"). **A test of ads: read `ads.md` in this folder too; before any work in an ad account, `ad-accounts.md`.** The metrics and events a test needs: `measuring-growth`.

`experiment.py` in this folder does the arithmetic (standard library, no network). Never compute a size, a p-value, or a stop point in your head:

```
python3 experiment.py size --base 5% --lift 50% --variants 3 --cost 0.40 --per-day 150
python3 experiment.py size --base 5% --variants 3 --budget 150 --cost 0.40
python3 experiment.py read A=100/1000 B=140/1000 C=105/1000 --planned 1000
python3 experiment.py stop --spent 45 --target 15 --results 0
python3 experiment.py trend --before 12,14,13,11,13,12 --after 13,19
python3 experiment.py watch --goal 20% --before 420/2100 --weeks 41/210,30/195
python3 experiment.py price --margin 1.20 --real 25% --brings 0.2 --give 50%
```

## 1. Is a test the right tool?

- **A decision hangs on it.** Write "if A wins we do …, if B wins we do …, if neither we do …". The same action three times → no test, just do it.
- **It can be big enough.** Run `size` first. When the people or the money do not reach, choose in this order: test a bigger difference (another promise, not another shade); measure an earlier step of the funnel, with the later one watched; run it longer, whole weeks, up to about 8; or do not test: ship the better reasoned variant, watch the trend, and talk to five users. Say plainly which one it is. A small product learns more from conversations than from tests it cannot finish.
- **It is allowed.** Never test on: prices shown to different people at the same time, consent and privacy choices, safety, or anything the user must approve first, unless the user approved that exact test.

## 2. The card, written before the start

One row in the growth log (`CLAUDE.md` → Project facts → Growth; default `docs/growth-log.md`):

| Field | Holds |
| --- | --- |
| Question | what we do not know and the decision it changes |
| Hypothesis | because we saw … (source), we believe that … for … will move … from … to … |
| Variants | A is today's version or the last winner; each other one differs in **one** idea |
| Main metric | one, with its exact definition (`measuring-growth`), as deep in the funnel as the size allows |
| Must not get worse | one to three numbers with their limits (for example the share who come back, complaints, cost of a real user) |
| Size and end | people per variant, the end date, how many times the result is read (`--looks`), the most it may cost |
| Rule | what is done on a win, a loss, no difference, and what ends it early (harm, a bug, the cost cap) |
| Result | counts per variant, the script's verdict, the decision, what we learned, the next test |

States: `idea` → `approved` → `running` → `decided`. Ideas are ordered by the effect on the main metric, the evidence behind them, and the cost to try; a score without evidence is only an opinion.

## 3. While it runs

- First hours: check only that it works (every variant is shown, the events arrive, the groups are as large as planned). A fault → stop, fix, start over with new people.
- Do not change variants, audience, budget, or price in the middle. If something outside changed (a release, a holiday, a mention in the press), write it on the card.
- **No looking for a winner before the end.** Reading after every visitor and stopping at the first "significant" moment finds a false winner in up to 26% of tests instead of 5% ([Evan Miller](https://www.evanmiller.org/how-not-to-run-an-ab-test.html)). Need earlier reads → plan them: `--looks 3` both in `size` and in `read`.
- Stopping for harm or for the cost cap is always allowed.

## 4. Reading it

1. Counts from the project's own data; the platform's own numbers only beside them.
2. `read` with the planned size and the same `--looks` and `--alpha` as in `size`. Nobody fixed a size before the start → leave `--planned` out: it gives ranges only, and the answer is "we cannot name a winner, here is what is still possible and the test that would tell"; never invent a plan afterwards. It says which rate is higher, not which is better: for complaints or refunds higher is worse. It refuses to name a winner in an unfinished test and in one with uneven groups.
3. Then the numbers that must not get worse, and the gain with its likely range (`read` prints it per pair): is the low end worth keeping?
4. Groups inside the result (country, device, channel) that were not on the card are ideas for the next test, never a result.
5. Write the decision and the lesson, also for losers. Most tests do not win; a log without losers is not honest.

## 5. The next round

The winner becomes A. Make two variants of it, each changing one thing (the promise, then the picture, then the words of the button), and one fresh idea so that the search does not get stuck near the first winner. Keep a winner running beside its successors: ads and texts wear out, and a first win is often partly luck. When two rounds in a row bring nothing, the idea is used up: go back to the users and the funnel for another question.

## Gotchas

- Tests "won" three times in a row by ever smaller things while the main metric stands still: the tests are about the wrong step. Take the step of the funnel that loses the most people.
- The variant with the most clicks often brings the people who leave first: read the deeper step too, even when it is only a count.
- People, not views: one person who saw an ad five times is one. Counted in views the result looks surer than it is; when only views are known, say so.
- "No proven difference" is not "they are equal": give the likely range of the difference.
- Two tests on the same people and the same step disturb each other: one at a time there.
- In a product used in groups, split by group, not by person, and count groups: friends talk, and members of one group see each other's version.
