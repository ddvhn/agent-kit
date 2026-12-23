#!/bin/bash
# Where the time of merged pull requests went, read from GitHub (GET calls only,
# through `gh api`): hours from the first commit to the merge, split into
# before the PR, in review and fixes, and after the last change; by size, the slowest ones,
# and the files most PRs touch (candidates for conflicts and queues).
# Usage: pr-flow-report.sh <owner/repo> [days]   (default 7)
set -uo pipefail
repo=${1:-}
days=${2:-7}
case "$repo" in ?*/?*) ;; *) echo "Usage: pr-flow-report.sh <owner/repo> [days]"; exit 2 ;; esac
case "$days" in ''|*[!0-9]*) echo "days must be a whole number"; exit 2 ;; esac
for tool in python3 gh; do
  command -v "$tool" >/dev/null 2>&1 || { echo "pr-flow-report needs $tool."; exit 1; }
done
exec python3 -I - "$repo" "$days" <<'PY'
import collections, concurrent.futures, datetime, json, re, statistics, subprocess, sys

repo, days = sys.argv[1], int(sys.argv[2])
now = datetime.datetime.now(datetime.timezone.utc)
since = now - datetime.timedelta(days=days)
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

def pages(path, keep_going=lambda page: True, limit=10):
    rows = []
    for number in range(1, limit + 1):
        page = api(f"{path}{'&' if '?' in path else '?'}per_page=100&page={number}")
        rows += page
        if len(page) < 100 or not keep_going(page):
            break
    return rows

def when(value):
    return datetime.datetime.fromisoformat(value.replace("Z", "+00:00"))

def hours(start, end):
    return max(0.0, (end - start).total_seconds() / 3600)

def measure(pull):
    base = f"repos/{repo}/pulls/{pull['number']}"
    commits, files = pages(f"{base}/commits", limit=3), pages(f"{base}/files", limit=30)
    times = [(when(c["commit"]["committer"]["date"]), len(c["parents"]) > 1) for c in commits]
    opened, merged = when(pull["created_at"]), when(pull["merged_at"])
    first = min([t for t, _ in times] + [opened])
    last = max([t for t, is_merge in times if not is_merge and t <= merged] + [opened])
    code = [f for f in files if not NOT_HANDWRITTEN.search(f["filename"]) and not DOC.search(f["filename"])]
    return {
        "number": pull["number"], "title": pull["title"],
        "before": hours(first, opened), "review": hours(opened, last), "after": hours(last, merged),
        "total": hours(first, merged), "syncs": sum(m for _, m in times),
        "size": sum(f["changes"] for f in code if not TEST.search(f["filename"])),
        "tests": sum(f["changes"] for f in code if TEST.search(f["filename"])),
        "files": [f["filename"] for f in files if not NOT_HANDWRITTEN.search(f["filename"])],
    }

closed = pages(f"repos/{repo}/pulls?state=closed&sort=updated&direction=desc",
               lambda page: when(page[-1]["updated_at"]) >= since)
merged = [p for p in closed if p["merged_at"] and when(p["merged_at"]) >= since]
opened = pages(f"repos/{repo}/pulls?state=open")
print(f"{repo}, last {days} days: {len(merged)} merged, {len(opened)} open")
if not merged:
    sys.exit(0)
with concurrent.futures.ThreadPoolExecutor(6) as pool:
    rows = list(pool.map(measure, merged))

total = sum(r["total"] for r in rows) or 1
print("\nHours from the first commit to the merge (clock time, pauses included):")
for key, label in (("before", "before the PR was opened"), ("review", "review and fixes"),
                   ("after", "after the last change")):
    part = sum(r[key] for r in rows)
    print(f"  {label:26} {part:7.1f} h  {part / total:4.0%}")
print("\nBy handwritten lines, tests not counted:")
print(f"  {'lines':>10} {'PRs':>4} {'median h':>9} {'longest h':>10} {'share of hours':>15} {'branch syncs/PR':>16}")
for low, high in ((0, 100), (100, 400), (400, 1000), (1000, None)):
    group = [r for r in rows if r["size"] >= low and (high is None or r["size"] < high)]
    if group:
        name = f"{low}+" if high is None else f"{low}-{high - 1}"
        print(f"  {name:>10} {len(group):>4} {statistics.median(r['total'] for r in group):>9.1f} "
              f"{max(r['total'] for r in group):>10.1f} {sum(r['total'] for r in group) / total:>15.0%} "
              f"{sum(r['syncs'] for r in group) / len(group):>16.1f}")
print("\nSlowest (before + review + after = total h, lines + test lines):")
for r in sorted(rows, key=lambda r: -r["total"])[:10]:
    print(f"  #{r['number']} {r['before']:.1f} + {r['review']:.1f} + {r['after']:.1f} = {r['total']:.1f} h, "
          f"{r['size']} + {r['tests']}: {r['title'][:70]}")
counts = collections.Counter(name for r in rows for name in set(r["files"]))
shared = [(name, n) for name, n in counts.most_common(10) if n > 2]
if shared:
    print("\nFiles most PRs touch:")
    for name, n in shared:
        print(f"  {n:>3} {name}")
PY
