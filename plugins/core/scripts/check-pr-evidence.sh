#!/bin/bash
# Does a pull request's description carry the test evidence its diff needs?
# Run before a review round, in a checkout of the PR's head, with the
# description on stdin or in a file. It reads git and the text; it runs no test
# and calls no network:
#   gh api repos/<owner>/<repo>/pulls/<n> --jq .body | check-pr-evidence.sh <base> -
# Usage: check-pr-evidence.sh <base ref> <description file | ->
# Gaps it finds (one line each, exit 1; none, exit 0; wrong use, an empty diff
# included, exit 2):
#   - a suite with tests the diff changes or that use the changed code, and no
#     passed run of it, no commit of this PR on the run, or a commit from before
#     the last change of that code
#   - logic files without a mutation result on such a commit
#   - no passed run at all on the current code
# It takes the text's word for what it says, and finds the tests by names, so it
# can miss some: the reviewer still samples both. The «Review» section is not
# read: evidence belongs in Tests and Checks.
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
BEHAVIOR = re.compile(r"\.(sql|rules|sh|bash|graphql|proto|tf)$|(^|/)Dockerfile$")
DOC = re.compile(r"\.(md|mdx|txt|adoc)$")
GENERATED = re.compile(r"(^|/)(generated|goldens?|__snapshots__|node_modules)/|generated_|\.(g|freezed|gr|mocks|pb)\.dart$|\.pb\.go$|_gen\.go$|\.d\.ts$")
TEST = re.compile(r"(^|/)(tests?|patrol_test|integration_test|e2e|__tests__|mocks)/|_test\.(dart|go|py)$|(^|/)test_[^/]*\.py$|\.(test|spec)\.[cm]?[jt]sx?$")
TEST_FILE = re.compile(r"_test\.(dart|go|py)$|(^|/)test_[^/]*\.py$|\.(test|spec)\.[cm]?[jt]sx?$")
CONFIG = re.compile(r"(^|/)[^/]*\.config\.[cm]?[jt]s$|(^|/)\.[^/]+/|(^|/)scripts?/")
QUIET = r"\s*($|//|/\*|\*(\s|/|$)|import\b|export\b.*\bfrom\b|export\s+'|part\b|library\b|package\b|[\])}(;,]*$"

def git(*args, ok=(0,)):
    run = subprocess.run(["git", *args], capture_output=True, text=True, errors="replace")
    if run.returncode not in ok:
        print(f"git {' '.join(args)[:120]} failed: {run.stderr.strip()[:300]}"); sys.exit(2)
    return run.stdout
def some(paths, limit=6):
    return ", ".join(paths[:limit]) + (f" and {len(paths) - limit} more" if len(paths) > limit else "")

# ---- What the PR changes
def changes(commit):
    """The PR's own changed lines per file at a commit: a merge of the base adds nothing."""
    fork = git("merge-base", base, commit, ok=(0, 1)).strip()
    if not fork:
        print(f"{base} and {commit} have no common commit."); sys.exit(2)
    files, path = {}, None
    for line in git("-c", "core.quotePath=false", "diff", "-U0", "--no-ext-diff", "--no-color", "--src-prefix=a/", "--dst-prefix=b/",
                    "--find-renames=100%", "--submodule=short", fork, commit).split("\n"):
        start = re.match(r"diff --git a/(.*) b/(.*)$", line)
        if start:
            path, inside = start[2], False
            files[path] = []
        elif line.startswith("@@"):
            inside = True
        elif path is not None and (inside and line[:1] in ("+", "-") or line.startswith(("deleted file", "new file", "rename to", "Binary"))):
            files[path].append(line)
    return files
now = changes("HEAD")
if not now:
    print(f"HEAD changes nothing against {base}: is this a checkout of the PR's head?"); sys.exit(2)
def is_submodule(path):
    return any(re.match(r"[+-]Subproject commit ", l) for l in now[path])
