#!/bin/bash
# PreToolUse hook of the careful skill: while it is on, refuse shell commands
# that destroy data, rewrite shared history, or touch deployed environments.
# Exit 2 blocks the call and tells Claude why; exit 0 lets it run.
# A repository adds its own patterns (for example its production project id)
# in .claude/careful-patterns: one extended regex per line, # for comments.
# Patterns match the whole command text, quoted parts included: a commit
# message that mentions "rm -rf" is refused too (rephrase it). Fail closed:
# when the command cannot be read, it is refused.
input=$(cat)
if command -v jq >/dev/null 2>&1; then
  cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null) || {
    echo "careful mode could not read this command, so it was not run." >&2; exit 2; }
elif command -v python3 >/dev/null 2>&1; then
  cmd=$(printf '%s' "$input" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("tool_input",{}).get("command",""))' 2>/dev/null) || {
    echo "careful mode could not read this command, so it was not run." >&2; exit 2; }
else
  echo "careful mode needs jq or python3 to read commands; install one, or end careful mode." >&2
  exit 2
fi
[ -n "$cmd" ] || exit 0

s='[[:space:]]'
# git with optional global options before the subcommand (git -C dir, git -c k=v, git --git-dir=x)
git="(^|[^[:alnum:]_.-])git($s+(-C$s+[^[:space:]]+|-c$s+[^[:space:]]+|--(git-dir|work-tree|namespace|exec-path)$s+[^[:space:]]+|--[a-z-]+(=[^[:space:]]+)?))*$s+"
patterns=(
  "(^|[;&|(\`]|$s)rm$s+([^;&|]*$s)?(-[a-zA-Z]*[rR][a-zA-Z]*|--recursive)($s|$)"
  "${git}push[^;&|]*$s(-f|--force|--force-with-lease|--force-if-includes|--delete|-d|--mirror)([[:space:]=]|$)"
  "${git}push[^;&|]*$s(\+[^[:space:]]+|:[^[:space:]]+)"
  "${git}(reset$s+--hard|clean$s+-[a-zA-Z]*f|branch$s+(-D|--delete$s+--force)|checkout$s+(--$s+)?\.($s|$)|restore$s+(-W$s+|--worktree$s+)?\.($s|$)|stash$s+(drop|clear)|filter-branch|filter-repo|reflog$s+expire|update-ref$s+-d)"
  "find$s[^;&|]*$s-delete($s|$)"
  "gh$s+(repo|release)$s+delete|gh$s+api$s[^;&|]*-X$s*DELETE"
  "kubectl$s[^;&|]*(delete|drain)|kubectl$s+scale|(terraform|tofu)$s[^;&|]*(destroy|apply)|helm$s+(uninstall|delete)"
  "firebase(-tools)?$s[^;&|]*(deploy|firestore:delete|database:remove|functions:delete|hosting:disable|auth:import)"
  "gcloud$s[^;&|]*$s(delete|deploy|reset)($s|$)|gsutil$s+(-m$s+)?(rm|rb)$s|aws$s[^;&|]*$s(delete-[a-z-]+|rm|rb|terminate-[a-z-]+)($s|$)"
  "docker$s+(system$s+prune|volume$s+(rm|prune)|compose$s[^;&|]*down[^;&|]*$s(-v|--volumes))"
  "dropdb$s|supabase$s+db$s+reset|(^|$s)dd$s[^;&|]*of=/dev/"
)
# SQL is matched without regard to case
sql="(drop|truncate)$s+(table|database|schema)|truncate$s+[a-z_\"]|delete$s+from$s+[a-z_.\"]+$s*(;|$|\"|')|flush(all|db)"

extra="${CLAUDE_PROJECT_DIR:-.}/.claude/careful-patterns"
if [ -f "$extra" ]; then
  while IFS= read -r line || [ -n "$line" ]; do
    line=${line%$'\r'}
    case $line in ''|'#'*) ;; *) patterns+=("$line") ;; esac
  done < "$extra"
fi

refuse() {
  echo "careful mode is on: this command matches a guarded pattern ($1) and was not run. Do not retry it in another form; ask the user to run it, or to end careful mode, if it is really intended." >&2
  exit 2
}
for p in "${patterns[@]}"; do
  printf '%s' "$cmd" | grep -qE -- "$p"
  case $? in
    0) refuse "$p" ;;
    1) ;;
    *) echo "careful mode: the pattern '$p' is not a valid extended regex; fix .claude/careful-patterns. The command was not run." >&2; exit 2 ;;
  esac
done
printf '%s' "$cmd" | grep -qiE -- "$sql" && refuse "SQL drop/truncate/unbounded delete"
exit 0
