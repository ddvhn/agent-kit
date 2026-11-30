#!/bin/bash
# PreToolUse hook of the careful skill: while it is on, refuse shell commands
# that destroy data, rewrite shared history, or touch deployed environments.
# Exit 2 blocks the call and tells Claude why; anything else lets it run.
# A repository adds its own patterns (for example its production project id)
# in .claude/careful-patterns: one extended regex per line, # for comments.
command -v jq >/dev/null 2>&1 || exit 0
input=$(cat)
cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty')
[ -n "$cmd" ] || exit 0

patterns=(
  '(^|[;&|[:space:]])rm[[:space:]]+(-[a-zA-Z]*r[a-zA-Z]*f|-[a-zA-Z]*f[a-zA-Z]*r|-r[[:space:]]+-f|-f[[:space:]]+-r|--recursive)'
  'git[[:space:]]+push([^;&|]*)([[:space:]](-f|--force|--force-with-lease|--delete|-d)([[:space:]=]|$)|[[:space:]]\+[^[:space:]]|[[:space:]]:[^[:space:]])'
  'git[[:space:]]+(reset[[:space:]]+--hard|clean[[:space:]]+-[a-zA-Z]*f|branch[[:space:]]+-D|checkout[[:space:]]+--[[:space:]]+\.|restore[[:space:]]+\.|stash[[:space:]]+(drop|clear)|filter-branch|filter-repo)'
  '(DROP|TRUNCATE)[[:space:]]+(TABLE|DATABASE|SCHEMA)|TRUNCATE[[:space:]]+[A-Za-z_]|DELETE[[:space:]]+FROM[[:space:]]+[A-Za-z_."]+[[:space:]]*(;|$|")'
  'kubectl[[:space:]]+(delete|drain|scale)|(terraform|tofu)[[:space:]]+(destroy|apply)|helm[[:space:]]+(uninstall|delete)'
  'firebase[[:space:]]+(deploy|firestore:delete|database:remove|functions:delete|hosting:disable|auth:import)'
  'gcloud[[:space:]].*[[:space:]](delete|deploy|reset)([[:space:]]|$)|gsutil[[:space:]]+(-m[[:space:]]+)?(rm|rb)|aws[[:space:]].*[[:space:]](delete-|rm[[:space:]]|rb[[:space:]]|terminate-)'
  'docker[[:space:]]+(system[[:space:]]+prune|volume[[:space:]]+(rm|prune)|compose[[:space:]]+down[^;&|]*-v)'
  'dropdb[[:space:]]|redis-cli[^;&|]*[[:space:]]FLUSH(ALL|DB)'
)
extra="${CLAUDE_PROJECT_DIR:-.}/.claude/careful-patterns"
if [ -f "$extra" ]; then
  while IFS= read -r line; do
    case $line in ''|'#'*) ;; *) patterns+=("$line") ;; esac
  done < "$extra"
fi

for p in "${patterns[@]}"; do
  if printf '%s' "$cmd" | grep -qiE -- "$p"; then
    echo "careful mode is on: this command matches a guarded pattern ($p) and was not run. Ask the user to run it themselves, or to end careful mode, if it is really intended." >&2
    exit 2
  fi
done
exit 0
