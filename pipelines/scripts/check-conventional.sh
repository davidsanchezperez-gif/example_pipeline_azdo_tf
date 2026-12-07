#!/usr/bin/env bash
# Validate that each non-empty line read from stdin follows Conventional Commits.
# Usage: printf '%s\n' "feat: x" | check-conventional.sh
set -euo pipefail

pattern='^(feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert)(\([a-z0-9._/-]+\))?!?: .{1,90}$'
failed=0

while IFS= read -r line; do
  [ -z "$line" ] && continue
  if [[ ! "$line" =~ $pattern ]]; then
    echo "##vso[task.logissue type=error]Not Conventional Commits: \"$line\""
    failed=1
  fi
done

if [ "$failed" -ne 0 ]; then
  cat >&2 <<'MSG'

Expected: <type>(<optional scope>)[!]: <description>
  types: feat fix docs style refactor perf test build ci chore revert
  e.g.:  feat(storage): add lifecycle policy
         fix: correct tag name
         feat!: rename variable (breaking change)
MSG
  exit 1
fi
echo "Conventional Commits check passed."
