#!/bin/bash
# Where the time of merged pull requests went, read from GitHub (GET calls only,
# through `gh api`): hours from the first commit to the merge, by stage and by
# size, the slowest ones, the open ones, and the files most PRs touch (candidates
# for conflicts and queues). Branch-to-branch PRs (a feature branch whose tasks
# were merged by their own PRs, a release) are listed but not counted.
# Usage: pr-flow-report.sh <owner/repo> [days] [end]
#   days: length of the period, 1-3650 (default 7)
#   end:  how many days ago the period ends (default 0); "7 7" is the week before "7"
set -uo pipefail
repo=${1:-}
days=${2:-7}
end=${3:-0}
case "$repo" in ?*/?*) ;; *) echo "Usage: pr-flow-report.sh <owner/repo> [days] [end]"; exit 2 ;; esac
for number in "$days" "$end"; do
  case "$number" in ''|*[!0-9]*|?????*) echo "days and end must be whole numbers up to 3650"; exit 2 ;; esac
done
if [ "$days" -lt 1 ] || [ "$days" -gt 3650 ] || [ "$end" -gt 3650 ]; then
  echo "days must be 1-3650, end 0-3650"; exit 2
fi
for tool in python3 gh; do
  command -v "$tool" >/dev/null 2>&1 || { echo "pr-flow-report needs $tool."; exit 1; }
done
exec python3 -I - "$repo" "$days" "$end" <<'PY'
import collections, concurrent.futures, datetime, json, re, statistics, subprocess, sys

repo, days, end = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
now = datetime.datetime.now(datetime.timezone.utc)
until = now - datetime.timedelta(days=end)
since = until - datetime.timedelta(days=days)
NOT_HANDWRITTEN = re.compile(
    r"(^|/)(generated|goldens?|__snapshots__|node_modules)/|generated_|\.(g|freezed)\.dart$|\.pb\.go$|_gen\.go$"
    r"|\.(arb|lock|png|jpe?g|webp|svg|snap|sum)$|package-lock\.json$")
DOC = re.compile(r"\.(md|mdx|txt)$")
TEST = re.compile(r"(^|/)(tests?|patrol_test|integration_test|__tests__)/|_test\.(dart|go)$|\.(test|spec)\.[jt]sx?$")

def api(path):
    run = subprocess.run(["gh", "api", "-X", "GET", path], capture_output=True, text=True)
    if run.returncode != 0:
        sys.exit(f"gh api {path} failed: {run.stderr.strip()[:300]}")
    return json.loads(run.stdout)

def pages(path, limit, keep_going=lambda page: True):
    rows = []
    for number in range(1, limit + 1):
        page = api(f"{path}{'&' if '?' in path else '?'}per_page=100&page={number}")
        rows += page
        if len(page) < 100 or not keep_going(page):
            return rows
    print(f"Cut off after {len(rows)} rows: {path}")
    return rows

def when(value):
    return datetime.datetime.fromisoformat(value.replace("Z", "+00:00"))

def hours(start, stop):
    return max(0.0, (stop - start).total_seconds() / 3600)

def read(pull):
    base = f"repos/{repo}/pulls/{pull['number']}"
    # GitHub lists at most 250 commits and 3000 files of a pull request.
    return pull, pages(f"{base}/commits", 4), pages(f"{base}/files", 31)

def measure(pull, commits, files, owner):
    # A commit taken over from another PR (a stacked or joined branch) is that PR's time.
    # Author dates survive a rebase; committer dates say when the branch last changed.
    own = [c for c in commits if owner[c["sha"]] == pull["number"]]
    opened, merged = when(pull["created_at"]), when(pull["merged_at"])
    first = min([when(c["commit"]["author"]["date"]) for c in own if len(c["parents"]) < 2] + [opened])
    last = max([t for t in (when(c["commit"]["committer"]["date"]) for c in own if len(c["parents"]) < 2)
                if t <= merged] + [opened])
    code = [f for f in files if not NOT_HANDWRITTEN.search(f["filename"]) and not DOC.search(f["filename"])]
    return {
        "number": pull["number"], "title": pull["title"],
        "before": hours(first, opened), "open": hours(opened, last), "after": hours(last, merged),
        "total": hours(first, merged), "syncs": sum(len(c["parents"]) > 1 for c in commits),
        "size": sum(f["changes"] for f in code if not TEST.search(f["filename"])),
        "tests": sum(f["changes"] for f in code if TEST.search(f["filename"])),
        "files": {f["filename"] for f in files if not NOT_HANDWRITTEN.search(f["filename"])},
    }

