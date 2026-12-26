#!/usr/bin/env python3
"""Prepare the status dashboard for publishing: python3 -I update.py <dashboard folder>

Checks status.json, writes strings.json (English plus the folder's strings.local.json),
adds this hour to activity.json, and copies the page. How to use it: ../dashboard.md.
Commits, merged PRs, and decisions to review come from GitHub (GET calls through `gh`);
without GitHub those numbers stay as they were. Exit code 1: fix status.json, publish nothing.
"""
import base64, json, pathlib, re, shutil, subprocess, sys, urllib.parse, zoneinfo
from collections import Counter
from datetime import datetime, timedelta, timezone

KIT = pathlib.Path(__file__).resolve().parent
KEEP = timedelta(days=15)
# Commits reach GitHub late, so the last two days are counted again on every run.
REDO = timedelta(hours=48)
COUNTERS = ("commits", "prs", "rounds", "blockersOpen", "blockersFound", "findings", "decisions")


class GitHubError(Exception):
    pass


def load(path):
    return json.loads(path.read_text(encoding="utf-8"))


def save(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False, indent=0), encoding="utf-8")


def when(text):
    time = datetime.fromisoformat(text.replace("Z", "+00:00"))
    if time.tzinfo is None:
        raise ValueError(f"{text} has no time zone")
    return time.astimezone(timezone.utc)


def stamp(time):
    return time.strftime("%Y-%m-%dT%H:%M:%SZ")


def floor(time):
    return time.replace(minute=0, second=0, microsecond=0)


def is_number(value):
    return type(value) in (int, float) and value >= 0


def is_counter(value):
    return value is None or type(value) is int and value >= 0 or isinstance(value, str) and bool(re.fullmatch(r"\d+\+", value))


def check(status, now):
    errors, warnings = [], []

    def interval(value, where):
        good = isinstance(value, list) and len(value) == 2 and all(map(is_number, value)) and value[0] <= value[1]
        if value is not None and not good:
            errors.append(f"{where}: left must be null or [min, max]")
        return good

    def rows(value, where, field):
        """The rows of a list whose rows need a text in `field`; anything else is an error."""
        good = [r for r in value if isinstance(r, dict) and isinstance(r.get(field), str) and r[field]] if isinstance(value, list) else []
        if not isinstance(value, list) or len(good) < len(value):
            errors.append(f"{where} must be a list of objects with {field}")
        return good

    for key in ("title", "language", "timeZone", "zoneName", "updatedAt", "epics"):
        if not status.get(key) and status.get(key) != []:
            errors.append(f"{key} is missing")
    if errors:
        return errors, warnings
    if not re.fullmatch(r"[a-z]{2,3}(-[A-Za-z0-9]{2,8})*", str(status["language"])):
        errors.append("language must be a tag like en or pt-BR")
    try:
        zoneinfo.ZoneInfo(status["timeZone"])
    except (zoneinfo.ZoneInfoNotFoundError, ValueError, TypeError, OSError):
        errors.append("timeZone must be a name like Europe/Lisbon")
    for key in ("hoursLeft", "updateEveryHours"):
        if status.get(key) is not None and not is_number(status[key]):
            errors.append(f"{key} must be a number or null")
    for source in rows(status.get("repositories") or [], "repositories", "name"):
        if not re.fullmatch(r"[\w.-]+/[\w.-]+", source["name"]):
            errors.append(f"repositories: {source['name']} must be owner/repo")
    rows(status.get("fromYou") or [], "fromYou", "text")
    rows(status.get("news") or [], "news", "text")
    epics = rows(status["epics"], "epics", "name")
    if errors:
        return errors, warnings
    try:
        age = (now - when(status["updatedAt"])).total_seconds() / 60
        if not -5 <= age <= 60:
            errors.append(f"updatedAt is {age:.0f} min away from now")
    except (ValueError, TypeError, AttributeError):
        errors.append("updatedAt must be UTC like 2030-01-31T14:00:00Z")
    ids = [e.get("id") for e in epics]
    for epic in epics:
        name = epic["name"]
        if not re.fullmatch(r"[a-z][a-z0-9-]*", str(epic.get("id"))) or ids.count(epic["id"]) > 1:
            errors.append(f"{name}: id must be unique, lowercase letters, digits, and dashes")
        if epic.get("state") not in ("running", "waiting", "done"):
            errors.append(f"{name}: state must be running, waiting, or done")
        if epic.get("state") == "done":
            continue
        if epic.get("spent") is not None and not is_number(epic["spent"]):
            errors.append(f"{name}: spent must be a number or null")
        # An epic with a scope has an estimate for a part only, so it says nothing about the finish.
        if interval(epic.get("left"), name) and not epic.get("scope") and status.get("hoursLeft") is not None and epic["left"][1] > status["hoursLeft"]:
            errors.append(f"{name}: hoursLeft is less than this epic's upper bound")
        if epic.get("after") and epic["after"] not in ids:
            errors.append(f"{name}: after must be the id of another epic")
        try:
            when(epic["sourceAt"])
        except (KeyError, ValueError, TypeError, AttributeError):
            errors.append(f"{name}: sourceAt must say when its lead last updated the numbers (UTC)")
        running = 0
        for step in rows(epic.get("steps") or [], f"{name}: steps", "name"):
            where = f"{name} / {step['name']}"
            if step.get("state") not in ("done", "now", "next"):
                errors.append(f"{where}: state must be done, now, or next")
            interval(step.get("left"), where)
            if step.get("spent") is not None and not is_number(step["spent"]):
                errors.append(f"{where}: spent must be a number or null")
            if not (is_counter(step.get("rounds")) and is_counter(step.get("blockers"))):
                errors.append(f"{where}: rounds and blockers must be a whole number, \"12+\", or null")
            running += step.get("state") == "now"
        if not epic.get("steps"):
            errors.append(f"{name}: steps are missing")
        counters = {"agents": epic.get("agents"), **(epic.get("counters") or {})}
        errors += [f"{name}: counter {key} is missing (null when unknown)" for key in COUNTERS if key not in counters]
        for key, value in counters.items():
            if not is_counter(value):
                errors.append(f"{name}: {key} must be a whole number, \"12+\", or null")
        if isinstance(epic.get("agents"), int) and epic["agents"] != running:
            warnings.append(f"{name}: {epic['agents']} agents but {running} running steps (right only when agents share a step)")
    return errors, warnings


