#!/bin/bash
# Kit self-check. Run by the pre-commit hook (.githooks/pre-commit).
# Usage: tests/run.sh   (from anywhere)
set -uo pipefail
kit=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
failures=0
ok()   { echo "  ok    $1"; }
bad()  { echo "  FAIL  $1"; failures=$((failures + 1)); }
skip() { echo "  skip  $1"; }

echo "Manifests"
if command -v claude >/dev/null 2>&1; then
  for target in "$kit" "$kit"/plugins/*/; do
    out=$(claude plugin validate "$target" 2>&1)
    echo "$out" | grep -q "Validation passed" && ok "validate ${target#$kit/}" || { bad "validate ${target#$kit/}"; echo "$out" | tail -15; }
  done
else
  skip "claude plugin validate (claude CLI not installed)"
fi
while IFS= read -r json; do
  jq empty "$json" 2>/dev/null && ok "json ${json#"$kit"/}" || bad "json ${json#"$kit"/}"
done < <(find "$kit" -name '*.json' -not -path '*/.git/*' -not -path '*/evals/results/*')

echo "Scripts"
while IFS= read -r script; do
  bash -n "$script" && ok "syntax ${script#"$kit"/}" || bad "syntax ${script#"$kit"/}"
done < <(find "$kit" -name '*.sh' -not -path '*/.git/*'; echo "$kit/.githooks/pre-commit")
if command -v shellcheck >/dev/null 2>&1; then
  shellcheck -S warning "$kit"/plugins/*/scripts/*.sh "$kit"/tests/run.sh >/dev/null && ok "shellcheck" || bad "shellcheck"
else
  skip "shellcheck (not installed)"
fi
tu=$(mktemp -d); mkdir -p "$tu/p/s/subagents"; tnow=$(date -u +%Y-%m-%dT%H:%M:%SZ)
tline=$(printf '{"type":"assistant","timestamp":"%s","sessionId":"s","requestId":"r","message":{"id":"m","model":"m-big","usage":{"input_tokens":1,"output_tokens":1000}}}' "$tnow")
printf '%s\n%s\nnot json\n' "$tline" "$tline" > "$tu/p/s.jsonl"
printf '{"type":"assistant","timestamp":"%s","sessionId":"s","requestId":"r2","message":{"id":"m2","model":"m-small","usage":{"input_tokens":0,"output_tokens":7}}}\n' "$tnow" > "$tu/p/s/subagents/a.jsonl"
tout=$(bash "$kit/plugins/core/scripts/token-usage-report.sh" 7 "$tu")
{ echo "$tout" | grep -qE '^  m-big +1\.0k' && echo "$tout" | grep -qE '^  subagent +7 '; } \
  && ok "token-usage-report sums by model, dedupes streamed lines, splits subagents" || { bad "token-usage-report"; echo "$tout"; }
# pr-flow-report against a fake gh: #7 was rebased (author dates count for the start) and
# has generated, test, and merge-commit noise; #8 is stacked on #7; #9 is a feature branch
# whose task (#7) has its own PR; #6 is too old, #5 never merged.
pf=$(mktemp -d)
cat > "$pf/gh" <<'GH'
#!/usr/bin/env python3
import datetime, json, re, sys
def ago(h): return (datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(hours=h)).strftime("%Y-%m-%dT%H:%M:%SZ")
def commit(sha, authored, committed, parents=1):
    return {"sha": sha, "commit": {"author": {"date": ago(authored)}, "committer": {"date": ago(committed)}}, "parents": [{}] * parents}
def changed(name, n): return {"filename": name, "changes": n}
def pull(n, title, created, merged, head, base="develop"):
    return {"number": n, "title": title, "created_at": ago(created), "updated_at": ago(1),
            "merged_at": merged and ago(merged), "head": {"ref": head}, "base": {"ref": base}}
path = sys.argv[-1]
seven = [commit("a", 40, 5), commit("b", 30, 5), commit("m", 4, 4, 2)]
number = re.search(r"/pulls/(\d+)/", path)
if "/commits" in path: out = seven if number[1] == "7" else seven + [commit("c", 9, 9)]
elif "/files" in path: out = [changed("lib/foo.dart", 100), changed("lib/foo.g.dart", 900), changed("test/foo_test.dart", 50)]
elif "state=open" in path: out = [pull(10, "Waiting", 48, None, "task/waiting")]
else: out = [pull(9, "Feature", 3, 1, "feature/foo"), pull(8, "Stacked", 8, 2, "task/stacked"),
             pull(7, "Add foo", 20, 2, "task/foo", "feature/foo"), pull(6, "Old", 900, 800, "task/old"), pull(5, "Dropped", 5, None, "task/dropped")]
print(json.dumps(out))
GH
chmod +x "$pf/gh"
pout=$(PATH="$pf:$PATH" bash "$kit/plugins/core/scripts/pr-flow-report.sh" acme/foo 7 2>&1)
has() { echo "$pout" | grep -qF -- "$1" && ok "pr-flow-report: $2" || { bad "pr-flow-report: $2"; echo "$pout"; }; }
has ': 2 merged' "counts the merged PRs of the period"
has 'not counted: #9' "leaves out branch-to-branch PRs"
has '#7 20.0 + 15.0 + 3.0 = 38.0 h, 100 + 50: Add foo' "a rebased PR keeps its work time; generated files and tests apart"
has '#8 1.0 + 0.0 + 6.0 = 7.0 h' "a stacked PR does not count the other PR's commits"
has '#10 48 h: Waiting' "lists open PRs with their age"
pout=$(PATH="$pf:$PATH" bash "$kit/plugins/core/scripts/pr-flow-report.sh" acme/foo 7 7 2>&1)
has ': 0 merged' "the period before leaves out this one"
has '#10 48 h: Waiting' "lists open PRs when nothing merged"
for bad_days in 0 x 99999999; do
  bash "$kit/plugins/core/scripts/pr-flow-report.sh" acme/foo "$bad_days" >/dev/null 2>&1
  [ $? -eq 2 ] && ok "pr-flow-report refuses $bad_days days" || bad "pr-flow-report accepted $bad_days days"
done
bash "$kit/plugins/core/scripts/pr-flow-report.sh" foo >/dev/null 2>&1; [ $? -eq 2 ] && ok "pr-flow-report refuses a bad repository name" || bad "pr-flow-report accepted a bad repository name"
rm -rf "$pf"

# status-dashboard against a fake gh: #1 is merged into develop, #2 is a release (left out), #3 was
# squashed into feature/x, which waits for its merge as task/bar does; task/old is abandoned, pages
# has no common history, and #4 is on the second page. A merge commit and a commit seen twice
# count once at most.
sd=$(mktemp -d); dash="$kit/plugins/core/skills/delivering-changes/status-dashboard"; mkdir "$sd/bin" "$sd/board"
cat > "$sd/bin/gh" <<'GH'
#!/usr/bin/env python3
import base64, datetime, json, os, sys
if os.environ.get("GH_DOWN"): sys.exit("gh: no network")
START = datetime.datetime.fromtimestamp(int(os.environ["GH_START"]), datetime.timezone.utc)  # one clock for all calls: a commit is known by its time
def ago(h): return (START - datetime.timedelta(hours=h)).strftime("%Y-%m-%dT%H:%M:%SZ")
def commit(line, h, parents=1, sha=None): return {"sha": sha or line, "commit": {"author": {"date": ago(h)}, "message": line + "\n\nbody"}, "parents": [{}] * parents}
def pull(n, head, merged, base="develop", sha="", updated=1):
    return {"number": n, "updated_at": ago(updated), "merged_at": merged and ago(merged), "merge_commit_sha": sha, "head": {"ref": head}, "base": {"ref": base}}
path = sys.argv[-1]
ahead = {"task%2Ffoo": [commit("Add foo", 5)], "task%2Fbar": [commit("Add foo", 5), commit("Add bar", 30), commit("Test bar", 6)],
         "task%2Fold": [commit("Old", 300)], "feature%2Fx": [commit("Baz (#3)", 2, sha="squash")], "task%2Fbaz": [commit("Add baz", 8), commit("Fix baz", 7)]}
if "/backend/contents/" in path: sys.exit("gh: Not Found (HTTP 404)")
if "/backend/" in path: out = {"commits": []} if "/compare/" in path else [{"name": "main"}] if "/branches?" in path else []
elif "/pulls?" in path and path.endswith("&page=1"):
    out = [pull(1, "task/foo", 3), pull(2, "develop", 2, "main"), pull(3, "task/baz", 2, "feature/x", "squash")] + [pull(9, "main", None)] * 97
elif "/pulls?" in path: out = [pull(4, "task/late", 100, updated=100), pull(5, "task/older", 500, updated=500)]
elif "/pulls/1/commits" in path: out = [commit("Add foo", 5), commit("Merge develop", 4, 2)]
elif "/pulls/3/commits" in path: out = ahead["task%2Fbaz"]
elif "/pulls/4/commits" in path: out = [commit("Late", 101)]
elif "/branches?" in path: out = [{"name": n} for n in ("develop", "main", "task/foo", "task/bar", "task/old", "task/baz", "feature/x", "pages")]
elif "...pages?" in path: sys.exit("gh: Not Found (HTTP 404)")
elif "/compare/develop..." in path: out = {"commits": ahead[path.split("...")[1].split("?")[0]]}
elif "/contents/docs/decisions.md?ref=develop" in path:
    out = {"content": base64.b64encode(b"Status: for review\n| a | for review |\n| b | confirmed |\n| c | for review |\n").decode()}
else: sys.exit("unexpected " + path)
print(json.dumps(out))
GH
chmod +x "$sd/bin/gh"
sdstart=$(date +%s)
board() { # python that changes the example status `d`, then the update
  python3 - "$dash/status.example.json" "$sd/board/status.json" "$1" <<'PY'
import datetime, json, sys
d = json.load(open(sys.argv[1]))
now = datetime.datetime.now(datetime.timezone.utc)
d["updatedAt"] = now.strftime("%Y-%m-%dT%H:%M:%SZ")
d["repositories"] = [{"name": "acme/app", "label": "app"}, {"name": "acme/backend"}]
exec(sys.argv[3])
json.dump(d, open(sys.argv[2], "w"))
PY
  dout=$(GH_START=$sdstart PATH="$sd/bin:$PATH" python3 -I "$dash/update.py" "$sd/board" 2>&1); dcode=$?
}
says() { [ "$dcode" -eq "$1" ] && echo "$dout" | grep -qF -- "$2" && ok "status-dashboard: $3" || { bad "status-dashboard: $3"; echo "$dout"; }; }
holds() { python3 - "$sd/board/activity.json" "$1" <<'PY' && ok "status-dashboard: $2" || bad "status-dashboard: $2"
import json, sys
a = json.load(open(sys.argv[1])); hours = list(a["hours"].values())
total = lambda k: sum(h.get(k, 0) for h in hours); last = [h for h in hours if "left" in h][-1]
sys.exit(not eval(sys.argv[2]))
PY
}
board ""; says 0 "index.html (new version" "the example passes, the page is copied"
holds 'total("commits") == 7 and total("prs") == 2 and len(hours) == 361' "counts each commit once, merges into develop only, 15 days back"
holds 'a["unmerged"]["commits"] == 3 and a["review"] == [{"label": "app", "count": 2, "url": "https://github.com/acme/app/blob/develop/docs/decisions.md"}]' "counts what waits for a merge and for a review; a missing log is no error"
holds 'last["agents"] == 3 and last["blockersOpen"] == 1 and last["left"] == {"export": 3, "import": 3.5}' "keeps agents, blockers, and the estimates of whole epics"
board ""; [ "$dcode" -eq 0 ] && ! echo "$dout" | grep -q "index.html" && ok "status-dashboard: an unchanged page is not published again" || bad "status-dashboard: unchanged page"
holds 'total("commits") == 7' "a second run in the hour counts nothing twice"
age() { python3 - "$sd/board/activity.json" "$1" <<'PY'
import datetime, json, sys
a = json.load(open(sys.argv[1])); now = datetime.datetime.now(datetime.timezone.utc)
for k, h in a["hours"].items():
    if datetime.datetime.fromisoformat(k.replace("Z", "+00:00")) > now - datetime.timedelta(hours=int(sys.argv[2])): h.clear()
    elif "commits" in h: h["commits"], h["prs"] = 1, 0
json.dump(a, open(sys.argv[1], "w"))
PY
}
age 40; board ""; holds 'total("prs") == 1 and total("commits") == 361 - 49 + 5' "counts only the last two days again"
age 120; board ""; holds 'total("prs") == 2' "fills the gap after a long pause"
rm "$sd/board/activity.json"; board ""
GH_DOWN=1 board 'd["epics"][0]["agents"] = "2+"'; says 0 "keep the old ones" "works without GitHub"
holds 'total("commits") == 7 and last["agents"] == "3+"' "without GitHub the history stays and the snapshot is new"
board 'd["epics"][0]["agents"] = 5'; says 0 "5 agents but 2 running steps" "warns when agents and running steps differ"
board 'd["language"] = "fi"'; says 0 "the page is in English" "warns about a missing translation"
while IFS='|' read -r change message; do board "$change"; says 1 "$message" "refuses: $message"; done <<'CASES'
d["hoursLeft"] = 3|less than this epic's upper bound
d["updatedAt"] = "2020-01-01T00:00:00Z"|min away from now
d["epics"][0]["counters"].pop("rounds")|counter rounds is missing
d["epics"][0]["counters"]["prs"] = "many"|prs must be a whole number
d["epics"][0]["left"] = [3, 1]|left must be null or [min, max]
d["epics"][1]["id"] = "export"|id must be unique
d["epics"][1]["after"] = "gone"|after must be the id of another epic
d["epics"][0].pop("sourceAt")|sourceAt must say
d.pop("title")|title is missing
d["timeZone"] = "Lisbon"|timeZone must be a name
d["language"] = "English"|language must be a tag
d["updatedAt"] = d["updatedAt"][:-1]|updatedAt must be UTC
d["hoursLeft"] = "3.5"|hoursLeft must be a number
d["repositories"] = ["acme/app"]|repositories must be a list of objects with name
d["fromYou"] = ["Answer me"]|fromYou must be a list of objects with text
d["epics"][0]["spent"] = "2 h"|spent must be a number
d["epics"][0]["counters"] = None|counter commits is missing
d["epics"][0]["steps"] = None|steps are missing
d["epics"][0]["steps"][0]["rounds"] = "<b>"|rounds and blockers must be
CASES
board 'd["integrationBranches"] = ["trunk"]'; says 0 "has none of the branches trunk" "names a repository without the integration branch"
python3 - "$dash" <<'PY' && ok "status-dashboard: the page and strings.en.json use the same texts" || bad "status-dashboard: texts"
import json, pathlib, re, sys
folder = pathlib.Path(sys.argv[1]); page = (folder / "index.html").read_text(); texts = json.loads((folder / "strings.en.json").read_text())
script = page[page.index("<script>"):]
unused = [k for k in texts if not re.search(rf"'{k}'|\btexts\.{k}\b", script)]
unknown = [k for call in re.findall(r"\b(?:t|text|counts|cell)\((?:[^()'`]*\?)?'(\w+)'", script) for k in [call] if k not in texts]
if unused or unknown: print("unused:", unused, "unknown:", unknown)
sys.exit(bool(unused or unknown))
PY
if command -v node >/dev/null 2>&1; then
  pout=$(node "$kit/tests/fixtures/status-dashboard-page.js" "$dash" 2>&1) && ok "status-dashboard: the page shows the example" || { bad "status-dashboard: the page"; echo "$pout"; }
else
  skip "status-dashboard: the page (no node)"
fi
rm -rf "$sd"

# check-pr-evidence in a throwaway repository: two logic files, a unit suite, a
# browser file, and an end-to-end suite that use them.
ev=$(mktemp -d)
eg() { git -C "$ev" -c user.name=t -c user.email=t@example.com -c commit.gpgsign=false -c core.hooksPath=/dev/null "$@" >/dev/null 2>&1; }
mkdir -p "$ev/lib" "$ev/test/unit" "$ev/patrol_test"
eg init -b main
echo 'class FooPrice { int get total => 1; }' > "$ev/lib/foo_price.dart"
echo 'class FooCart { int get count => 1; }' > "$ev/lib/foo_cart.dart"
echo 'class Unrelated {}' > "$ev/lib/unrelated.dart"
echo 'void main() { FooPrice(); }' > "$ev/test/unit/price_test.dart"
printf "@TestOn('browser')\nvoid main() { FooCart(); }\n" > "$ev/test/unit/cart_page_test.dart"
echo 'void main() { FooCart(); }' > "$ev/patrol_test/buy_foo_test.dart"
echo '# Foo' > "$ev/README.md"
eg add -A; eg commit -m base; eg checkout -b task
sed -i.bak 's/=> 1/=> 2/' "$ev/lib/foo_price.dart" "$ev/lib/foo_cart.dart"; rm -f "$ev"/lib/*.bak
eg commit -am change; esha=$(git -C "$ev" rev-parse --short HEAD)
evidence() { eout=$(cd "$ev" && printf '%s\n' "$1" | bash "$kit/plugins/core/scripts/check-pr-evidence.sh" "${2:-main}" - 2>&1); ecode=$?; }
expect() { # <name> <exit code> <text the output has, or empty>
  [ "$ecode" -eq "$2" ] && { [ -z "$3" ] || echo "$eout" | grep -qF -- "$3"; } && ok "check-pr-evidence: $1" || { bad "check-pr-evidence: $1 (exit $ecode)"; echo "$eout"; }
}
egood="## Tests
- Green run (commit $esha): \`dart test test/unit\` — 40 passed
- Browser (commit $esha): \`flutter test --platform chrome\` — 12 passed
- Patrol (commit $esha): 3 of 3 passed
- Mutation (diff vs main, $esha): 2 files, 8/8, 100%"
with() { evidence "${egood/"$1"/"$2"}"; }
evidence "$egood"; expect "complete evidence passes" 0 "0 gaps, 2 logic files, 3 test files"
evidence ""; expect "an empty description has every gap" 1 "5 gaps"
evidence "$(echo "$egood" | sed 's/## Tests/## Review/')"; expect "the Review section is not evidence" 1 "5 gaps"
evidence "${egood//$esha/abcdef1}"; expect "a commit that is not in the PR is no evidence" 1 "GAP  commit: no passed run"
with "2 files" "1 files"; expect "a mutation run that covers too few files" 1 "GAP  mutation: 2 logic files changed"
with "2 files, 8/8, 100%" "1 files, 8/8; excluded: foo_cart (one getter)"; expect "an excluded file named with its reason" 0 ""
with "2 files, 8/8, 100%" "2 files, 0/9"; expect "survivors nobody explains" 1 "GAP  mutation: not every mutant was killed"
with "Mutation (diff vs main, $esha)" "Mutation"; expect "a mutation result without a commit" 1 "GAP  mutation: the result names no commit"
with "- Mutation (diff vs main, $esha): 2 files, 8/8, 100%" "- Adds the updateFoo GraphQL mutation in foo_price and foo_cart."; expect "another kind of mutation is no result" 1 "GAP  mutation: no result"
for said in "before the merge" "deferred to the batch run" "to be run later"; do
  with "3 of 3 passed" "$said"; expect "'$said' is not a result" 1 "GAP  suite patrol_test: the text names no passed run"
done
with "3 of 3 passed" "2 failed"; expect "failed tests are not a pass" 1 "GAP  suite patrol_test: the text says tests failed"
with "3 of 3 passed" "not needed: only a getter nobody sees"; expect "a suite said to be not needed is a note" 0 "note suite patrol_test: said to be not needed"
evidence "$(echo "$egood" | grep -v Browser)"; expect "a browser file needs a browser run" 1 "GAP  suite test/unit (browser): no recorded run"
evidence "All on commit $esha:

- Unit: 40 passed
- Red/green: 3 failed, then 4 passed
- Full suite: green
- Mutation: 2 files, 8/8"; expect "one commit for a whole list, one full run for all suites" 0 ""
evidence "### Unit

40 passed on $esha

### Browser

12 passed on $esha

### Patrol

3 passed on $esha

### Mutation

2 files, 8/8 on $esha"; expect "a heading names the suite" 0 ""
echo 'class FooCart { int get count => 3; }' > "$ev/lib/foo_cart.dart"; eg commit -am more; elast=$(git -C "$ev" rev-parse --short HEAD)
evidence "$egood"; expect "code changed after the run" 1 "GAP  suite patrol_test: older than lib/foo_cart.dart"
expect "and after the mutation run" 1 "GAP  mutation: older than lib/foo_cart.dart"
evidence "$egood
- \`flutter analyze\` (commit $elast) — pass"; expect "a newer check does not make an old run fresh" 1 "GAP  suite patrol_test: older than"
[[ "$eout" != *"GAP  suite test/unit:"* ]] && ok "check-pr-evidence: a run the change does not reach stays good" || bad "check-pr-evidence: unit run called old"
# A task branch merged in after the run counts; the base merged in does not.
eg checkout main; echo 'class Other {}' > "$ev/lib/other.dart"; eg add -A; eg commit -m other
eg checkout task; eg merge --no-edit main
evidence "${egood//$esha/$elast}"; expect "merging the base does not make runs old" 0 ""
eg checkout -b side; echo 'class FooPrice { int get total => 9; }' > "$ev/lib/foo_price.dart"; eg commit -am side
eg checkout task; eg merge --no-ff --no-edit side
evidence "${egood//$esha/$elast}"; expect "code merged from another branch does" 1 "GAP  suite test/unit: older than lib/foo_price.dart"
eg checkout main
evidence "$egood"; expect "a checkout without the change is an error" 2 "changes nothing"
eg checkout -b docs; echo more >> "$ev/README.md"; eg commit -am docs
evidence ""; expect "a documentation change needs nothing" 0 "nothing to check"
eg checkout main; eg checkout -b rules; echo 'allow read;' > "$ev/db.rules"; eg add -A; eg commit -m rules
evidence ""; expect "a rules or SQL file needs a run" 1 "GAP  commit: no passed run"
eg checkout main; eg checkout -b comment; echo '// why' >> "$ev/lib/foo_cart.dart"; eg commit -am comment
evidence "Unit, commit $(git -C "$ev" rev-parse HEAD): 40 passed"; expect "a comment is not logic" 0 "0 logic files"
eg checkout main; eg checkout -b move; eg mv lib/foo_cart.dart lib/foo_basket.dart; eg commit -m move
evidence "Unit, commit $(git -C "$ev" rev-parse HEAD): 40 passed"; expect "a rename is not logic" 0 "0 logic files"
# Two packages with a suite of the same kind, and Go.
eg checkout main; eg checkout -b go; mkdir -p "$ev/pkg/a/test" "$ev/pkg/b/test" "$ev/shop"
echo 'export function fooTotal() { return 1; }' > "$ev/lib/foo.ts"
echo 'fooTotal();' > "$ev/pkg/a/test/foo.test.ts"; echo 'fooTotal();' > "$ev/pkg/b/test/foo.test.ts"
printf 'package shop\n\nfunc (b *Basket) Sum(out *int) {\n}\n' > "$ev/shop/sum.go"; printf 'package shop\n' > "$ev/shop/sum_test.go"
eg add -A; eg commit -m go-base; eg branch go-start
printf 'export function fooTotal() {\n  const result = 2;\n  return result;\n}\n' > "$ev/lib/foo.ts"
printf 'package shop\n\nfunc (b *Basket) Sum(out *int) {\n*out = 2\n}\n' > "$ev/shop/sum.go"
eg commit -am go-change; esha=$(git -C "$ev" rev-parse --short HEAD)
evidence "On $esha: pkg/a unit 3 passed; shop unit 1 passed. Mutation: 2 files, 4/4." go-start
expect "the other package's suite is named" 1 "GAP  suite pkg/b/test: no recorded run"
expect "Go code reaches the tests beside it" 1 "2 logic files, 3 test files"
evidence "On $esha: pkg/a unit 3 passed; pkg/b unit 3 passed; shop unit 1 passed. Mutation: 2 files, 4/4." go-start
expect "every package named" 0 ""
evidence "$egood" nowhere; expect "refuses an unknown base" 2 ""
rm -rf "$ev"
rm -rf "$tu"

echo "Growth calculator"
if command -v python3 >/dev/null 2>&1; then
  calc="$kit/plugins/marketing/skills/running-growth-tests/experiment.py"
  calculates() { # calculates <text the output must hold> <arguments>
    want=$1; shift
    got=$(python3 -B "$calc" "$@" 2>&1)
    echo "$got" | grep -qF -- "$want" && ok "experiment $1: $want" || { bad "experiment $*: no '$want'"; echo "$got"; }
  }
  silent() { # silent <text the output must not hold> <arguments>
    want=$1; shift
    python3 -B "$calc" "$@" 2>&1 | grep -qF -- "$want" && bad "experiment $*: says '$want'" || ok "experiment $1: does not say '$want'"
  }
  calculates "13914 people per variant, 27828 in all" size --base 3% --lift 20%
  calculates "1962 people per variant" size --base 5% --lift 50% --variants 3
  calculates "2449 people per variant" size --base 5% --lift 50% --variants 3 --looks 3
  calculates "6 week(s)" size --base 5% --lift 50% --variants 3 --per-day 150
  calculates "cost: 2355 at 0.4" size --base 5% --lift 50% --variants 3 --cost 0.4
  calculates "smallest lift it can show is 49.9%" size --base 5% --variants 3 --people 5900
  calculates "cannot show any lift" size --base 5% --variants 3 --people 9
  calculates "125 people per variant: too few" size --base 5% --variants 3 --budget 150 --cost 0.4
  calculates "--budget needs --cost" size --base 5% --budget 150
  calculates "either --lift" size --base 5% --lift 20% --people 900
  calculates "above 100%" size --base 60% --lift 80%
  calculates "at least 2 variants" size --base 5% --lift 50% --variants 1
  calculates "expected a share" size --base 3 --lift 20%
  calculates "expected a lift" size --base 3% --lift nan
  calculates "likely 8.29% to 12%" read A=100/1000 B=140/1000 --planned 1000
  calculates "B is higher than A (p 0.0216" read A=100/1000 B=140/1000 C=105/1000 --planned 1000
  calculates "B minus A: +4 points, likely +1.15 to +6.86" read A=100/1000 B=140/1000 --planned 1000
  calculates "no proven difference (p 0.0216, limit 0.0167)" read A=100/1000 B=140/1000 C=105/1000 --planned 1000 --looks 3
  calculates "no proven difference (p 0.0734" read A=10/100 B=20/100 --planned 100
  calculates "FINISHED, NO DIFFERENCE PROVEN" read A=80/10000 B=100/10000 C=86/10000 --planned 9000 --split platform
  calculates "NOT FINISHED" read A=10/100 B=90/100 --planned 500
  silent "higher than" read A=10/100 B=90/100 --planned 500
  calculates "B is higher than A" read A=10/100 B=90/100 --planned 500 --looks 3
  calculates "NOT FINISHED: go on to the planned 500" read A=10/100 B=12/100 --planned 500 --looks 3
  calculates "NO PLAN" read A=12/400 B=190/410 C=9/395
  silent "higher than" read A=12/400 B=190/410 C=9/395
  calculates "BROKEN" read A=10/900 B=90/500 --planned 100
  silent "higher than" read A=10/900 B=90/500 --planned 100
  calculates "BROKEN" read A=100/1000 B=100/1000 C=100/1180 --planned 900
  silent "BROKEN" read A=100/1000 B=100/1000 C=100/1130 --planned 900
  calculates "B is higher than A" read A=10/900 B=90/500 --planned 100 --split platform
  calculates "no proven difference (p 1," read A=0/500 B=0/500 --planned 500
  calculates "between 0 and people" read A=5/3 B=1/3 --planned 3
  calculates "different names" read A=1/3 A=1/3 --planned 3
  calculates "STOP" stop --spent 45 --target 15 --results 0
  calculates "GO ON" stop --spent 45 --target 15 --results 0 --risk 2%
  calculates "stop at 44.94 spent" stop --spent 40 --target 15 --results 0
  calculates "stop at 71.16 spent" stop --spent 60 --target 15 --results 1
  calculates "stop at 0.30 spent" stop --spent 0.2 --target 0.1 --results 0
  calculates "week 2 after: 25, above normal" trend --before 12,14,13,11,13,12 --after 13,25
  calculates "week 1 after: 4, below normal" trend --before 12,14,13,11,13,12 --after 4
  calculates "NO VISIBLE CHANGE" trend --before 12,14,13,11,13,12 --after 13,15
  calculates "NO VISIBLE CHANGE" trend --before 10,12,15,16,18,20 --after 22,24
  calculates "NO VISIBLE CHANGE" trend --before 100,110,121,133,146,161 --after 177
  calculates "+10% a week" trend --before 100,110,121,133,146,161 --after 177
  calculates "no ups and downs" trend --before 5,5,5,5,5,5 --after 6
  calculates "at most half as many weeks" trend --before 12,14,13,11,13,12 --after 13,13,13,13
  calculates "at least 6 weeks" trend --before 12,14 --after 13
  calculates "WARNING: worse than the goal (20%): last week, chance" watch --goal 20% --weeks 20/200
  calculates "QUIET against the goal" watch --goal 20% --weeks 68/350
  calculates "needs about 334 people, there are 20" watch --goal 20% --weeks 2/20
  silent "WARNING" watch --goal 20% --weeks 1/20
  calculates "WARNING: worse than the goal (20%): last 4 weeks" watch --goal 20% --weeks 27/200,28/200,29/200,29/200
  calculates "WARNING: worse than the weeks before (20%)" watch --before 180/900 --weeks 18/200
  silent "WARNING" watch --before 6/30 --weeks 18/200
  calculates "hold too few people to compare" watch --before 6/30 --weeks 18/200
  calculates "WARNING: worse than the goal (2%)" watch --goal 2% --bad high --weeks 12/200
  silent "WARNING" watch --goal 2% --bad high --weeks 0/200
  calculates "give --goal, or --before" watch --weeks 3/20
  calculates "WARNING: worse than the weeks before (0%)" watch --before 0/500 --goal 1% --bad high --weeks 12/200
  calculates "WARNING: worse than the goal (1%)" watch --before 0/500 --goal 1% --bad high --weeks 12/200
  calculates "a share of 0 or 100%" watch --before 0/500 --bad high --weeks 0/200
  calculates "give a smaller --change" watch --goal 80% --bad high --weeks 2/3
  calculates "last week: nobody came" watch --goal 20% --weeks 3/20,0/0
  calculates "last 2 weeks: 3 of 20" watch --goal 20% --weeks 3/20,0/0
  calculates "nobody came in these weeks" watch --goal 20% --weeks 0/0
  calculates "at most the last 4 weeks" watch --goal 20% --weeks 1/9,1/9,1/9,1/9,1/9
  calculates "between 0 and people" watch --goal 20% --weeks 9/3
  calculates "the most one arrival may cost: 0.2" price --margin 1.2 --real 25% --brings 0.25 --give 50%
  calculates "the most one arrival may cost: 0.4" price --margin 1.2 --real 25% --brings 0.25
  calculates "the most one real user may cost: 0.6" price --margin 1.2 --real 25% --brings 0.25 --give 50%
  calculates "expected a share" price --margin 1.2 --real 25% --give 50
  calculates "below 1" price --margin 1.2 --real 25% --brings 1
else
  skip "growth calculator (python3 not installed)"
fi

echo "Skills, agents, rules"
names=
for f in "$kit"/plugins/*/skills/*/SKILL.md; do
  dir=$(basename "$(dirname "$f")")
  name=$(sed -n '2s/^name: //p' "$f")
  [ "$name" = "$dir" ] || bad "skill name '$name' != folder '$dir'"
  names+="$name"$'\n'
done
# Claude Code lists every skill as "- plugin:name: description" within a budget of
# 1% of the context window in characters (8,000 at 200k tokens); past it,
# descriptions collapse to bare names by priority and those skills stop
# triggering. Keep each description a short "what + Use when" line and core plus
# one stack under 10,000: it fits whole at 1M-token contexts (40,000) and keeps
# most descriptions at 200k, where the largest stack (flutter) is just over.
if command -v python3 >/dev/null 2>&1; then
  listing=$(python3 -I - "$kit" <<'PY'
import glob, os, re, sys
kit = sys.argv[1]
sizes = {}
for f in sorted(glob.glob(os.path.join(kit, 'plugins/*/skills/*/SKILL.md'))):
    plugin, name = f.split(os.sep)[-4], f.split(os.sep)[-2]
    head = open(f).read()[4:].split('\n---\n', 1)[0]
    try:
        import yaml
        try:
            fm = yaml.safe_load(head) or {}
        except yaml.YAMLError as e:
            print(f"FAIL skill {plugin}:{name} front matter is not valid YAML (quote values that contain ': '): {str(e).splitlines()[0]}")
            continue
        desc = fm.get('description')
        desc = desc if isinstance(desc, str) else ''
        raw = re.search(r'^description:.*\n(?![ \t])', head + '\n', re.M)
    except ImportError:
        m = re.search(r'^description: *(.*)$', head, re.M)
        desc = (m.group(1) if m else '').strip()
        raw = re.search(r'^description:.*\n(?![ \t])', head + '\n', re.M)
        if desc[:1] in '"\'':
            desc = desc[1:-1]
        elif ': ' in desc or ' #' in desc:
            print(f"FAIL skill {plugin}:{name} description contains ': ' or ' #' unquoted; quote it")
    if not desc.strip() or '\n' in desc or not raw or desc in ('>-', '>', '|', '|-'):
        print(f"FAIL skill {plugin}:{name} needs a one-line description (not empty, folded, or continued)")
        continue
    if len(desc) > 200:
        print(f"FAIL skill {plugin}:{name} description is {len(desc)} chars; keep it at 200 or less")
    sizes[plugin] = sizes.get(plugin, 0) + len(f"- {plugin}:{name}: {desc}") + 1
for plugin, size in sizes.items():
    total = size + (sizes.get('core', 0) if plugin != 'core' else 0)
    label = plugin if plugin == 'core' else f"core + {plugin}"
    print(("ok   " if total <= 10000 else "FAIL ") + f"skill listing {label}: {total} chars (limit 10000)")
PY
)
  while IFS= read -r line; do
    case $line in ok*) ok "${line#ok   }" ;; FAIL*) bad "${line#FAIL }" ;; esac
  done <<< "$listing"
else
  for f in "$kit"/plugins/*/skills/*/SKILL.md; do
    grep -q '^description: ..' "$f" || bad "skill $(basename "$(dirname "$f")") has no description"
  done
  skip "skill listing budget (python3 not installed)"
fi
dupes=$(printf '%s' "$names" | sort | uniq -d)
[ -z "$dupes" ] && ok "skill names unique across plugins" || bad "duplicate skill names: $dupes"
for f in "$kit"/plugins/*/agents/*.md; do
  grep -q '^name: ' "$f" && grep -q '^description: ' "$f" && ok "agent $(basename "$f")" || bad "agent $(basename "$f") front matter"
done
for f in "$kit"/plugins/*/rules/*.md; do
  [ "$(head -1 "$f")" = "---" ] && grep -q '^description: ' "$f" && ok "rule ${f#$kit/plugins/}" || bad "rule ${f#$kit/plugins/} front matter"
done
for f in "$kit/plugins/core/working-agreement.md" "$kit"/plugins/*/rules/*.md; do
  size=$(wc -c < "$f")
  [ "$size" -lt 9000 ] && ok "fits the 10k hook cap: ${f#$kit/plugins/} ($size chars)" || bad "${f#$kit/plugins/} is $size chars; keep it under 9000 (split it or move procedure into a skill)"
done
for dir in "$kit"/plugins/*/rules; do
  plugin=$(basename "$(dirname "$dir")")
  hooks="$kit/plugins/$plugin/hooks/hooks.json"
  cmp -s "$kit/plugins/core/scripts/print-rule.sh" "$kit/plugins/$plugin/scripts/print-rule.sh" \
    && ok "$plugin: print-rule.sh matches core's" || bad "$plugin: scripts/print-rule.sh missing or differs from core's"
  for f in "$dir"/*.md; do
    name=$(basename "$f" .md)
    for event in SessionStart SubagentStart; do
      suffix=$([ $event = SubagentStart ] && echo " --subagent")
      jq -e --arg c "print-rule.sh\" $name$suffix" "[.hooks.${event}[]?.hooks[].command | endswith(\$c)] | any" "$hooks" >/dev/null 2>&1 \
        && ok "$plugin: $event hook prints $name" || bad "$plugin: no $event hook prints $name"
    done
  done
done
for f in "$kit"/plugins/*/hooks/hooks.json; do
  for agent in $(jq -r '.hooks.SubagentStart[]?.matcher' "$f" | tr '|' '\n' | grep ':'); do
    [ -f "$kit/plugins/${agent%%:*}/agents/${agent#*:}.md" ] && ok "SubagentStart matcher agent $agent exists" || bad "SubagentStart matcher names missing agent $agent ($f)"
  done
