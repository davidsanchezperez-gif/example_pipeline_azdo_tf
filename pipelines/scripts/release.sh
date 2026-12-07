#!/usr/bin/env bash
# Automated versioning for Azure Repos using git-cliff (Conventional Commits). Runs on every push to main.
#   1. TAG: if a release PR ("chore(release): vX.Y.Z") was merged since the last tag, tag that commit
#      and produce release notes.
#   2. RELEASE PR: compute the next version from unreleased commits; if there is anything releasable,
#      (re)build branch release/next with CHANGELOG.md + version.txt and open/update the PR to main.
#
# Env (set by the pipeline): SYSTEM_ACCESSTOKEN, SYSTEM_COLLECTIONURI, SYSTEM_TEAMPROJECT, BUILD_REPOSITORY_ID.
# RELEASE_DRY_RUN=1 skips every push and API call (for local testing).
set -euo pipefail

TARGET_BRANCH="${TARGET_BRANCH:-main}"
RELEASE_BRANCH="${RELEASE_BRANCH:-release/next}"
DRY_RUN="${RELEASE_DRY_RUN:-0}"
NOTES_DIR="${BUILD_ARTIFACTSTAGINGDIRECTORY:-.}"
release_re='chore\(release\): (v[0-9]+\.[0-9]+\.[0-9]+)'

auth_git() { git -c "http.extraheader=AUTHORIZATION: bearer ${SYSTEM_ACCESSTOKEN:?}" "$@"; }
repo_api() { echo "${SYSTEM_COLLECTIONURI:?}${SYSTEM_TEAMPROJECT:?}/_apis/git/repositories/${BUILD_REPOSITORY_ID:?}$1"; }
api() { # api <method> <path> [json-body]
  curl -sS --fail-with-body -X "$1" -H "Authorization: Bearer ${SYSTEM_ACCESSTOKEN:?}" \
    -H "Content-Type: application/json" ${3:+--data "$3"} "$(repo_api "$2")"
}

latest_tag() { git describe --tags --abbrev=0 --match 'v[0-9]*' 2>/dev/null || true; }

# ---------- 1. TAG ----------
last="$(latest_tag)"
range="${last:+$last..}HEAD"
while IFS=$'\t' read -r sha subject; do
  [ -z "$sha" ] && continue
  if [[ "$subject" =~ $release_re ]]; then
    version="${BASH_REMATCH[1]}"
    if git rev-parse -q --verify "refs/tags/$version" >/dev/null; then
      echo "Tag $version already exists, skipping."
    else
      echo "Tagging ${sha:0:8} as $version"
      git config user.name "Azure Pipelines"; git config user.email "azure-pipelines@noreply"
      git tag -a "$version" "$sha" -m "Release $version"
      [ "$DRY_RUN" = 1 ] || auth_git push origin "refs/tags/$version"
      git cliff --latest --strip header --output "$NOTES_DIR/release-notes.md"
      echo "##vso[build.updatebuildnumber]$version"
      [ "$DRY_RUN" = 1 ] || echo "##vso[task.uploadsummary]$NOTES_DIR/release-notes.md"
    fi
    break # newest release commit only
  fi
done < <(git log --format='%H%x09%s' "$range")

# ---------- 2. RELEASE PR ----------
last="$(latest_tag)"
next="$(git cliff --bumped-version)"
if [ -n "$last" ] && [ "$next" = "$last" ]; then
  echo "No version bump needed (still $last). Nothing to release."; exit 0
fi
notes="$(git cliff --unreleased --tag "$next" --strip header)"
# Only feat / fix / perf / revert / breaking changes trigger a release. docs, refactor, build and ci
# still appear in the changelog, but only once a releasable change ships.
if ! grep -qE '^### (Features|Bug Fixes|Performance|Reverts)$|\(BREAKING\)' <<<"$notes"; then
  echo "Unreleased commits are not releasable (need feat, fix, perf, revert or a breaking change). Nothing to release."; exit 0
fi
echo "Next version: $next (last: ${last:-none})"

git config user.name "Azure Pipelines"; git config user.email "azure-pipelines@noreply"
git checkout -q -B "$RELEASE_BRANCH"
git cliff --tag "$next" --output CHANGELOG.md
printf '%s\n' "${next#v}" > version.txt
git add CHANGELOG.md version.txt
git commit -q -m "chore(release): $next"

if [ "$DRY_RUN" = 1 ]; then
  echo "[dry-run] would force-push $RELEASE_BRANCH and open/update PR 'chore(release): $next'"; echo "$notes"; exit 0
fi

# release/next is an automation-owned branch rebuilt from main on every run, hence the force push.
auth_git push --force origin "HEAD:refs/heads/$RELEASE_BRANCH"

title="chore(release): $next"
body="$(jq -n --arg t "$title" --arg d "$(printf '%s' "$notes" | head -c 3900)" \
  --arg s "refs/heads/$RELEASE_BRANCH" --arg g "refs/heads/$TARGET_BRANCH" \
  '{title:$t, description:$d, sourceRefName:$s, targetRefName:$g}')"
existing="$(api GET "/pullrequests?searchCriteria.status=active&searchCriteria.sourceRefName=refs/heads/$RELEASE_BRANCH&searchCriteria.targetRefName=refs/heads/$TARGET_BRANCH&api-version=7.1" | jq -r '.value[0].pullRequestId // empty')"
if [ -z "$existing" ]; then
  api POST "/pullrequests?api-version=7.1" "$body" | jq -r '"Created release PR #\(.pullRequestId)"'
else
  api PATCH "/pullrequests/$existing?api-version=7.1" "$(jq -n --arg t "$title" --arg d "$(printf '%s' "$notes" | head -c 3900)" '{title:$t, description:$d}')" >/dev/null
  echo "Updated release PR #$existing"
fi
