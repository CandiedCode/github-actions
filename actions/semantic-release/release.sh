#!/usr/bin/env bash
# Runs semantic-release in the current directory, using the action's toolchain.
set -euo pipefail

readonly SEMANTIC_RELEASE="${GITHUB_ACTION_PATH}/node_modules/.bin/semantic-release"

# The last message semantic-release logs before it runs any plugin checks.
readonly CHECKS_STARTED='Allowed to push to the Git repository'

# Be strict: a typo such as `True` must not turn a dry run into a real release.
if [[ "$DRY_RUN" != "true" && "$DRY_RUN" != "false" ]]; then
  echo "::error::dry-run must be 'true' or 'false', got '${DRY_RUN}'"
  exit 1
fi

# semantic-release also reads GH_TOKEN. Use only the token given to the action.
unset GH_TOKEN

if [[ "$DRY_RUN" == "false" ]]; then
  exec "$SEMANTIC_RELEASE"
fi

# semantic-release does nothing on pull request events or on branches missing
# from the config. For the dry run, present this as a push to an allowed branch.
branch="${GITHUB_HEAD_REF:-$GITHUB_REF_NAME}"
export GITHUB_EVENT_NAME=push
export GITHUB_REF="refs/heads/${branch}"

# Pull requests are checked out as a merge commit with no local branch. Create
# one, or semantic-release misses tags added to the base branch since the pull
# request was opened and previews the wrong version.
git switch --quiet --force-create "$branch"

log="$(mktemp)"
trap 'rm -f "$log"' EXIT

"$SEMANTIC_RELEASE" --dry-run --branches="$branch" 2>&1 | tee "$log"

# semantic-release exits 0 even when it stops early, so success alone does not
# prove that the config was checked.
if ! grep -qF "$CHECKS_STARTED" "$log"; then
  echo "::error::semantic-release stopped before checking the config. See the reason in the log above."
  exit 1
fi