def is_logic(path):
    if not CODE.search(path) or GENERATED.search(path) or TEST.search(path) or CONFIG.search(path):
        return False
    quiet = re.compile(QUIET + (r"|#)" if re.search(r"\.(py|rb|php)$", path) else ")"))
    own = now[path]
    return not any(l.startswith("deleted file") for l in own) and any(l[:1] in "+-" and not quiet.match(l[1:]) for l in own)
submodules = [p for p in now if is_submodule(p)]
source = [p for p in now if (CODE.search(p) or BEHAVIOR.search(p)) and not GENERATED.search(p) and p not in submodules]
logic = [p for p in source if is_logic(p)]
others = [p for p in now if p not in source and p not in submodules and not DOC.search(p) and not GENERATED.search(p)]
if not source and not submodules and not others:
    print("Only documentation or generated files in this diff: nothing to check."); sys.exit(0)

# Commits of this PR (merges of the base included), newest first.
own = git("rev-list", "--topo-order", f"{git('merge-base', base, 'HEAD').strip()}..HEAD").split()
def named(chunk):
    """The newest commit of this PR a text names, as its place in `own`."""
    places = [i for sha in re.findall(r"\b[0-9a-f]{7,40}\b", chunk) for i, c in enumerate(own) if c.startswith(sha)]
    return min(places) if places else None
seen = {0: now}
def later(place):
    """The source files the PR changed after that commit."""
    if place not in seen:
        seen[place] = changes(own[place])
    then = seen[place]
    return [p for p in source if then.get(p) != now[p]] + [p for p in then if p not in now and CODE.search(p) and not GENERATED.search(p)]

# ---- What the description says: statements (a list item, a table row, or a
# paragraph with its wrapped lines), each with the headings and the "…:" line
# it stands under. Without the Review section and comments.
text = re.sub(r"<!--.*?-->", "", os.environ.get("PR_TEXT", "").replace("\r", ""), flags=re.S)
statements, chunk, titles, intro, review, fence = [], [], {}, "", 0, False
def flush():
    global chunk, intro
    said = "\n".join(chunk).strip()
    chunk = []
    if not said:
        return
    item = re.match(r"([-*+]|\d+[.)])\s|\|", said)
    if not item:
        intro = ""
    if said.endswith(":") and not item:
        intro = said + " "
        return
    around = " / ".join(titles[k] for k in sorted(titles)) + ": " if titles else ""
    statements.append((around + intro, said))
for line in text.split("\n"):
    if line.lstrip().startswith("```"):
        fence = not fence
    title = None if fence else re.match(r"(#{1,6})\s+(.*)", line)
    if title:
        flush()
        intro = ""
        level = len(title[1])
        titles = {k: v for k, v in titles.items() if k < level}
        if review and level <= review:
            review = 0
        if re.match(r"\W*review\W*$", title[2], re.I):
            review = level
        # "Tests" and the like name no suite; a commit in them counts.
        plain = re.match(r"\W*(tests?|checks?|tests? and checks?|verification)\b", title[2], re.I)
        titles[level] = re.sub(r"\b(tests?|checks?|verification)\b", "", title[2], flags=re.I) if plain else title[2]
        continue
    if not fence and (not line.strip() or re.match(r"\s*([-*+]|\d+[.)])\s|\s*\|", line)):
        flush()
    if not review:
        chunk.append(line)
flush()

