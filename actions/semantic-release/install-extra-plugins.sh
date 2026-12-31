#!/usr/bin/env bash
# Adds the packages in EXTRA_PLUGINS to the action's toolchain.
set -euo pipefail

# An optional @scope/, a package name, then an exact version. This also rejects
# npm flags, URLs, local paths, and ranges such as ^1.2.3 or latest.
readonly PINNED_PACKAGE='^(@[a-z0-9][a-z0-9._-]*/)?[a-z0-9][a-z0-9._-]*@[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$'

# Treat newlines as spaces so callers can use a multi-line YAML value.
read -ra plugins <<< "${EXTRA_PLUGINS//$'\n'/ }"

if [[ ${#plugins[@]} -eq 0 ]]; then
  echo "No extra plugins to install."
  exit 0
fi

for plugin in "${plugins[@]}"; do
  if [[ ! "$plugin" =~ $PINNED_PACKAGE ]]; then
    echo "::error::extra-plugins entries must look like name@1.2.3, got '${plugin}'"
    exit 1
  fi
done

cd "$GITHUB_ACTION_PATH"
npm install --no-save --ignore-scripts --no-audit --no-fund -- "${plugins[@]}"