done
tools() { sed -n "s/^$2: //p" "$kit/plugins/$1.md" | tr -d ' ' | tr ',' '\n'; }
for agent in core/agents/developer core/agents/reviewer core/agents/architect; do
  tools "$agent" tools | grep -qx Skill && ok "$(basename $agent) can load skills" || bad "$(basename $agent) has no Skill tool"
done
tools core/agents/reviewer tools | grep -qxE 'Edit|Write' && bad "reviewer can edit" || ok "reviewer has no Edit/Write"
tools core/agents/architect tools | grep -qxE 'Agent|Task' && bad "architect can start agents" || ok "architect cannot start agents"
tools core/agents/ux-designer tools | grep -qxE 'Edit' && bad "ux-designer can edit" || ok "ux-designer has no Edit"
tools core/agents/cost-analyst tools | grep -qxE 'Edit' && bad "cost-analyst can edit" || ok "cost-analyst has no Edit"
tools core/agents/process-analyst tools | grep -qxE 'Edit|Agent|Task' && bad "process-analyst can edit or start agents" || ok "process-analyst has no Edit, starts no agents"
tools marketing/agents/marketer tools | grep -qxE 'Agent|Task|mcp__.*' && bad "marketer can start agents or use connected accounts" || ok "marketer has no agents, no connected accounts"
tools marketing/agents/marketer tools | grep -qx Skill && ok "marketer can load skills" || bad "marketer has no Skill tool"
[ "$(tools core/agents/manual-qa disallowedTools | grep -cxE 'Edit|Write')" = 2 ] && ok "manual-qa cannot edit" || bad "manual-qa must disallow Edit and Write"

