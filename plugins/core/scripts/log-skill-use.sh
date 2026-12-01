#!/bin/bash
# PreToolUse hook on Skill: append one line per skill load to a local log, so
# the maintainer can see which skills trigger and which never do
# (skill-usage-report.sh). Local only, ids only; never blocks the call.
command -v jq >/dev/null 2>&1 || exit 0
dir=${CLAUDE_PLUGIN_DATA:-$HOME/.claude/plugins/data/agent-kit}
mkdir -p "$dir" 2>/dev/null || exit 0
jq -c --arg ts "$(date -u +%Y-%m-%dT%H:%M:%SZ)" --arg project "$(basename "${CLAUDE_PROJECT_DIR:-$PWD}")" \
  '{ts: $ts, skill: (.tool_input.skill // ""), project: $project, agent: (.agent_type // "main")}' \
  >> "$dir/skill-usage.jsonl" 2>/dev/null
exit 0
