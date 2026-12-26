---
name: planning-growth
description: "Growth plan: positioning, what a user may cost, channels, ad budget, invitations, ranked orders for developers. Use to plan promotion, traffic, virality, a launch, or features that sell."
---

# Planning growth

For a new product, a launch, or "how do we grow?". Before it: the weakest step (`auditing-growth`) and the portrait (`researching-users`); when they do not exist, make their short version first. The metric list: `measuring-growth`. Tests: `running-growth-tests`.

## The plan

**Page one** is all the user has to read, at most 40 short lines in plain words, without references to the parts below:

1. **Where we go**: the main number today, the goal, and the step that holds it back. That may be the product and not the traffic; then say so.
2. **For whom and why us**: one sentence a user would say to a friend.
3. **What we do now**: at most three actions with who does them, the number that judges each, and the date.
4. **What we do not do**, and which number would change that. Without a budget ads are one paragraph here and nowhere else.
5. **You decide**: money, accounts, public statements, prices, orders, new data receivers, each with your recommendation.

**Below it**, each part once and only when it has something to say; what the audit or the portrait holds is linked, never repeated:

- **What a user may cost** (below), worked out before any channel is named.
- **Channels**: the two or three chosen, each with its first test, number, and date; the rest in one line each with the reason they wait.
- **Invitations** and the **landing page** (below).
- **Orders for the developers**, ranked (below).
- **Budget**, only when there is one: by month and purpose, low, middle, and high; the cap for learning kept apart from money meant to return; the number that releases the next part.
- **First weeks**: per week what is done, by whom (user, agent, developer), the goal, and what we will know at the end.

Hypotheses, tests, and their cards live in the growth log; the plan names them by title. It stops at the card: the launch sheet is made in Test mode.

## Goals before there are numbers

- Count people, not percent, and add them up: "20 invited by hand → 12 opened → 6 with a first result by week 2". The shares behind it are guesses and are marked.
- One **stop line** per stage, written before it starts: "fewer than 3 of 20 → we stop inviting and talk to them". Such small counts may stop or continue work; they never prove that one thing is better than another.
- After the first real weeks the goals are set again (`running-growth-loop` → Signals).

## What a user may cost

- **Real user**: somebody who reached activation, not a click or an install.
- `experiment.py price` (`running-growth-tests`) turns the margin of a real user into the most one arrival may cost: margin × share of arrivals who become real users × 1 / (1 − K) × the share we give away. K is how many further arrivals one arrival brings through invitations; those invited people and their payments belong to the source that brought the first person.
- **Both inputs speak of the same person.** `--margin` per activated person goes with the share who activate; a margin per registered person goes with the share who register. Mixing them cuts the worth twice. The result is always per arrival: name what an arrival is (a click, an opened page, a started app).
- **Used in groups**: count the organizer as the arrival and the members they bring as K, each with their own margin, never the whole group's money in `--margin` and the members in K again.
- Margin is revenue in a stated time after payment fees, refunds, and running costs (`core:cost-analyst` supplies them). Unknown → low, middle, and high assumptions, named as such.
- Compare with the real price of an arrival on each channel, read today on its official page or from our own first test.

## May we buy ads at all?

- The platform's price is above what an arrival may cost → ads do not pay. Say it in the first line; at most a learning test with a fixed cap, which buys an answer and not growth.
- Count the production of the ads, the tools, and taxes, not only the clicks.
- Ads on a product that people leave only buy a more expensive list of people who left: first show that some come back.

## Choosing channels

1. **From the user portrait**: where these people are at the moment the need appears, whom they ask, what they type into a search.
2. List every plausible channel, unpaid ones included: the product's own invitations and shared results, search, app or bot catalogs, communities, creators, partners, press, ads.
3. For each: why these people are there; the first small test; the cost in money **and** in hours; the time until a result; how it is measured; what it could bring at most; what forbids it.
4. Choose **two or three** for the next weeks: one that can work now by hand, one that can grow later. The rest wait in the log with a reason.
5. A channel gets a number to reach and a date before it starts. It is dropped or doubled by them.

