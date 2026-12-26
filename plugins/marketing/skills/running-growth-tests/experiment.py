#!/usr/bin/env python3
"""The arithmetic of growth tests, so that no agent does it from memory. Standard library only.

  size   how many people each variant needs, or what a budget can detect
  read   the result of an A/B/C test: is there a difference
  stop   may an ad with too few results be switched off already
  trend  did the weeks after a release leave the path of the weeks before
  watch  is a share falling, and are there enough people to see it
  price  the most one arrival may cost

Run `experiment.py <command> --help`. Percentages are written 3% or 0.03.
"""
import argparse
import math
import sys
from itertools import combinations
from statistics import NormalDist

NORMAL = NormalDist()


def share(text):
    value = float(text[:-1]) / 100 if text.endswith("%") else float(text)
    if not 0 < value < 1:
        raise argparse.ArgumentTypeError(f"{text}: expected a share between 0 and 100%")
    return value


def lift(text):
    value = float(text[:-1]) / 100 if text.endswith("%") else float(text)
    if not 0 < value < math.inf:
        raise argparse.ArgumentTypeError(f"{text}: expected a lift above 0")
    return value


def portion(text):
    return 1.0 if text in ("100%", "1", "1.0") else share(text)


def positive(text):
    value = float(text)
    if not 0 < value < math.inf:
        raise argparse.ArgumentTypeError(f"{text}: expected a number above 0")
    return value


def whole(text):
    value = int(text)
    if value < 1:
        raise argparse.ArgumentTypeError(f"{text}: expected 1 or more")
    return value


def count(text):
    value = int(text)
    if value < 0:
        raise argparse.ArgumentTypeError(f"{text}: expected 0 or more")
    return value


def numbers(text):
    values = [float(part) for part in text.split(",")]
    if not all(math.isfinite(value) for value in values):
        raise argparse.ArgumentTypeError(f"{text}: expected numbers")
    return values


def counted(text):
    results, _, people = text.partition("/")
    try:
        results, people = int(results), int(people)
    except ValueError:
        raise argparse.ArgumentTypeError(f"{text}: expected RESULTS/PEOPLE")
    if people < 1 or not 0 <= results <= people:
        raise argparse.ArgumentTypeError(f"{text}: results must be between 0 and people")
    return results, people


def weeks(text):
    values = [(0, 0) if part == "0/0" else counted(part) for part in text.split(",")]
    if not any(people for _, people in values):
        raise argparse.ArgumentTypeError(f"{text}: nobody came in these weeks, so there is no share to read")
    if len(values) > 4:
        raise argparse.ArgumentTypeError(f"{text}: at most the last 4 weeks; older ones go into --before")
    return values


def variant(text):
    name, _, counts = text.partition("=")
    results, _, people = counts.partition("/")
    try:
        results, people = int(results), int(people)
    except ValueError:
        raise argparse.ArgumentTypeError(f"{text}: expected NAME=RESULTS/PEOPLE")
    if not name or people < 1 or not 0 <= results <= people:
        raise argparse.ArgumentTypeError(f"{text}: results must be between 0 and people")
    return name, results, people


def money(value):
    """Two decimals below 100, always rounded up; tiny prices keep two digits."""
    digits = max(0, 2 if value < 100 else 0, 1 - math.floor(math.log10(value)))
    scale = 10 ** digits
    return f"{math.ceil(value * scale - 1e-6) / scale:.{digits}f}"


def percent(value):
    return f"{value * 100:.3g}%"


def pairs(variants):
    return variants * (variants - 1) // 2


def people_needed(base, better, alpha, power):
    """Per variant, two-sided test of two shares."""
    middle = (base + better) / 2
    noise = NORMAL.inv_cdf(1 - alpha / 2) * math.sqrt(2 * middle * (1 - middle))
    signal = NORMAL.inv_cdf(power) * math.sqrt(base * (1 - base) + better * (1 - better))
    return math.ceil(((noise + signal) / (better - base)) ** 2)