echo "References"
text=$(find "$kit/plugins" "$kit/README.md" -name '*.md' -not -path '*/evals/*')
# Paths and names that no longer exist; grow this list when something is renamed.
end='([^a-z-]|$)'
removed="setup-cursor-skills|(^|[^a-z-])(creating-repositories|running-localization-pipeline|patrol-testing|localization-flutter|localization-functions|testing-flutter|testing-functions|auditing-security|auditing-performance|firestore-operations|junior)$end"
stale=$(echo "$text" | xargs grep -nE "$removed")
[ -z "$stale" ] && ok "no references to removed paths or names" || { bad "references to removed paths or names:"; echo "$stale" | sed 's/^/        /'; }
skills=$(find "$kit"/plugins/*/skills -mindepth 1 -maxdepth 1 -type d -exec basename {} \;)
missing=$(echo "$text" | xargs grep -ohE '`[a-z]+ing-[a-z-]+`' | tr -d '`' | sort -u | while read -r ref; do echo "$skills" | grep -qx "$ref" || echo "$ref"; done)
[ -z "$missing" ] && ok "every referenced skill exists" || bad "referenced skills that do not exist: $(echo $missing)"
missing=$(echo "$text" | xargs grep -ohE '`(core|flutter|firebase-functions|backend|go|marketing):[a-z-]+`' | tr -d '`' | sort -u | while read -r ref; do
  p=${ref%%:*}; n=${ref#*:}
  [ -f "$kit/plugins/$p/agents/$n.md" ] || [ -d "$kit/plugins/$p/skills/$n" ] || echo "$ref"
done)
[ -z "$missing" ] && ok "every namespaced agent or skill exists" || bad "namespaced references that do not exist: $(echo $missing)"

# Project names must not leak into the kit. The list is per maintainer and
# git-ignored: one extended regex per line in tests/forbidden.local.
forbidden="$kit/tests/forbidden.local"
if [ -f "$forbidden" ]; then
  pattern=$(grep -v '^[[:space:]]*\(#\|$\)' "$forbidden" | paste -sd'|' -)
  leaks=$([ -n "$pattern" ] && grep -rniE "$pattern" "$kit/plugins" "$kit/evals" "$kit/README.md" "$kit/.claude-plugin" --exclude-dir=results)
  [ -z "$leaks" ] && ok "no project names from tests/forbidden.local" || { bad "project names in the kit:"; echo "$leaks" | cut -c1-200 | sed 's/^/        /'; }
else
  skip "project-name leak check (no tests/forbidden.local)"
fi

# "`name` rule → Section" must name a real "## Section" heading in that rule.
if command -v python3 >/dev/null 2>&1; then
  dangling=$(python3 -I - "$kit" <<'PY'
import glob, os, re, sys
kit = sys.argv[1]
rules = {}
for f in glob.glob(os.path.join(kit, 'plugins/*/rules/*.md')):
    heads = [re.sub(r'\s*\(.*\)$', '', l[3:].strip()) for l in open(f) if l.startswith('## ')]
    rules.setdefault(os.path.basename(f)[:-3], []).extend(heads)
pat = re.compile(r'`([a-z-]+)` rule → ([A-Z][A-Za-z-]*(?: [A-Za-z-]+)*)')
for f in glob.glob(os.path.join(kit, 'plugins/**/*.md'), recursive=True):
    for n, line in enumerate(open(f), 1):
        for name, section in pat.findall(line):
            if name not in rules:
                continue
            if not any(h == section or h.startswith(section + ' ') for h in rules[name]):
                print(f"{os.path.relpath(f, kit)}:{n}: `{name}` rule → {section}")
PY
)
  [ -z "$dangling" ] && ok "section references name real rule headings" || { bad "section references to missing headings:"; echo "$dangling" | sed 's/^/        /'; }