The order for a new product: people who can be reached by hand → the product's own invitation loop → search and catalogs → partners and creators → ads.

## Invitations and rewards

- First the natural loop: does ordinary use already show the product to somebody new (a shared result, a joint task)? Make that moment better before paying for invitations.
- Measure per cycle: how many people one arrival invites on average × the share of them who come = **K**; and the days a cycle takes. With K below 1 the loop does not grow by itself; it multiplies every other channel by 1 / (1 − K): 0.2 gives 1.25.
- A reward: for both sides, small, in the product's own value, given when the invited person has done something **real**, with a cap per person and a rule against own second accounts. Its cost per really new user is compared with the other channels.
- Some would have come anyway: give the reward to a part of the groups first and compare.
- No sending to somebody's contacts and no pre-checked sharing. A message a user sends to the same group may hold what the group already sees; a public card or a link that others can open shows nothing about other people without their consent.

## A landing page

Needed when people come from places that show only a link (search, press, creators, ad platforms that demand a real page), or when the product cannot explain itself before it opens. Not needed when people come from a chat straight into the product and its first screen says the same thing. When it is, the plan holds:

- **Purpose**: one action, one kind of visitor per page.
- **Contents**, in this order: the promise in the users' words → the product at work → how it goes in three steps → proof that is true → answers to the two or three brakes from the portrait → the same button again. Price and data handling where people ask for them.
- **When**: the channel that needs it, and the date.
- **The number**: share of visitors who press on, and the share of those who reach the first result; the source passes through the button.

The look is made by `core:ux-designer`, the page by the developers as an order.

## Orders for the developers

The marketer may ask for features that would sell, keep, or bring people better, and for changes of the funnel and the events. An order is a hypothesis about a number, not a wish:

| Field | Holds |
| --- | --- |
| Order | what the user will be able to do, in one sentence; no screens and no technical shape |
| Why we believe it | the evidence: a step of the funnel, users' words, a test; "guess" when it is one |
| Step and effect | which metric moves, from what to what, low, middle, and high; how many real users or how much money a month that is |
| Smallest version | the least that shows whether it works: often a text, a link, a page, or doing it by hand for ten users |
| Events | question → decision → event (`measuring-growth` → Questions before events) |
| Judged | the kind of evidence (split, stages, cohorts, trend), the size, the date, the number that counts as success |
| If it fails | taken out, changed, or kept for another reason |

- **Repairs come first, unranked**: a broken path or a missing measurement moves no number itself but makes the others readable. At most two, named as such.
- Nothing already in progress or done is ordered again (the agent's rule: missing, in progress, done).
- At most **five** orders at a time, repairs included, ranked by the middle effect × how sure we are, against the effort. The effort comes from `core:architect`; before that write "effort unknown", never an estimate of your own.
- Repairing the weakest step usually stands above new features. An order for a step that nearly nobody reaches yet goes down.
- **The user approves the list; only then does it become work** (small kinds a project frees from the question: `running-growth-loop` → What the loop may do alone). Each approved order goes to the lead as a normal request (`delivering-changes`): architect, designer, developers, review. Nobody builds from the marketer's text directly, and an order does not overrule running work.
- A paid feature, a price, a limit, a reward, or a change to what is free is marked: the user decides it on its own.
- On its date each order gets its result in the growth log, also when it did nothing. The share of orders that moved their number is shown with the next list.

## Never

Bought followers, reviews, or votes; invented quotes, numbers, or scarcity; pretending to be an ordinary user in a community; unsolicited mass messages; advertising that is not marked as such; use of personal data beyond the consent; a competitor's name or design in a way that misleads. When a channel's rules or a country's law is unclear, the user decides, with the question written out.