def smallest_lift(base, people, alpha, power):
    """The smallest lift that `people` per variant can show, or None."""
    low, high = 0.0, 1 / base - 1
    if people_needed(base, base * (1 + high) - 1e-12, alpha, power) > people:
        return None
    for _ in range(60):
        middle = (low + high) / 2
        if people_needed(base, base * (1 + middle), alpha, power) > people:
            low = middle
        else:
            high = middle
    return high


def size(args):
    if args.variants < 2:
        sys.exit("size: a test needs at least 2 variants")
    if args.lift and (args.people or args.budget):
        sys.exit("size: give either --lift, or --people, or --budget")
    alpha = args.alpha / pairs(args.variants) / args.looks
    setting = (f"{args.variants} variants, {args.looks} look(s), "
               f"{percent(args.alpha)} false alarms, {percent(args.power)} power")
    if args.people:
        per_variant = args.people // args.variants
    elif args.budget:
        if not args.cost:
            sys.exit("size: --budget needs --cost, the price of one person entering the test")
        per_variant = int(args.budget / args.cost) // args.variants
    else:
        if not args.lift:
            sys.exit("size: give --lift, or --people, or --budget with --cost")
        better = args.base * (1 + args.lift)
        if better >= 1:
            sys.exit(f"size: a lift of {percent(args.lift)} on {percent(args.base)} is above 100%")
        per_variant = people_needed(args.base, better, alpha, args.power)
        total = per_variant * args.variants
        print(f"{per_variant} people per variant, {total} in all, to see "
              f"{percent(args.base)} become {percent(better)} ({setting})")
        if args.cost:
            print(f"cost: {money(total * args.cost)} at {args.cost:g} per person")
        if args.per_day:
            days = math.ceil(total / args.per_day)
            print(f"time: {days} days at {args.per_day:g} people a day; plan whole weeks, "
                  f"so {max(1, math.ceil(days / 7))} week(s)")
        return
    if per_variant < 1:
        sys.exit("size: less than one person per variant")
    found = smallest_lift(args.base, per_variant, alpha, args.power)
    if found and found > 1:  # nothing to plan with: few changes more than double a step
        print(f"{per_variant} people per variant: too few; only a step that grows {1 + found:.2g} times "
              f"({percent(args.base)} to {percent(args.base * (1 + found))}) would show. Measure an earlier "
              f"step or ask people instead ({setting})")
        return
    shown = (f"the smallest lift it can show is {percent(found)} "
             f"({percent(args.base)} to {percent(args.base * (1 + found))})"
             if found else "it cannot show any lift: measure an earlier step or ask people instead")
    print(f"{per_variant} people per variant: {shown} ({setting})")


def interval(results, people):
    """Wilson 95% interval of a share."""
    z = NORMAL.inv_cdf(0.975)
    rate = results / people
    scale = 1 + z * z / people
    middle = (rate + z * z / (2 * people)) / scale
    half = z * math.sqrt(rate * (1 - rate) / people + z * z / (4 * people * people)) / scale
    return max(0.0, middle - half), min(1.0, middle + half)


def difference(a, n, b, m):
    """Newcombe 95% interval of the difference b/m - a/n."""
    rate_a, rate_b = a / n, b / m
    (low_a, high_a), (low_b, high_b) = interval(a, n), interval(b, m)
    gap = rate_b - rate_a
    return (gap - math.hypot(rate_b - low_b, high_a - rate_a),
            gap + math.hypot(high_b - rate_b, rate_a - low_a))


def fisher(a, n, b, m):
    """Two-sided Fisher exact test: how often equal variants differ at least this much."""
    def log_choose(top, bottom):
        return math.lgamma(top + 1) - math.lgamma(bottom + 1) - math.lgamma(top - bottom + 1)

    total = a + b
    whole_set = log_choose(n + m, total)
    chances = {x: math.exp(log_choose(n, x) + log_choose(m, total - x) - whole_set)
               for x in range(max(0, total - m), min(n, total) + 1)}
    seen = chances[a]
    return min(1.0, math.fsum(chance for chance in chances.values() if chance <= seen * (1 + 1e-7)))