else
  skip "section references (python3 not installed)"
fi

echo "Hooks"
check="$kit/plugins/core/scripts/check-edited-file.sh"
if command -v dart >/dev/null 2>&1; then
  echo "{\"tool_input\":{\"file_path\":\"$kit/tests/fixtures/good.dart\"}}" | bash "$check" 2>/dev/null && ok "edit hook passes a clean Dart file" || bad "edit hook flagged a clean Dart file"
  echo "{\"tool_input\":{\"file_path\":\"$kit/tests/fixtures/bad.dart\"}}" | bash "$check" 2>/dev/null; [ $? -eq 2 ] && ok "edit hook reports a Dart error" || bad "edit hook missed a Dart error"
else
  skip "edit hook Dart checks (dart not installed)"
fi
if command -v gofmt >/dev/null 2>&1; then
  echo "{\"tool_input\":{\"file_path\":\"$kit/tests/fixtures/good.go\"}}" | bash "$check" 2>/dev/null && ok "edit hook passes a clean Go file" || bad "edit hook flagged a clean Go file"
  echo "{\"tool_input\":{\"file_path\":\"$kit/tests/fixtures/bad.go\"}}" | bash "$check" 2>/dev/null; [ $? -eq 2 ] && ok "edit hook reports a Go error" || bad "edit hook missed a Go error"
