#!/usr/bin/env bats
# Tests the action's scripts with fake `semantic-release` and `npm` commands.

setup() {
  SCRIPTS="${BATS_TEST_DIRNAME}/../actions/semantic-release"
  CALLS="${BATS_TEST_TMPDIR}/calls"

  export CALLS
  export GITHUB_ACTION_PATH="${BATS_TEST_TMPDIR}/action"
  export GITHUB_EVENT_NAME=pull_request
  export GITHUB_REF=refs/pull/7/merge
  export GITHUB_REF_NAME=7/merge
  export GITHUB_HEAD_REF=feature/login
  export GITHUB_TOKEN=action-token
  export GH_TOKEN=other-token
  export FAKE_OUTPUT='Allowed to push to the Git repository'
  export FAKE_STATUS=0

  local bin="${GITHUB_ACTION_PATH}/node_modules/.bin"
  mkdir -p "$bin"

  cat > "${bin}/semantic-release" <<'FAKE'
#!/usr/bin/env bash
{
  echo "args=$*"
  echo "event=$GITHUB_EVENT_NAME"
  echo "ref=$GITHUB_REF"
  echo "branch=$(git branch --show-current)"
  echo "commit=$(git rev-parse HEAD)"
  echo "GITHUB_TOKEN=$GITHUB_TOKEN"
  echo "GH_TOKEN=${GH_TOKEN-unset}"
} > "$CALLS"
echo "$FAKE_OUTPUT"
exit "$FAKE_STATUS"
FAKE

  cat > "${bin}/npm" <<'FAKE'
#!/usr/bin/env bash
echo "npm $*" > "$CALLS"
FAKE

  chmod +x "${bin}/semantic-release" "${bin}/npm"
  PATH="${bin}:${PATH}"

  # Like a pull request checkout: a commit with no local branch.
  git init --quiet "${BATS_TEST_TMPDIR}/repo"
  cd "${BATS_TEST_TMPDIR}/repo" || return 1
  git -c user.name=test -c user.email=test@example.com \
    commit --quiet --allow-empty --message 'feat: test'
  git switch --quiet --detach
}

called_with() {
  grep -qxF -- "$1" "$CALLS"
}

@test "release: rejects dry-run values other than true and false" {
  for value in True yes 1 ''; do
    DRY_RUN="$value" run "${SCRIPTS}/release.sh"
    [ "$status" -eq 1 ]
    [[ "$output" == *"dry-run must be 'true' or 'false'"* ]]
    [ ! -e "$CALLS" ]
  done
}

@test "release: a real release keeps the original event and passes no options" {
  export GITHUB_EVENT_NAME=push GITHUB_REF=refs/heads/main
  DRY_RUN=false run "${SCRIPTS}/release.sh"
  [ "$status" -eq 0 ]
  called_with 'args='
  called_with 'event=push'
  called_with 'ref=refs/heads/main'
}

@test "release: uses only the token given to the action" {
  for value in true false; do
    DRY_RUN="$value" run "${SCRIPTS}/release.sh"
    [ "$status" -eq 0 ]
    called_with 'GITHUB_TOKEN=action-token'
    called_with 'GH_TOKEN=unset'
  done
}

@test "release: a dry run on a pull request uses the head branch" {
  DRY_RUN=true run "${SCRIPTS}/release.sh"
  [ "$status" -eq 0 ]
  called_with 'args=--dry-run --branches=feature/login'
  called_with 'event=push'
  called_with 'ref=refs/heads/feature/login'
}

@test "release: a dry run creates the head branch at the checked-out commit" {
  local commit
  commit="$(git rev-parse HEAD)"
  # An outdated local copy of the branch must be replaced.
  git branch feature/login "$(git -c user.name=test -c user.email=test@example.com commit-tree -m old 'HEAD^{tree}')"
  DRY_RUN=true run "${SCRIPTS}/release.sh"
  [ "$status" -eq 0 ]
  called_with 'branch=feature/login'
  called_with "commit=${commit}"
}

@test "release: a dry run outside a pull request uses the current branch" {
  export GITHUB_HEAD_REF='' GITHUB_REF_NAME=main
  DRY_RUN=true run "${SCRIPTS}/release.sh"
  [ "$status" -eq 0 ]
  called_with 'args=--dry-run --branches=main'
}

@test "release: a dry run fails if semantic-release stops early" {
  export FAKE_OUTPUT="a new version won't be published"
  DRY_RUN=true run "${SCRIPTS}/release.sh"
  [ "$status" -eq 1 ]
  [[ "$output" == *'stopped before checking the config'* ]]
}

@test "release: a dry run fails if semantic-release fails" {
  export FAKE_STATUS=3
  DRY_RUN=true run "${SCRIPTS}/release.sh"
  [ "$status" -eq 3 ]
}

@test "extra plugins: installs pinned packages without running their scripts" {
  EXTRA_PLUGINS=$'one@1.2.3\n@scope/two@2.0.0-beta.1' run "${SCRIPTS}/install-extra-plugins.sh"
  [ "$status" -eq 0 ]
  called_with 'npm install --no-save --ignore-scripts --no-audit --no-fund -- one@1.2.3 @scope/two@2.0.0-beta.1'
}

@test "extra plugins: rejects anything that is not an exact version" {
  for value in one one@latest one@^1.2.3 one@1 --global ./local https://example.com/x.tgz 'ok@1.0.0 one'; do
    EXTRA_PLUGINS="$value" run "${SCRIPTS}/install-extra-plugins.sh"
    [ "$status" -eq 1 ]
    [[ "$output" == *'must look like name@1.2.3'* ]]
    [ ! -e "$CALLS" ]
  done
}

@test "extra plugins: does nothing when blank" {
  EXTRA_PLUGINS='  ' run "${SCRIPTS}/install-extra-plugins.sh"
  [ "$status" -eq 0 ]
  [ ! -e "$CALLS" ]
}