def uneven(people):
    """How likely an equal split gives groups this uneven (chi-square, any number of groups)."""
    expected = sum(people) / len(people)
    x = sum((n - expected) ** 2 for n in people) / expected
    k = len(people) - 1
    if x == 0:
        return 1.0
    # Upper tail by recurrence: k = 1 and k = 2 have closed forms, each step adds 2.
    if k % 2:
        tail, step = math.erfc(math.sqrt(x / 2)), 1
    else:
        tail, step = math.exp(-x / 2), 2
    while step < k:
        tail += math.exp((step / 2) * math.log(x / 2) - x / 2 - math.lgamma(step / 2 + 1))
        step += 2
    return min(1.0, tail)


def gap_text(a, b):
    low, high = difference(a[1], a[2], b[1], b[2])
    return (f"{(b[1] / b[2] - a[1] / a[2]) * 100:+.3g} points, "
            f"likely {low * 100:+.3g} to {high * 100:+.3g}")


def read(args):
    variants = args.variants
    if len(variants) < 2 or len({name for name, _, _ in variants}) != len(variants):
        sys.exit("read: give at least 2 variants with different names")
    for name, results, people in variants:
        low, high = interval(results, people)
        print(f"{name}: {results} of {people} = {percent(results / people)}, "
              f"likely {percent(low)} to {percent(high)}")
    if args.split == "equal":
        chance = uneven([people for _, _, people in variants])
        if chance < 0.001:
            print("BROKEN: the groups are too uneven for an equal split; find the bug in the "
                  "assignment or the tracking before reading anything else")
            return
    if args.planned is None:
        for a, b in combinations(variants, 2):
            print(f"{b[0]} minus {a[0]}: {gap_text(a, b)}")
        print("NO PLAN: no size was fixed before the start, so no winner may be named; the ranges show what is "
              "still possible. Plan the next test with `size`")
        return
    short = [name for name, _, people in variants if people < args.planned]
    if short and args.looks == 1:
        print(f"NOT FINISHED: {', '.join(short)} below the planned {args.planned} people; "
              "no winner may be named yet")
        return
    limit = args.alpha / args.looks
    compared = sorted((fisher(a[1], a[2], b[1], b[2]), a, b) for a, b in combinations(variants, 2))
    adjusted, proven = 0.0, 0
    for index, (chance, a, b) in enumerate(compared):
        adjusted = max(adjusted, min(1.0, chance * (len(compared) - index)))  # Holm
        better, worse = (a, b) if a[1] / a[2] >= b[1] / b[2] else (b, a)
        real = adjusted <= limit
        proven += real
        verdict = (f"{better[0]} is higher than {worse[0]}" if real
                   else f"{better[0]} and {worse[0]}: no proven difference")
        print(f"{verdict} (p {adjusted:.3g}, limit {limit:.3g}); {better[0]} minus {worse[0]}: "
              f"{gap_text(worse, better)}")
    if short and not proven:
        print(f"NOT FINISHED: go on to the planned {args.planned} people")
    elif not proven:
        print("FINISHED, NO DIFFERENCE PROVEN: do not extend the test; take the cheaper variant or "
              "test a bigger difference")
    else:
        print("The best rate is usually a little lucky: expect less when it runs alone.")


def few_or_less(results, expected):
    """Chance of at most `results` when `expected` were due (Poisson)."""
    return math.fsum(math.exp(k * math.log(expected) - expected - math.lgamma(k + 1))
                     for k in range(results + 1))


def stop(args):
    due = args.spent / args.target
    chance = few_or_less(args.results, due)
    print(f"{args.spent:g} spent, {args.results} result(s); an ad that meets the target of "
          f"{args.target:g} has {due:.3g} by now and this few in {percent(chance)} of cases")
    if chance <= args.risk:
        print("STOP: too few to be on target")
        return
    low, high = due, due + 10 * (args.results + 3)
    for _ in range(60):
        middle = (low + high) / 2
        low, high = (middle, high) if few_or_less(args.results, middle) > args.risk else (low, middle)
    print(f"GO ON: with no further result, stop at {money(high * args.target)} spent")