else
  skip "edit hook Go checks (go not installed)"
fi
careful="$kit/plugins/core/scripts/block-risky-command.sh"
for c in 'rm -rf build' 'rm -r build' 'git push --force origin main' 'git -C ../repo push --force' 'git push origin --delete old' 'git reset --hard HEAD~1' 'git checkout .' 'psql -c "drop table users"' 'firebase --project p deploy' 'kubectl delete pod x' 'find . -name x -delete' 'npx firebase-tools deploy' 'git --git-dir /r push --force' 'git restore .'; do
  jq -n --arg c "$c" '{tool_input:{command:$c}}' | bash "$careful" 2>/dev/null; [ $? -eq 2 ] && ok "careful blocks: $c" || bad "careful let through: $c"
done
for c in 'git push -u origin feature/x' 'git status' 'rm notes.txt' 'git branch -d merged' 'git checkout main' 'gcloud logging read severity>=ERROR' 'gcloud run services describe x | grep reset' 'psql -c "DELETE FROM jobs WHERE id = 1"' 'docker compose down' 'git restore --staged .'; do
  jq -n --arg c "$c" '{tool_input:{command:$c}}' | bash "$careful" 2>/dev/null && ok "careful allows: $c" || bad "careful blocked: $c"
done
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/flutter/.claude/rules/ui" "$tmp/firebase-functions/.claude"
printf -- '---\ndescription: Sample project rule\npaths:\n  - "lib/**"\n---\n\n# Sample project rule\n\n- Use FooWidget.\n' > "$tmp/flutter/.claude/rules/ui/widgets.md"
out=$(CLAUDE_PROJECT_DIR="$tmp/flutter" bash "$kit/plugins/core/scripts/session-start.sh")
echo "$out" | grep -q '^# Working agreement' && ok "session hook prints the working agreement" || bad "session hook output"
out=$(CLAUDE_PROJECT_DIR="$tmp/flutter" bash "$kit/plugins/core/scripts/print-project-rules.sh")
echo "$out" | jq -e '.hookSpecificOutput.hookEventName == "SubagentStart" and (.hookSpecificOutput.additionalContext | startswith("# Sample project rule"))' >/dev/null 2>&1 \
  && ok "Plan gets the repository rules as JSON" || bad "print-project-rules.sh output"