PASSED = re.compile(r"\b[1-9][\d,. ]* (\w+ ){0,2}(pass(ed|es|ing)?|green|killed)\b|\b(pass(ed|es|ing)?|green|clean|succeeded)\b|[✓✔✅]|\b100 ?%", re.I)
RATIO = re.compile(r"\b(\d[\d,]*)\s*(?:/|of)\s*(\d[\d,]*)\b")
FAILED = re.compile(r"\b[1-9][\d,]* (\w+ )?(fail(ed|ures?|ing|s)?)\b|(?<!no )(?<!0 )\b(failed|failing|is red|are red)\b", re.I)
NOT_RUN = re.compile(r"\b(not|never) (yet )?(been )?(run|runnable|rerun)\b|\b(will (be )?run|to be run|planned|pending|deferred|to ?do)\b", re.I)
NOT_NEEDED = re.compile(r"\bnot needed\b[^\w.;]*\w.{8,}", re.I)
RED = re.compile(r"\bred\b(?! ?/ ?green)", re.I)
def ratios(part):
    return [(int(a.replace(",", "")), int(b.replace(",", ""))) for a, b in RATIO.findall(part) if b.strip(",0")]
def passed(part):
    if NOT_RUN.search(part) and not ratios(part) and not re.search(r"\d+ passed", part):
        return False
    return bool(PASSED.search(part)) or any(a == b for a, b in ratios(part))
def failed(part):
    return bool(FAILED.search(part)) and not (RED.search(part) and not re.search(r"\bgreen\b", part, re.I)) \
        and not re.search(r"\bfail\w*\b.*\bthen\b.*\b(pass|green)", part, re.I)

KINDS = {"browser": r"\b(chrome|browser)\b", "e2e": r"\b(patrol\w*|e2e|end-to-end|playwright|cypress|integration_test)\b", "integration": r"\bintegration\b",
         "rules": r"\brules\b", "mutation": r"\bmuta(tion|nt)s?\b", "unit": r"\b(unit|vm)\b"}
WHOLE = re.compile(r"\b(full|whole|every|all)\b[^.;]{0,20}\b(suites?|workspace|packages)\b", re.I)
def kinds(part):
    found = {k for k, word in KINDS.items() if re.search(word, part, re.I)}
    if WHOLE.search(part):
        found.add("whole")
    if not found and re.search(r"\btests?\b|\b(go|dart|flutter|npm|pytest|jest|vitest)\b", part, re.I):
        found.add("unit")
    return found
# One claim: the kinds of run a sentence speaks of, the sentence, its statement.
claims = []
for around, said in statements:
    carried = kinds(around)
    for part in re.split(r"(?<=[.;])\s+", said):
        carried = kinds(part) or carried
        claims.append((carried, part, around + said))

gaps, notes = [], []

# ---- 1. Suites the diff reaches: their own files changed, or they use a name
# or a file of the changed code.
def suite(path):
    folders = path.split("/")[:-1]
    for i, name in enumerate(folders):
        if name in ("patrol_test", "integration_test", "e2e", "__tests__"):
            return "/".join(folders[:i + 1])
        if name in ("test", "tests"):
            deeper = folders[i + 1] if len(folders) > i + 1 else ""
            return "/".join(folders[:i + 2] if deeper in ("unit", "integration", "e2e", "rules") else folders[:i + 1])
    return "/".join(folders) or "."
DECLARED = re.compile(r"^(?:export\s+)?(?:default\s+)?(?:(?:abstract|base|final|sealed|interface|mixin|async|public|open|data|pub)\s+)*"
                      r"(?:class|enum|mixin|extension|typedef|interface|type|const|let|var|function|func|fun|fn|struct|def|object|trait)\s+(?:type\s+)?"
                      r"([A-Za-z]\w{3,})"
                      r"|^func\s*\([^)]*?(\w{4,})(?:\[[^\]]*\])?\)"
                      r"|^(?:[A-Z]\w*|void|int|bool|double|num)(?:<[^=;(]*>)?\??\s+(\w{4,})\s*[(<]", re.M)
