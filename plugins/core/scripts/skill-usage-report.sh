#!/bin/bash
# Summarize the skill-usage log written by log-skill-use.sh: loads per skill,
# and the kit skills that were never loaded in the period.
# Usage: skill-usage-report.sh [days]   (default 30)
set -uo pipefail
command -v jq >/dev/null 2>&1 || { echo "skill-usage-report needs jq."; exit 1; }
days=${1:-30}
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
logs=()
for f in "$HOME"/.claude/plugins/data/*/skill-usage.jsonl ${CLAUDE_PLUGIN_DATA:+"$CLAUDE_PLUGIN_DATA/skill-usage.jsonl"}; do
  [ -f "$f" ] && logs+=("$f")
done
[ ${#logs[@]} -gt 0 ] || { echo "No skill-usage.jsonl found yet."; exit 0; }
since=$(date -u -d "-$days days" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -v-"$days"d +%Y-%m-%dT%H:%M:%SZ)
used=$(cat "${logs[@]}" | sort -u | jq -r --arg s "$since" 'select(.ts >= $s) | .skill | sub("^[a-z-]+:"; "")')
echo "Skill loads in the last $days days:"
printf '%s\n' "$used" | grep -v '^$' | sort | uniq -c | sort -rn
echo
echo "Kit skills never loaded in that period:"
for f in "$root"/*/skills/*/SKILL.md; do
  name=$(basename "$(dirname "$f")")
  printf '%s\n' "$used" | grep -qx "$name" || echo "  $(basename "$(dirname "$(dirname "$(dirname "$f")")")"):$name"
done