[ -z "$(CLAUDE_PROJECT_DIR="$tmp/firebase-functions" bash "$kit/plugins/core/scripts/print-project-rules.sh")" ] && ok "no Plan context without repository rules" || bad "print-project-rules.sh printed without rules"
upd="$kit/plugins/core/scripts/update-kit.sh"
fake="$tmp/fakebin"; home="$tmp/home"
mkdir -p "$fake" "$home/plugins/marketplaces/agent-kit/.claude-plugin"
printf '#!/bin/bash\necho "$*" >> "%s/calls"\n' "$tmp" > "$fake/claude"; chmod +x "$fake/claude"
cp "$kit/.claude-plugin/marketplace.json" "$home/plugins/marketplaces/agent-kit/.claude-plugin/"
echo '{"version":2,"plugins":{"core@agent-kit":[]}}' > "$home/plugins/installed_plugins.json"
PATH="$fake:$PATH" CLAUDE_CONFIG_DIR="$home" CLAUDE_CODE_REMOTE= bash "$upd"
[ ! -e "$tmp/calls" ] && ok "kit update does nothing outside cloud sessions" || bad "kit update ran outside a cloud session"
out=$(PATH="$fake:$PATH" CLAUDE_CONFIG_DIR="$home" CLAUDE_CODE_REMOTE=true AGENT_KIT_UPDATE_FOREGROUND=1 bash "$upd")
{ [ -z "$out" ] && grep -qx 'plugin marketplace update agent-kit' "$tmp/calls" && grep -qx 'plugin update core@agent-kit' "$tmp/calls" && grep -qx 'plugin install flutter@agent-kit' "$tmp/calls"; } \
  && ok "kit update in cloud: refreshes the marketplace, updates installed plugins, installs new ones" || bad "kit update calls: $(tr '\n' ';' < "$tmp/calls" 2>/dev/null)"