known = [p for p in git("ls-files", "-z").split("\0") if p and TEST_FILE.search(p) and not GENERATED.search(p)]
known_set = set(known)
users = {}  # name -> the logic files that declare it
for path in logic:
    names = {n for found in DECLARED.findall(git("show", f"HEAD:{path}")) for n in found if n}
    stem = path.split("/")[-1]
    names.add(stem if path.endswith(".dart") else re.sub(r"\.\w+$", "", stem))
    for name in names - {"index", "types", "utils", "main", "main.dart", "index.ts", "String", "Error"}:
        if len(name) > 3:
            users.setdefault(name, set()).add(path)
reaches = {p: {p} for p in source if p in known_set}  # test file -> the changed files it guards
weight = {p: 1000 for p in reaches}
if users and known:
    run = subprocess.run(["git", "grep", "-owF", "-z", "-f", "/dev/stdin", "HEAD", "--", *sorted({suite(p) for p in known})],
                         input="\n".join(sorted(users)), capture_output=True, text=True, errors="replace")
    if run.returncode > 1:
        print(f"git grep failed: {run.stderr.strip()[:300]}"); sys.exit(2)
    uses = {}
    for path, name in re.findall(r"^HEAD:([^\0\n]+)\0(.*)$", run.stdout, re.M):
        if path in known_set and name in users:
            uses.setdefault(name, set()).add(path)
    # The fewer tests use a name, the more it says about them.
    for name, paths in uses.items():
        for path in paths:
            weight[path] = weight.get(path, 0) + 1 / len(paths)
            reaches.setdefault(path, set()).update(users[name])
for path in known:
    beside = {p for p in logic if p.endswith(".go") and path.endswith(".go") and p.rsplit("/", 1)[:-1] == path.rsplit("/", 1)[:-1]}
    if beside:
        reaches.setdefault(path, set()).update(beside)
        weight.setdefault(path, 1)
browser = set(git("grep", "-lE", r"^@TestOn\(.(browser|chrome)", "--", "*_test.dart", ok=(0, 1)).split("\n"))
def kind_of(folder, in_browser):
    last = folder.split("/")[-1]
    if in_browser:
        return "browser"
    return {"patrol_test": "e2e", "integration_test": "e2e", "e2e": "e2e", "integration": "integration", "rules": "rules"}.get(last, "unit")
suites = {}
for path in sorted(reaches, key=lambda p: (-weight[p], p)):
    suites.setdefault((suite(path), path in browser), []).append(path)
twins = {}
for folder, in_browser in suites:
    twins.setdefault(kind_of(folder, in_browser), set()).add(folder)
def names_folder(chunk, folder):
    """Does a text name this suite's folder, or the package the folder is in?"""
    parents = [f for f in folder.split("/") if f not in ("test", "tests", "unit", "integration", "e2e", "rules", "patrol_test", "integration_test", "__tests__")]
    package = "/".join(parents)
    return folder + "/" in chunk or bool(parents) and bool(re.search(r"(?<![\w/])(" + re.escape(package) + "|" + re.escape(parents[-1]) + r")(?!\w)", chunk))
for (folder, in_browser), paths in sorted(suites.items()):
    kind = kind_of(folder, in_browser)
    name = f"{folder}{' (browser)' if in_browser else ''}"
    detail = f"{len(paths)} files reached, closest first: {some(paths, 4)}"
    about = [c for c in claims if kind in c[0] or "whole" in c[0] or folder + "/" in c[1] and not (in_browser or c[0] - {"unit"})]
    if len(twins[kind]) > 1:
        about = [c for c in about if "whole" in c[0] or names_folder(c[2], folder)]
    good = [c for c in about if passed(c[1])]
    bad = [c for c in about if failed(c[1])]
    excused = [c for c in about if NOT_NEEDED.search(c[1])]
    places = [named(c[2]) for c in good if named(c[2]) is not None]
    if bad:
        gaps.append(f"suite {name}: the text says tests failed: {' '.join(bad[0][1].split())[:160]}")
    elif good and not places:
        gaps.append(f"suite {name}: its run names no commit of this PR; write `<command>` (commit <sha>) — <result>")
    elif good:
        touched = {p for path in paths for p in reaches[path]}
        stale = [p for p in later(min(places)) if p in touched or p not in now]
        if stale:
            gaps.append(f"suite {name}: older than {some(stale)} (run on {own[min(places)][:9]})")
    elif excused:
        notes.append(f"suite {name}: said to be not needed; check the reason. {detail}")
    elif about:
        gaps.append(f"suite {name}: the text names no passed run; {detail}")
    else:
        gaps.append(f"suite {name}: no recorded run; {detail}")

