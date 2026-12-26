# Tests of ads with little money

Read `SKILL.md` first; this adds what is special about ads. Whether to buy ads at all is decided before, in the plan (`planning-growth` → May we buy ads at all?).

## The rounds

1. **Pick the step the money can measure**: `experiment.py size --budget … --cost …` for each step from a click down to a real user. Take the deepest one with a findable difference; note the deeper ones as plain counts. Usually a small sum can compare clicks or opened apps, and can say nothing about purchases: write that down **before** the start.
2. **Round 1: different ideas.** Three ads with three different promises from the users' own words, the same format, audience, days, and money. Three is usually the limit for a small budget.
3. **Use the platform's split test** where it has one, so that nobody sees two variants. Do not trust that the groups are alike: ad systems show each picture to the people they expect to click. In a study of 181,890 Meta A/B tests the audiences often differed substantially ([Burtch et al., 2025](https://arxiv.org/html/2508.21251v1)). So the honest result is "this ad with this platform's delivery", not "this picture is better for everybody". Read with `--split platform`.
4. **Equal ads differ too.** Three identical ad sets ended with 100, 86, and 80 results for about $1,300 in all ([Jon Loomer](https://www.jonloomer.com/results-identical-ad-sets/)). A gap like that is noise.
5. **Switch off a failing ad early** only by `experiment.py stop`: with no result at all it needs three times the target cost. The 5% risk is for one check. Checked all the time, an ad exactly on target is stopped in about one case of eight by ten target costs spent, and in more than one of four by a hundred. So check at a few planned points, or use `--risk 2%`, and stop using this rule once the ad has about ten results: then compare its cost with the target.
6. **Round 2 and on**: the winner against two variants of it plus one new idea (`SKILL.md` → The next round). Repeat the final comparison once before a large sum follows it.
7. **Raise slowly**: by about a fifth at a time, and watch the cost of a real user, not of a click; it rises with the spend. Set in advance the cost at which the raise is undone.

Every ad's words come from something: a user's quote, a fact about the product, an answer to an objection. It promises only what the first screen then shows. The angle and the copy are the marketer's; the visual design is `core:ux-designer`'s or the user's.

## The launch sheet

Nothing is launched by an agent. Where the project lets one work in the ad account (`CLAUDE.md` → Project facts → Growth; default none), read `ad-accounts.md`: it may prepare paused drafts from this sheet, and the user still switches them on. The user gets one page to work from: platform and account settings, audience, places, dates, daily and total cap, each ad's text and picture ready to paste, each link with its codes, the checks after the first hour, when to stop, and when we read it. The user launches, pays, and publishes.
