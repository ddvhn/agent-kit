#!/bin/bash
# Token usage from local Claude Code session logs (~/.claude/projects/**/*.jsonl,
# subagent transcripts included). Reads files only: spends no tokens.
# Shows tokens per model, project, main session vs subagents, the top
# sessions, and the tools whose results put the most text into context.
# Usage: token-usage-report.sh [days] [projects-dir]   (default 7, ~/.claude/projects)
set -uo pipefail
command -v python3 >/dev/null 2>&1 || { echo "token-usage-report needs python3."; exit 1; }
days=${1:-7}
dir=${2:-${CLAUDE_CONFIG_DIR:-$HOME/.claude}/projects}
[ -d "$dir" ] || { echo "No session logs at $dir."; exit 0; }
exec python3 -I - "$days" "$dir" <<'PY'
import collections, datetime, glob, json, os, sys

days, root = int(sys.argv[1]), sys.argv[2]
since = datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(days=days)
KINDS = ("input", "cache_write", "cache_read", "output")

def blank():
    return dict.fromkeys(KINDS, 0)

by_model = collections.defaultdict(blank)
by_project = collections.defaultdict(blank)
by_role = collections.defaultdict(blank)
by_session = collections.defaultdict(blank)
session_project = {}
tool_chars = collections.Counter()
tool_calls = collections.Counter()
seen = set()

def parse_ts(value):
    try:
        return datetime.datetime.fromisoformat(value.replace("Z", "+00:00"))
    except (AttributeError, ValueError):
        return None

for path in glob.glob(os.path.join(root, "**", "*.jsonl"), recursive=True):
    project = os.path.relpath(path, root).split(os.sep)[0]
    is_subagent_file = f"{os.sep}subagents{os.sep}" in path
    tool_names = {}
    try:
        handle = open(path, encoding="utf-8", errors="replace")
    except OSError:
        continue
    with handle:
        for line in handle:
            try:
                entry = json.loads(line)
            except ValueError:
                continue
            if not isinstance(entry, dict):
                continue
            ts = parse_ts(entry.get("timestamp"))
            if ts is None or ts < since:
                continue
            message = entry.get("message")
            if not isinstance(message, dict):
                continue
            content = message.get("content")
            if isinstance(content, list):
                for block in content:
                    if not isinstance(block, dict):
                        continue
                    if block.get("type") == "tool_use":
                        tool_names[block.get("id")] = block.get("name", "?")
                    elif block.get("type") == "tool_result":
                        name = tool_names.get(block.get("tool_use_id"), "?")
                        body = block.get("content")
                        size = len(body) if isinstance(body, str) else len(json.dumps(body or ""))
                        tool_chars[name] += size
                        tool_calls[name] += 1
            usage = message.get("usage")
            if entry.get("type") != "assistant" or not isinstance(usage, dict):
                continue
            # Streaming writes one line per content block with the same usage.
            key = (message.get("id"), entry.get("requestId"))
            if key in seen:
                continue
            seen.add(key)
            counts = {
                "input": usage.get("input_tokens") or 0,
                "cache_write": usage.get("cache_creation_input_tokens") or 0,
                "cache_read": usage.get("cache_read_input_tokens") or 0,
                "output": usage.get("output_tokens") or 0,
            }
            model = message.get("model") or "?"
            if model == "<synthetic>":
                continue
            role = "subagent" if is_subagent_file or entry.get("isSidechain") else "main"
            session = entry.get("sessionId") or os.path.basename(path)
            session_project[session] = project
            for table, name in ((by_model, model), (by_project, project), (by_role, role), (by_session, session)):
                for kind in KINDS:
                    table[name][kind] += counts[kind]

def total(row):
    return sum(row.values())

def fmt(n):
    for unit, size in (("B", 1e9), ("M", 1e6), ("k", 1e3)):
        if n >= size:
            return f"{n / size:.1f}{unit}"
    return str(n)

def table(title, rows, limit=None):
    items = sorted(rows.items(), key=lambda kv: total(kv[1]), reverse=True)[:limit]
    if not items:
        return
    print(title)
    print(f"  {'':40} {'total':>8} {'input':>8} {'c.write':>8} {'c.read':>8} {'output':>8}")
    for name, row in items:
        print(f"  {name[:40]:40} {fmt(total(row)):>8} " + " ".join(f"{fmt(row[k]):>8}" for k in KINDS))
    print()

if not by_model:
    print(f"No assistant messages in the last {days} days under {root}.")
    sys.exit(0)
print(f"Token usage, last {days} days ({root})\n")
table("By model:", by_model)
table("Main session vs subagents:", by_role)
table("By project:", by_project, 15)
table("Top sessions:", {f"{s[:8]} {session_project[s]}": r for s, r in by_session.items()}, 10)
if tool_chars:
    print("Tool results by size (text put into context; big ones are the first place to cut):")
    for name, chars in tool_chars.most_common(12):
        print(f"  {name[:40]:40} {fmt(chars):>8} chars in {tool_calls[name]} calls, avg {fmt(chars // tool_calls[name])}")
PY