def student(chance, freedom):
    """The value a Student t variable stays below with this chance (above 0.5)."""
    front = math.exp(math.lgamma((freedom + 1) / 2) - math.lgamma(freedom / 2)) / math.sqrt(freedom * math.pi)

    def below(t, steps=400):  # Simpson's rule after t = sqrt(freedom) * tan(angle)
        end = math.atan(t / math.sqrt(freedom))
        width = end / steps
        heights = [math.cos(i * width) ** (freedom - 1) for i in range(steps + 1)]
        area = heights[0] + heights[-1] + 4 * sum(heights[1:-1:2]) + 2 * sum(heights[2:-1:2])
        return 0.5 + front * math.sqrt(freedom) * area * width / 3

    low, high = 0.0, 1.0
    while below(high) < chance:
        high *= 2
    for _ in range(60):
        middle = (low + high) / 2
        low, high = (middle, high) if below(middle) < chance else (low, middle)
    return high


def line(values):
    """Least squares line through weekly values: start, slope, typical miss."""
    n = len(values)
    mean_x, mean_y = (n - 1) / 2, sum(values) / n
    spread = (n * n - 1) * n / 12
    slope = sum((x - mean_x) * (y - mean_y) for x, y in enumerate(values)) / spread
    start = mean_y - slope * mean_x
    misses = sum((y - start - slope * x) ** 2 for x, y in enumerate(values))
    return start, slope, math.sqrt(misses / (n - 2))


def trend(args):
    before, after = args.before, args.after
    n = len(before)
    if n < 6:
        sys.exit("trend: give at least 6 weeks before the release")
    if len(after) > n / 2:
        sys.exit("trend: a path can be carried on for at most half as many weeks as it was seen; "
                 "give more weeks before or fewer after")
    same = lambda value: value
    shapes = [(before, same)]
    if min(before) > 0:  # steady growth in percent is a line in logarithms
        shapes.append(([math.log(value) for value in before], math.exp))

    def total_miss(shape):
        start, slope, _ = line(shape[0])
        return sum((value - shape[1](start + slope * x)) ** 2 for x, value in enumerate(before))

    shapes.sort(key=total_miss)
    values, back = shapes[0]
    start, slope, miss = line(values)
    if miss <= 1e-9 * max(1.0, max(abs(value) for value in values)):
        sys.exit("trend: the weeks before show no ups and downs at all, so a normal range is unknown; "
                 "check the data or give more weeks")
    print(f"the path of the weeks before goes on from {back(start + slope * (n - 1)):.4g}, "
          + (f"{(math.exp(slope) - 1) * 100:+.2g}% a week" if back is math.exp else f"{slope:+.3g} a week"))
    # Range for a new week around the path; the false alarms are shared by the weeks after.
    # Few weeks cannot tell a line from steady percent growth, so a week must leave both.
    limit = student(1 - args.alpha / len(after) / 2, n - 2)
    outside = 0
    for number, value in enumerate(after, 1):
        x = n - 1 + number
        reach = limit * math.sqrt(1 + 1 / n + 12 * (x - (n - 1) / 2) ** 2 / (n * (n * n - 1)))
        ends = []
        for shape, unscaled in shapes:
            start, slope, miss = line(shape)
            ends += [unscaled(start + slope * x - reach * miss), unscaled(start + slope * x + reach * miss)]
        low, high = min(ends), max(ends)
        place = "above normal" if value > high else "below normal" if value < low else "normal"
        outside += place != "normal"
        print(f"week {number} after: {value:g}, {place} ({low:.4g} to {high:.4g})")
    print(f"CHANGED: {outside} of {len(after)} week(s) left the path; the release is one candidate, "
          "check what else happened" if outside else
          "NO VISIBLE CHANGE: a smaller effect than these ranges cannot be seen this way")