rm -f "$tmp/calls"
PATH="$fake:$PATH" CLAUDE_CONFIG_DIR="$home" CLAUDE_CODE_REMOTE=true AGENT_KIT_UPDATE_FOREGROUND=1 bash "$upd"
[ ! -e "$tmp/calls" ] && ok "kit update runs once per container start" || bad "kit update ran twice within the stamp window"
stacks="$tmp/stacks"
mkdir -p "$stacks/app" "$stacks/backend/functions"
printf 'dependencies:\n  flutter:\n    sdk: flutter\n' > "$stacks/app/pubspec.yaml"
printf '{"dependencies": {"firebase-functions": "^6.0.0"}}\n' > "$stacks/backend/functions/package.json"
mkdir -p "$stacks/server"
printf 'module example.com/server\n\ngo 1.26\n' > "$stacks/server/go.mod"
mkdir -p "$tmp/empty"
for dir in "$kit"/plugins/*/; do
  plugin=$(basename "$dir")
  [ "$plugin" = core ] && continue
  [ -d "$dir/rules" ] || continue # no rules, nothing to print (marketing)
  [ -f "$kit/plugins/$plugin/stack-markers" ] && ok "$plugin: has stack-markers" || bad "$plugin: no stack-markers"
  rule=$(basename "$(ls "$kit/plugins/$plugin/rules/"*.md | head -1)" .md)
  [ -n "$(CLAUDE_PROJECT_DIR="$stacks" bash "$kit/plugins/$plugin/scripts/print-rule.sh" "$rule")" ] \
    && ok "$plugin: prints with its stack" || bad "$plugin: silent with its stack"
  [ -z "$(CLAUDE_PROJECT_DIR="$tmp/empty" bash "$kit/plugins/$plugin/scripts/print-rule.sh" "$rule")" ] \
    && ok "$plugin: silent without its stack" || bad "$plugin: printed rules without its stack"
done
only() { # only <folder> <plugins that print>: every stack plugin with markers prints there exactly when listed
  for dir in "$kit"/plugins/*/; do
    plugin=$(basename "$dir"); [ -f "$dir/stack-markers" ] || continue
    rule=$(basename "$(ls "$dir/rules/"*.md | head -1)" .md)
    out=$(CLAUDE_PROJECT_DIR="$1" bash "$dir/scripts/print-rule.sh" "$rule")
    case " $2 " in *" $plugin "*) [ -n "$out" ] ;; *) [ -z "$out" ] ;; esac \
      && ok "$plugin: right with only ${1##*/}" || bad "$plugin: wrong with only ${1##*/}"
  done
}
only "$stacks/app" "flutter"
only "$stacks/server" "backend go"
only "$stacks/backend" "backend firebase-functions"
[ -n "$(CLAUDE_PROJECT_DIR="$tmp/empty" bash "$kit/plugins/core/scripts/print-rule.sh" minimal-change)" ] && ok "core: prints in any folder" || bad "core: silent without a stack"
mkdir -p "$stacks/app/.git" "$stacks/app/.claude/rules" "$stacks/app/.claude/skills/doing-foo"
printf -- '---\ndescription: Sample\npaths:\n  - "lib/**"\n---\n\n# Sample\n' > "$stacks/app/.claude/rules/sample.md"
printf -- '---\ndescription: General\n---\n\n# General\n' > "$stacks/app/.claude/rules/general.md"
printf -- '---\nname: doing-foo\ndescription: Sample\n---\n' > "$stacks/app/.claude/skills/doing-foo/SKILL.md"
out=$(CLAUDE_PROJECT_DIR="$stacks" bash "$kit/plugins/core/scripts/print-nested-repositories.sh")
{ echo "$out" | grep -qF '`app/.claude/rules/sample.md`: `lib/**`' && echo "$out" | grep -qF 'app/.claude/skills/doing-foo/SKILL.md'; } \
  && ok "session above repositories lists their rules and skills" || bad "print-nested-repositories.sh output"
{ echo "$out" | grep -qF '`app/.claude/rules/general.md`: every file (already loaded)' && echo "$out" | grep -qF 'rules for every file are already loaded'; } \
  && ok "session above repositories marks rules without paths as already loaded" || bad "print-nested-repositories.sh does not mark rules without paths as loaded"