# ---- 2. Mutation: a result on the current logic, with a count that covers the
# changed logic files, or their names.
if logic:
    told = [c for c in claims if "mutation" in c[0] and (re.search(KINDS["mutation"], c[1], re.I) or ratios(c[1]) or re.search(r"\bexcluded\b", c[1], re.I))]
    results = [c for c in told if ratios(c[1]) or re.search(r"\d ?%|\bkilled\b|\bno (viable )?mutants\b", c[1], re.I)]
    around = "\n".join({c[2] for c in claims if "mutation" in c[0]})
    unnamed = [p for p in logic if not re.search(r"(?<![\w.-])" + re.escape(re.sub(r"\.\w+$", "", p.split("/")[-1])) + r"(?![\w-])", around)]
    if any(re.search(r"\bno logic (was |is )?change", c[1], re.I) for c in told):
        notes.append(f"mutation: the text says no logic changed; code changed in {some(logic)}")
    elif not results and not unnamed and re.search(r"\bexcluded\b", around, re.I):
        notes.append(f"mutation: every logic file is excluded; check the reasons: {some(logic)}")
    elif not results:
        gaps.append(f"mutation: no result for {len(logic)} logic files: {some(logic)}")
    else:
        counts = [int(n) for c in results for n in re.findall(r"\b(\d+) (?:changed |logic |source )*files?\b", c[1])]
        area = re.search(r"mutation \(area", around, re.I)
        if area:
            notes.append("mutation: an area run is taken as covering the files; check the areas")
        elif unnamed and max(counts, default=0) < len(unnamed):
            gaps.append(f"mutation: {len(logic)} logic files changed; not counted or named in the result (mutated, or excluded with the reason): {some(unnamed)}")
        if any(a < b for c in results for a, b in ratios(c[1])) and not re.search(r"surviv|equivalent|excluded|accepted", around, re.I):
            gaps.append("mutation: not every mutant was killed, and nothing is said about the survivors")
        places = [named(c[2]) for c in results if named(c[2]) is not None]
        if not places:
            gaps.append("mutation: the result names no commit of this PR")
        else:
            stale = [p for p in later(min(places)) if p in logic]
            if stale:
                gaps.append(f"mutation: older than {some(stale)} (run on {own[min(places)][:9]})")

# ---- 3. Some passed run on the current code, also where no test was found.
good = [named(c[2]) for c in claims if passed(c[1]) and named(c[2]) is not None]
if not good:
    gaps.append("commit: no passed run names a commit of this PR; write `<command>` (commit <sha>) — <result>")
elif later(min(good)):
    gaps.append(f"commit: code changed after the last run ({own[min(good)][:9]}): {some(later(min(good)))}; run its tests and name the new commit")
if logic and not reaches:
    notes.append("no test was found that uses the changed code: is there really none?")
behavior = [p for p in source if BEHAVIOR.search(p)]
if behavior or others:
    notes.append(f"not matched to tests here, name the run that covers them: {some(behavior + others)}")
for path in submodules:
    notes.append(f"{path} is a submodule and moved: its own tests are not looked at here")

for line in gaps:
    print("GAP  " + line)
for line in notes:
    print("note " + line)
print(f"{len(gaps)} gaps, {len(logic)} logic files, {len(reaches)} test files reached" + ("" if gaps else ": ready for the review"))
sys.exit(1 if gaps else 0)
PY