def strings(folder, language):
    texts, warnings = load(KIT / "strings.en.json"), []
    local = folder / "strings.local.json"
    if local.exists():
        own = load(local)
        missing = [key for key in texts if key not in own]
        if missing:
            warnings.append(f"strings.local.json has no {', '.join(missing)}: shown in English")
        extra = [key for key in own if key not in texts]
        if extra:
            warnings.append(f"strings.local.json has keys the page does not use: {', '.join(extra)}")
        for key, value in own.items():
            if isinstance(value, dict) and "other" not in value:
                sys.exit(f"strings.local.json: {key} needs the plural form \"other\"")
        texts |= {key: value for key, value in own.items() if key in texts}
    elif not language.startswith("en"):
        warnings.append(f"language is {language} but there is no strings.local.json: the page is in English")
    return texts, warnings


def gh(path):
    run = subprocess.run(["gh", "api", "-X", "GET", path], capture_output=True, text=True)
    if run.returncode:
        raise GitHubError(f"gh api {path}: {run.stderr.strip()[:300]}")
    return json.loads(run.stdout)


def pages(path, pick=lambda page: page):
    number = 1
    while True:
        part = pick(gh(f"{path}{'&' if '?' in path else '?'}per_page=100&page={number}"))
        yield from part
        if len(part) < 100:
            return
        number += 1


def identity(repo, commit):
    """A rebased or cherry-picked commit is the same work: its author date and first line stay."""
    return repo, when(commit["commit"]["author"]["date"]), commit["commit"]["message"].split("\n")[0]