def choose(n, k):
    return math.lgamma(n + 1) - math.lgamma(k + 1) - math.lgamma(n - k + 1)


def this_low(results, people, usual, before):
    """Chance of at most `results` if nothing changed: exact, against a goal or earlier people."""
    if before is None:
        return math.fsum(math.exp(choose(people, k) + k * math.log(usual) + (people - k) * math.log1p(-usual))
                         for k in range(results + 1))
    done, seen = before
    total = done + results
    first = max(0, total - seen)
    return math.fsum(math.exp(choose(people, k) + choose(seen, total - k) - choose(people + seen, total))
                     for k in range(first, results + 1))


def fall_shows(people, usual, fallen, seen, alpha):
    """Would `people` show this fall in 80% of cases? `seen`: people behind `usual`, inf for a goal."""
    middle = usual if seen == math.inf else (usual * seen + fallen * people) / (seen + people)
    unchanged = math.sqrt(middle * (1 - middle) * (1 / people + 1 / seen))
    changed = math.sqrt(fallen * (1 - fallen) / people + usual * (1 - usual) / seen)
    return usual - fallen >= NORMAL.inv_cdf(1 - alpha) * unchanged + NORMAL.inv_cdf(0.8) * changed


def watch(args):
    if args.goal is None and args.before is None:
        sys.exit("watch: give --goal, or --before, or both")
    windows = [("last week", args.weeks[-1])]
    if len(args.weeks) > 1:
        windows.append((f"last {len(args.weeks)} weeks", tuple(map(sum, zip(*args.weeks)))))
    if not args.weeks[-1][1]:
        print("last week: nobody came, so only the weeks together are read")
        windows = windows[1:]
    alpha = args.alpha / len(windows)
    for name, (results, people) in windows:
        print(f"{name}: {results} of {people} = {percent(results / people)}")
    references = []
    if args.goal is not None:
        references.append(("the goal", args.goal, None))
    if args.before is not None:
        references.append(("the weeks before", args.before[0] / args.before[1], args.before))
    people = windows[-1][1][1]
    for name, usual, before in references:
        worse = usual * (1 + args.change if args.bad == "high" else 1 - args.change)
        text = f"{name} ({percent(usual)})"
        alarms = []
        for window, (results, size_now) in windows:
            if args.bad == "high":  # a rise of the bad is a fall of the good
                past = before and (before[1] - before[0], before[1])
                chance = this_low(size_now - results, size_now, 1 - usual, past)
            else:
                chance = this_low(results, size_now, usual, before)
            if chance <= alpha:
                alarms.append(f"{window}, chance {percent(chance)}")
        if alarms:
            print(f"WARNING: worse than {text}: {'; '.join(alarms)}")
            continue
        if usual in (0, 1):
            print(f"TOO FEW against {text}: a share of 0 or 100% cannot say how large a change would have shown")
            continue
        if worse >= 1:
            print(f"TOO FEW against {text}: worse by {percent(args.change)} is above 100%; give a smaller --change")
            continue
        usual, worse = (1 - usual, 1 - worse) if args.bad == "high" else (usual, worse)
        seen = before[1] if before else math.inf
        if fall_shows(people, usual, worse, seen, alpha):
            print(f"QUIET against {text}: a change for the worse by {percent(args.change)} would most likely have shown")
            continue
        most = 10 ** 9
        if not fall_shows(most, usual, worse, seen, alpha):
            print(f"TOO FEW against {text}: the weeks before hold too few people to compare with")
            continue
        low, high = people, most
        while high - low > 1:
            middle = (low + high) // 2
            low, high = (low, middle) if fall_shows(middle, usual, worse, seen, alpha) else (middle, high)
        print(f"TOO FEW against {text}: silence means nothing yet; a change for the worse by "
              f"{percent(args.change)} needs about {high} people, there are {people}")


