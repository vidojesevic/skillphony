#!/bin/bash
# PreToolUse hook for Bash, Read, Edit, Write, and Grep.
# Agents do not commit, push, or open PRs, do not run the commands the
# repository blocks, and do not touch its protected files. The user does.
# Per-repository rules: .claude/skillphony.json (blocked, protected_files, allowed_files).

INPUT=$(cat)
set -f
ROOT="${CLAUDE_PROJECT_DIR:-$PWD}"
CONFIG="$ROOT/.claude/skillphony.json"

BLOCKED=(
  "git commit"
  "git push"
  "gh pr create"
  "gh pr merge"
  "git reset --hard"
  "git clean -f"
  "git branch -D"
)
PROTECTED=()
ALLOWED=()
if [ -f "$CONFIG" ]; then
  mapfile -t -O "${#BLOCKED[@]}" BLOCKED < <(jq -r '.blocked[]?' "$CONFIG")
  mapfile -t PROTECTED < <(jq -r '.protected_files[]?' "$CONFIG")
  mapfile -t ALLOWED < <(jq -r '.allowed_files[]?' "$CONFIG")
fi

deny() {
  echo "BLOCKED: $1 is for the user. Stop, and give the user the exact command or change in a NEEDS USER block." >&2
  exit 2
}

# True when the path is a protected file. Globs match the name or the path from the repository root.
is_protected() {
  local path="${1#./}" name glob
  path="${path#"$ROOT"/}"
  name="${path##*/}"
  for glob in "${ALLOWED[@]}"; do
    [[ "$name" == $glob || "$path" == $glob ]] && return 1
  done
  for glob in "${PROTECTED[@]}"; do
    [[ "$name" == $glob || "$path" == $glob ]] && return 0
  done
  return 1
}

TOOL=$(jq -r '.tool_name' <<<"$INPUT")

if [ "$TOOL" != "Bash" ]; then
  FILE=$(jq -r '.tool_input.file_path // .tool_input.path // empty' <<<"$INPUT")
  [ -n "$FILE" ] && is_protected "$FILE" && deny "the file '$FILE'"
  exit 0
fi

COMMAND=$(jq -r '.tool_input.command' <<<"$INPUT")

# One line for each command in a pipeline or a list.
while IFS= read -r segment; do
  # Drop leading spaces and VAR=value prefixes.
  while [[ "$segment" =~ ^[[:space:]]+ || "$segment" =~ ^[A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]] ]]; do
    segment="${segment#"${BASH_REMATCH[0]}"}"
  done

  for pattern in "${BLOCKED[@]}"; do
    [[ "$segment" == "$pattern"* ]] && deny "'$pattern'"
  done

  # Text sent to another agent or to GitHub can name a protected file.
  [[ "$segment" == "herdr "* || "$segment" == "gh "* ]] && continue

  for word in $(tr '"'"'"'=<>`$(){}' ' ' <<<"$segment"); do
    is_protected "$word" && deny "the file '$word'"
  done
done < <(sed 's/[;&|(]/\n/g' <<<"$COMMAND")

exit 0