def from_github(status, start, now):
    """Commits and merged PRs by hour since `start`, commits that wait for a merge, decisions to review."""
    integration = status.get("integrationBranches") or ["develop", "main"]
    log_path = status.get("decisionsLog") or "docs/decisions.md"
    commits, merged, landed, waiting, review, target = set(), Counter(), set(), set(), [], None
    for source in status.get("repositories") or []:
        repo, found, pulls = source["name"], [], []
        branches = [b["name"] for b in pages(f"repos/{repo}/branches")]
        base = next((b for b in integration if b in branches), None)
        if not base:
            raise GitHubError(f"{repo} has none of the branches {', '.join(integration)}: set integrationBranches")
        target = target or base
        for pull in pages(f"repos/{repo}/pulls?state=all&sort=updated&direction=desc"):
            if when(pull["updated_at"]) < start:
                break
            if pull["head"]["ref"] in integration:  # a release or a sync of whole branches, not a task
                continue
            part = list(pages(f"repos/{repo}/pulls/{pull['number']}/commits"))
            found += part
            if pull["merged_at"]:
                pulls.append((pull, part))
                if pull["base"]["ref"] in integration and when(pull["merged_at"]) >= start:
                    merged[floor(when(pull["merged_at"]))] += 1
        for branch in branches:
            if branch in integration:
                continue
            try:
                part = list(pages(f"repos/{repo}/compare/{base}...{urllib.parse.quote(branch, safe='')}", lambda page: page["commits"]))
            except GitHubError as error:
                if "HTTP 404" not in str(error):
                    raise
                continue  # no common history with the base (a pages branch), or deleted meanwhile
            found += part
            if any(when(c["commit"]["author"]["date"]) >= now - REDO for c in part):  # an abandoned branch waits for nothing
                waiting |= {identity(repo, c) for c in part if len(c["parents"]) < 2}
        # A task squashed into a feature branch is there as one new commit: its work is counted by
        # the task's own commits, and what waits for the merge is the squashed one.
        single, squashed = {c["sha"] for c in found if len(c["parents"]) < 2}, set()
        for pull, part in pulls:
            sha = pull["merge_commit_sha"]
            if sha in single and sha not in {c["sha"] for c in part}:
                squashed.add(sha)
            if pull["base"]["ref"] in integration or sha in squashed:
                landed |= {identity(repo, c) for c in part}
        commits |= {identity(repo, c) for c in found if c["sha"] in single - squashed}
        try:
            log = base64.b64decode(gh(f"repos/{repo}/contents/{log_path}?ref={base}")["content"]).decode()
        except GitHubError as error:
            if "HTTP 404" not in str(error):
                raise
        else:
            rows = sum(line.startswith("|") and "for review" in line for line in log.splitlines())
            review.append({"label": source.get("label") or repo.split("/")[-1], "count": rows,
                           "url": f"https://github.com/{repo}/blob/{base}/{log_path}"})
    waiting = sorted(time for repo, time, line in waiting - landed)
    return {"commits": Counter(floor(time) for repo, time, line in commits if time >= start), "merged": merged, "branch": target, "review": review,
            "unmerged": {"commits": len(waiting), "oldest": stamp(waiting[0]) if waiting else None}}


def total(epics, get):
    """The same sum as on the page: "11+" when any number is a lower bound or unknown, None when all are unknown."""
    values = [get(e) for e in epics]
    known = [v for v in values if v is not None]
    if not epics:
        return 0
    if not known:
        return None
    n = sum(int(str(v).rstrip("+")) for v in known)
    return f"{n}+" if len(known) < len(values) or any(str(v).endswith("+") for v in known) else n


def activity(status, old, now):
    warnings, first = [], floor(now - KEEP)
    counted = [when(key) for key, row in old.get("hours", {}).items() if "commits" in row]
    start = max(first, min(max(counted), floor(now - REDO))) if counted else first  # also after a pause
    data = {key: old.get(key) for key in ("branch", "review", "unmerged")}
    found = None
    if status.get("repositories"):
        try:
            found = from_github(status, start, now)
            data = {key: found[key] for key in data}
        except (GitHubError, OSError) as error:
            warnings.append(f"no new numbers from GitHub, the charts keep the old ones: {error}")
    data["branch"] = data["branch"] or (status.get("integrationBranches") or ["develop"])[0]
    hours, time = {}, first
    while time <= now:
        row = dict(old.get("hours", {}).get(stamp(time), {}))
        if found and time >= start:
            row |= {"commits": found["commits"][time], "prs": found["merged"][time]}
        hours[stamp(time)] = row
        time += timedelta(hours=1)
    live = [e for e in status["epics"] if e["state"] != "done"]
    key = stamp(floor(min(when(status["updatedAt"]), now)))
    if key in hours:
        hours[key] |= {"at": status["updatedAt"],
                       "agents": total(live, lambda e: e.get("agents")),
                       "blockersOpen": total(live, lambda e: e["counters"]["blockersOpen"]),
                       "left": {e["id"]: e["left"][1] for e in live if e.get("left") and not e.get("scope")}}
    return {"updatedAt": stamp(now), **data, "hours": hours}, warnings


def main():
    if len(sys.argv) != 2:
        sys.exit("Usage: update.py <dashboard folder>")
    folder, now = pathlib.Path(sys.argv[1]), datetime.now(timezone.utc)
    status = load(folder / "status.json")
    errors, warnings = check(status, now)
    if errors:
        sys.exit("\n".join(errors))
    texts, more = strings(folder, status["language"])
    history = folder / "activity.json"
    data, most = activity(status, load(history) if history.exists() else {}, now)
    save(folder / "strings.json", texts)
    save(history, data)
    page = folder / "index.html"
    changed = not page.exists() or page.read_bytes() != (KIT / "index.html").read_bytes()
    if changed:
        shutil.copyfile(KIT / "index.html", page)
    for line in warnings + more + most:
        print("Warning:", line)
    print("OK. Publish status.json, activity.json, strings.json" + (", index.html (new version of the page)" if changed else ""))


if __name__ == "__main__":
    main()