def price(args):
    if not 0 <= args.brings < 1:
        sys.exit("price: --brings must be from 0 to below 1; a loop above 1 does not last, take a cautious value")
    together = 1 / (1 - args.brings)
    worth = args.margin * args.real * together
    print(f"one arrival becomes {together:.3g} arrivals with the people it brings and is worth {worth:.4g}")
    print(f"the most one arrival may cost: {worth * args.give:.4g}")
    print(f"the most one real user may cost: {args.margin * args.give:.4g}, counted together with the invited ones")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest="command", required=True)

    def command(name, run, text):
        added = commands.add_parser(name, help=text, description=text)
        added.set_defaults(run=run)
        return added

    def common(added):
        added.add_argument("--alpha", type=share, default=0.05, help="false alarms accepted, default 5%%")
        added.add_argument("--looks", type=whole, default=1,
                           help="how many times the result will be read, the last one included")

    one = command("size", size, "How many people a test needs, or what a budget can detect")
    one.add_argument("--base", type=share, required=True, help="today's share of people who do it")
    one.add_argument("--lift", type=lift, help="the smallest relative gain worth finding, e.g. 30%%")
    one.add_argument("--variants", type=whole, default=2)
    one.add_argument("--power", type=share, default=0.8)
    one.add_argument("--cost", type=positive, help="price of one person entering the test")
    one.add_argument("--per-day", type=positive, help="people entering the test a day, all variants")
    limit = one.add_mutually_exclusive_group()
    limit.add_argument("--budget", type=positive, help="instead of --lift: what this money can show")
    limit.add_argument("--people", type=whole, help="instead of --lift: what this many people can show")
    common(one)

    one = command("read", read, "Compare the variants of a test")
    one.add_argument("variants", nargs="+", type=variant, metavar="NAME=RESULTS/PEOPLE")
    one.add_argument("--planned", type=whole,
                     help="people per variant fixed before the start; leave out when nobody fixed it")
    one.add_argument("--split", choices=["equal", "platform"], default="equal",
                     help="platform: an ad platform chose who saw what")
    common(one)

    one = command("stop", stop, "May an ad with too few results be switched off")
    one.add_argument("--spent", type=positive, required=True)
    one.add_argument("--target", type=positive, required=True, help="highest acceptable cost of one result")
    one.add_argument("--results", type=count, required=True)
    one.add_argument("--risk", type=share, default=0.05, help="chance of stopping a good ad, default 5%%")

    one = command("trend", trend, "Did the weeks after a change leave the path of the weeks before")
    one.add_argument("--before", type=numbers, required=True, help="weekly values, oldest first: 12,14,13")
    one.add_argument("--after", type=numbers, required=True,
                     help="every whole week since, their number fixed before the change")
    one.add_argument("--alpha", type=share, default=0.05,
                     help="false alarms accepted for all weeks after together, default 5%%")

    one = command("watch", watch, "Early warning: is a share worse than its goal or than before")
    one.add_argument("--weeks", type=weeks, required=True,
                     help="the last whole weeks, oldest first, at most 4: RESULTS/PEOPLE,RESULTS/PEOPLE")
    one.add_argument("--goal", type=share, help="the share we want")
    one.add_argument("--before", type=counted, help="the weeks before --weeks, added up: RESULTS/PEOPLE")
    one.add_argument("--bad", choices=["low", "high"], default="low", help="high: more is worse (complaints)")
    one.add_argument("--change", type=share, default=1 / 3,
                     help="the relative change for the worse that must not be missed, default a third")
    one.add_argument("--alpha", type=share, default=0.01,
                     help="false warnings accepted per reading and comparison, default 1%%")

    one = command("price", price, "The most one arrival may cost")
    one.add_argument("--margin", type=positive, required=True,
                     help="what one real user leaves after fees and running costs, over a stated time")
    one.add_argument("--real", type=share, required=True, help="share of arrivals who become real users")
    one.add_argument("--brings", type=float, default=0.0,
                     help="further arrivals one arrival brings by invitations (K), default 0")
    one.add_argument("--give", type=portion, default=1.0,
                     help="share of that worth we are ready to spend, default 100%%")

    args = parser.parse_args()
    args.run(args)


if __name__ == "__main__":
    main()