[ -z "$(CLAUDE_PROJECT_DIR="$stacks/app" bash "$kit/plugins/core/scripts/print-nested-repositories.sh")" ] \
  && ok "session inside a repository lists nothing" || bad "print-nested-repositories.sh printed inside a repository"
for dir in "$kit"/plugins/*/; do
  plugin=$(basename "$dir")
  hooks="$kit/plugins/$plugin/hooks/hooks.json"
  [ -f "$hooks" ] || continue
  while IFS= read -r cmd; do
    out=$(CLAUDE_PROJECT_DIR="$stacks" CLAUDE_PLUGIN_ROOT="$kit/plugins/$plugin" bash -c "$cmd")
    { echo "$out" | head -1 | grep -q '^# ' && ! echo "$out" | grep -qE '^(paths|description):'; } \
      && ok "$plugin: rule ${cmd##*.sh\" } prints the rule without front matter" || bad "$plugin: rule ${cmd##*.sh\" } output"
  done < <(jq -r '.hooks.SessionStart[].hooks[].command | select(contains("print-rule.sh"))' "$hooks")
  while IFS= read -r cmd; do
    out=$(CLAUDE_PROJECT_DIR="$stacks" CLAUDE_PLUGIN_ROOT="$kit/plugins/$plugin" bash -c "$cmd")
    echo "$out" | jq -e '.hookSpecificOutput.hookEventName == "SubagentStart" and (.hookSpecificOutput.additionalContext | startswith("# "))' >/dev/null 2>&1 \
      && ok "$plugin: rule ${cmd##*.sh\" } gives subagents the rule as JSON" || bad "$plugin: rule ${cmd##*.sh\" } subagent output"
  done < <(jq -r '.hooks.SubagentStart[]?.hooks[].command | select(contains("print-rule.sh"))' "$hooks")
done

echo
if [ "$failures" -eq 0 ]; then echo "All checks passed."; else echo "$failures check(s) failed."; exit 1; fi