closed = pages(f"repos/{repo}/pulls?state=closed&sort=updated&direction=desc", 30,
               lambda page: when(page[-1]["updated_at"]) >= since)
merged = [p for p in closed if p["merged_at"] and since <= when(p["merged_at"]) < until]
still_open = pages(f"repos/{repo}/pulls?state=open", 5)
bases = {p["base"]["ref"] for p in closed + still_open}
between = [p for p in merged if p["head"]["ref"] in bases]
merged = [p for p in merged if p["head"]["ref"] not in bases]

print(f"{repo}, {since:%Y-%m-%d %H:%M} to {until:%Y-%m-%d %H:%M} UTC: {len(merged)} merged")
if between:
    print("Branch to branch, not counted: " + ", ".join(f"#{p['number']}" for p in between))
if merged:
    with concurrent.futures.ThreadPoolExecutor(6) as pool:
        details = list(pool.map(read, merged))
    owner = {}
    for pull, commits, _ in sorted(details, key=lambda d: d[0]["number"]):
        for c in commits:
            owner.setdefault(c["sha"], pull["number"])
    rows = [measure(*d, owner) for d in details]
    total = sum(r["total"] for r in rows) or 1
    print("\nHours from the first commit to the merge (clock time; pauses, waits, and test runs included):")
    for key, label in (("before", "first commit to PR opened"), ("open", "opened to last change"),
                       ("after", "last change to merge")):
        part = sum(r[key] for r in rows)
        print(f"  {label:26} {part:7.1f} h  {part / total:4.0%}")
    print("\nBy handwritten lines, tests not counted (0-9: version bumps, documents, tests only):")
    print(f"  {'lines':>10} {'PRs':>4} {'median h':>9} {'longest h':>10} {'share of hours':>15} {'branch syncs/PR':>16}")
    for low, high in ((0, 10), (10, 100), (100, 400), (400, 1000), (1000, None)):
        group = [r for r in rows if r["size"] >= low and (high is None or r["size"] < high)]
        if group:
            name = f"{low}+" if high is None else f"{low}-{high - 1}"
            print(f"  {name:>10} {len(group):>4} {statistics.median(r['total'] for r in group):>9.1f} "
                  f"{max(r['total'] for r in group):>10.1f} {sum(r['total'] for r in group) / total:>15.0%} "
                  f"{sum(r['syncs'] for r in group) / len(group):>16.1f}")
    print("\nSlowest (first commit to opened + to last change + to merge = total h, lines + test lines):")
    for r in sorted(rows, key=lambda r: -r["total"])[:10]:
        print(f"  #{r['number']} {r['before']:.1f} + {r['open']:.1f} + {r['after']:.1f} = {r['total']:.1f} h, "
              f"{r['size']} + {r['tests']}: {r['title'][:70]}")
    counts = collections.Counter(name for r in rows for name in r["files"])
    shared = [(name, n) for name, n in counts.most_common(10) if n > 2]
    if shared:
        print("\nFiles most PRs touch:")
        for name, n in shared:
            print(f"  {n:>3} {name}")
if still_open:
    print(f"\nOpen now, {len(still_open)}, oldest first:")
    for p in sorted(still_open, key=lambda p: p["created_at"])[:10]:
        print(f"  #{p['number']} {hours(when(p['created_at']), now):.0f} h: {p['title'][:70]}")
PY
