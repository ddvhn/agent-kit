#!/bin/bash
# Does a pull request's description carry the test evidence its diff needs?
# Run before a review round, in a checkout of the PR's head, with the
# description on stdin or in a file. It reads git and the text; it runs no test
# and calls no network:
#   gh api repos/<owner>/<repo>/pulls/<n> --jq .body | check-pr-evidence.sh <base> -
# Usage: check-pr-evidence.sh <base ref> <description file | ->
# Gaps it finds (one line each, exit 1; none, exit 0; wrong use, exit 2):
#   - no recorded run names a commit of this PR, or code changed after the last
#     one named
#   - logic files without a mutation result, or a mutation run older than them
#   - a suite with tests the diff changes or that use the changed code, and no
#     word about that suite, or only that it was not run
# It takes the text's word for what it says: the reviewer still samples it.
# The «Review» section is not read: evidence belongs in Tests and Checks.
set -uo pipefail
base=${1:-}
body=${2:-}
usage() { echo "Usage: check-pr-evidence.sh <base ref> <description file | ->"; exit 2; }
[ $# -eq 2 ] && [ -n "$base" ] && [ -n "$body" ] || usage
for tool in python3 git; do
  command -v "$tool" >/dev/null 2>&1 || { echo "check-pr-evidence needs $tool."; exit 2; }
done
git rev-parse -q --verify "$base^{commit}" >/dev/null 2>&1 || { echo "No commit '$base' in this checkout."; usage; }
if [ "$body" = - ]; then text=$(cat); else text=$(cat -- "$body") || usage; fi
root=$(git rev-parse --show-toplevel) || exit 2
cd "$root" || exit 2
PR_TEXT=$text exec python3 -I - "$base" <<'PY'
import os, re, subprocess, sys

base = sys.argv[1]
CODE = re.compile(r"\.(dart|[cm]?[jt]sx?|go|py|kt|kts|swift|java|rb|rs|cs|php)$")
GENERATED = re.compile(r"(^|/)(generated|goldens?|__snapshots__|node_modules)/|generated_|\.(g|freezed|gr|mocks|pb)\.dart$|\.pb\.go$|_gen\.go$|\.d\.ts$")
TEST = re.compile(r"(^|/)(tests?|patrol_test|integration_test|e2e|__tests__|mocks)/|_test\.(dart|go|py)$|(^|/)test_[^/]*\.py$|\.(test|spec)\.[cm]?[jt]sx?$")
TEST_FILE = re.compile(r"_test\.(dart|go|py)$|(^|/)test_[^/]*\.py$|\.(test|spec)\.[cm]?[jt]sx?$")
CONFIG = re.compile(r"(^|/)[^/]*\.config\.[cm]?[jt]s$|(^|/)\.[^/]+/|(^|/)scripts?/")
QUIET = re.compile(r"^\s*($|//|/?\*|#(?!\[)|import\b|export\b.*\bfrom\b|export\s+'|part\b|library\b|package\b|[\])}(;,]*$)")
NOT_RUN = re.compile(r"\bnot (yet )?(been )?(run|runnable|rerun)\b|\b(will (be )?run|runs?|pending|planned|to ?do)\b[^.;]*\b(before (the )?merge|later)\b"
                     r"|:\s*(before (the )?merge|pending|to ?do|later)\b|\bskipped\b", re.I)
RESULT = re.compile(r"\b\d[\d,. ]* (of|/) ?\d|\d/\d|\d+\s*%|\b\d[\d,.]* (\w+ )?(pass|green|killed|survive)|\b(pass(ed|es)?|green|clean)\b|[✓✔✅]", re.I)
def only_not_run(part):
    return bool(NOT_RUN.search(part)) and not RESULT.search(part)

def parts(statement):
    return re.split(r"(?<=[.;])\s+", statement)

def git(*args, ok=(0,)):
    run = subprocess.run(["git", *args], capture_output=True, text=True, errors="replace")
    if run.returncode not in ok:
        sys.exit(f"git {' '.join(args)[:120]} failed: {run.stderr.strip()[:300]}")
    return run.stdout

fork = git("merge-base", base, "HEAD", ok=(0, 1)).strip()
if not fork:
    print(f"{base} and HEAD have no common commit."); sys.exit(2)

# What the PR changes: path -> its changed lines.
changed, submodules = {}, []
for row in git("diff", "--raw", "--no-renames", "-z", fork, "HEAD").split("\0:"):
    meta, _, path = row.lstrip(":").partition("\0")
    path = path.rstrip("\0")
    if not path:
        continue
    if "160000" in meta.split()[:2]:
        submodules.append(path)
    else:
        changed[path] = meta.split()[-1]
def lines(path):
    diff = git("diff", "-U0", "--no-renames", "--no-ext-diff", fork, "HEAD", "--", path)
    return [l[1:] for l in diff.split("\n") if l[:1] in "+-" and not l.startswith(("+++", "---"))]
source = [p for p in changed if CODE.search(p) and not GENERATED.search(p)]
tests = [p for p in source if TEST.search(p)]
logic = [p for p in source if not TEST.search(p) and not CONFIG.search(p) and changed[p] != "D"
         and any(not QUIET.match(l) for l in lines(p))]
if not source and not submodules:
    print("No code in this diff: nothing to check."); sys.exit(0)

# The description, without the Review section, comments, and quoted diffs.
text = re.sub(r"<!--.*?-->", "", os.environ.get("PR_TEXT", "").replace("\r", ""), flags=re.S)
kept, level = [], 0
fence = False
for line in text.split("\n"):
    if line.lstrip().startswith("```"):
        fence = not fence
    head = None if fence else re.match(r"(#{1,6})\s+(.*)", line)
    if head:
        if level and len(head[1]) <= level:
            level = 0
        if re.match(r"\W*review\W*$", head[2], re.I):
            level = len(head[1])
    if not level:
        kept.append(line)
text = "\n".join(kept)
# One statement: a list item, a table row, or a paragraph, with its wrapped lines.
statements = [s for s in re.split(r"\n\s*\n|\n(?=\s*(?:[-*+]|\d+\.)\s|\s*\||#)", text) if s.strip()]
statements = [s for s in statements if not s.lstrip().startswith("#") or "\n" in s]

# Commits of this PR (merges of the base included), newest first.
own = git("rev-list", "--topo-order", f"{fork}..HEAD").split()
def named(chunk):
    """The newest commit of this PR a text names, as its place in `own`."""
    places = [i for sha in re.findall(r"\b[0-9a-f]{7,40}\b", chunk) for i, c in enumerate(own) if c.startswith(sha)]
    return min(places) if places else None
def later(place, paths):
    """Of these paths, the ones the PR itself changed after that commit."""
    if place == 0:
        return []
    out = git("log", "--first-parent", "--no-merges", "--format=", "--name-only", f"{own[place]}..HEAD", "--", *paths)
    return sorted(set(filter(None, out.split("\n"))) & set(paths)) if paths else []

gaps, notes = [], []
def some(paths, limit=6):
    return ", ".join(paths[:limit]) + (f" and {len(paths) - limit} more" if len(paths) > limit else "")

# 1. A run on a commit of this PR, with no code change after it.
RED = re.compile(r"^\W*red\b", re.I)
place = named("\n".join(s for s in statements if not RED.match(s)))
if place is None:
    gaps.append("commit: no recorded run names a commit of this PR; write `<command>` (commit <sha>) — <result>")
else:
    stale = later(place, source)
    if stale:
        gaps.append(f"commit: code changed after the last commit named ({own[place][:9]}): {some(stale)}; run its tests and name the new commit")

# 2. Mutation: a count that covers the changed logic files, or their names.
mutation = [s for s in statements if re.search(r"\bmuta(tion|nt)", s, re.I)]
if logic:
    said = "\n".join(mutation)
    told = [part for s in mutation for part in parts(s) if re.search(r"\bmuta(tion|nt)", part, re.I)]
    results = "\n".join(told)
    if not mutation:
        gaps.append(f"mutation: no result for {len(logic)} logic files: {some(logic)}")
    elif re.search(r"\bno logic (was |is )?change", said, re.I):
        notes.append(f"mutation: the text says no logic changed; code changed in {some(logic)}")
    elif all(only_not_run(part) for part in told):
        gaps.append(f"mutation: only that it was not run; {len(logic)} logic files changed: {some(logic)}")
    else:
        counts = [int(n) for n in re.findall(r"\b(\d+) (?:changed |logic |source )*files?\b", results)]
        unnamed = [p for p in logic if not re.search(r"(?<![\w.-])" + re.escape(re.sub(r"\.\w+$", "", p.split("/")[-1])) + r"(?![\w-])", said)]
        area = re.search(r"mutation \(area", said, re.I)
        if unnamed and not area and max(counts, default=0) + len(logic) - len(unnamed) < len(logic):
            gaps.append(f"mutation: {len(logic)} logic files changed; not counted or named in the result (mutated, or excluded with the reason): {some(unnamed)}")
        if area:
            notes.append("mutation: an area run is taken as covering the files; check the areas")
        run = named(said)
        if run is not None and later(run, logic):
            gaps.append(f"mutation: older than {some(later(run, logic))} (run on {own[run][:9]})")

# 3. Suites the diff reaches: their own files changed, or they use a name or a
# file of the changed code.
def suite(path):
    folders = path.split("/")[:-1]
    for i, name in enumerate(folders):
        if name in ("patrol_test", "integration_test", "e2e", "__tests__"):
            return "/".join(folders[:i + 1])
        if name in ("test", "tests"):
            deeper = folders[i + 1] if len(folders) > i + 1 else ""
            return "/".join(folders[:i + 2] if deeper in ("unit", "integration", "e2e", "rules", "api", "live") else folders[:i + 1])
    return "/".join(folders) or "."
DECLARED = re.compile(r"^\s*(?:export\s+)?(?:default\s+)?(?:abstract\s+|base\s+|final\s+|sealed\s+|interface\s+|mixin\s+|async\s+|public\s+|open\s+|data\s+)*"
                      r"(?:class|enum|mixin|extension|typedef|interface|type|const|function|func|fun|struct|def|object)\s+(?:type\s+)?([A-Za-z]\w{4,})", re.M)
wanted = set()
for path in logic:
    wanted.update(DECLARED.findall(git("show", f"HEAD:{path}")))
    stem = path.split("/")[-1]
    wanted.add(stem if path.endswith(".dart") else re.sub(r"\.\w+$", "", stem))
wanted = {w for w in wanted if len(w) > 4 and w not in ("index", "index.ts", "types", "utils")}
known = [p for p in git("ls-files", "-z").split("\0") if p and TEST_FILE.search(p) and not GENERATED.search(p)]
known_set = set(known)
reached = {p for p in tests if p in known_set}
weight = {p: 1000 for p in reached}
if wanted and known:
    folders = sorted({suite(p) for p in known})
    pattern = "\n".join(sorted(wanted))
    run = subprocess.run(["git", "grep", "-owF", "-z", "-f", "/dev/stdin", "HEAD", "--", *folders], input=pattern, capture_output=True, text=True)
    if run.returncode > 1:
        sys.exit(f"git grep failed: {run.stderr.strip()[:300]}")
    uses = {}
    for path, name in re.findall(r"^HEAD:([^\0\n]+)\0(.*)$", run.stdout, re.M):
        if path in known_set:
            uses.setdefault(name, set()).add(path)
    # The fewer tests use a name, the more it says about them.
    for name, paths in uses.items():
        for path in paths:
            weight[path] = weight.get(path, 0) + 1 / len(paths)
    reached |= set(weight)
suites = {}
browser = set(git("grep", "-lE", r"^@TestOn\(.(browser|chrome)", "--", "*_test.dart", ok=(0, 1)).split("\n"))
for path in sorted(reached, key=lambda p: (-weight[p], p)):
    suites.setdefault((suite(path), path in browser), []).append(path)
WORDS = {"patrol_test": r"patrol|e2e|end-to-end", "integration_test": r"integration|e2e|end-to-end", "e2e": r"e2e|end-to-end|playwright|cypress",
         "integration": r"integration", "unit": r"\bunit\b|\bvm\b", "rules": r"rules", "live": r"\blive\b", "api": r"\bapi\b"}
for (folder, in_browser), paths in sorted(suites.items()):
    word = r"chrome|browser" if in_browser else WORDS.get(folder.split("/")[-1], r"\btests?\b|\bunit\b|\bvm\b")
    about = [s for s in statements if re.search(word, s, re.I) or folder + "/" in s]
    name = f"{folder}{' (browser)' if in_browser else ''}"
    detail = f"{len(paths)} files reached, closest first: {some(paths, 4)}"
    if not about:
        gaps.append(f"suite {name}: no recorded run; {detail}")
    elif not any(re.search(word, part, re.I) or folder + "/" in part
                 for s in about for part in parts(s) if not only_not_run(part)):
        gaps.append(f"suite {name}: the text only says it was not run; {detail}")
for path in submodules:
    notes.append(f"{path} is a submodule and moved: its own tests are not looked at here")

for line in gaps:
    print("GAP  " + line)
for line in notes:
    print("note " + line)
print(f"{len(gaps)} gaps, {len(logic)} logic files, {len(reached)} test files reached" + ("" if gaps else ": ready for the review"))
sys.exit(1 if gaps else 0)
PY
