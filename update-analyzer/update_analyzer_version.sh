#!/usr/bin/env bash
set -euo pipefail

: "${BUILD_GRADLE_FILE:?BUILD_GRADLE_FILE is required}"
: "${RELEASE_VERSION:?RELEASE_VERSION is required}"

artifact_suffix=''
if [[ -n "${PLUGIN_ARTIFACTS:-}" ]]; then
  IFS=',' read -ra plugins <<< "$PLUGIN_ARTIFACTS"
else
  plugins=("${PLUGIN_NAME:?PLUGIN_NAME is required when PLUGIN_ARTIFACTS is empty}")
  artifact_suffix='(-[[:alnum:]_.-]+)?'
fi

updates=()
for plugin in "${plugins[@]}"; do
  plugin=$(printf '%s\n' "$plugin" | xargs)
  [[ -n "$plugin" ]] || continue
  artifact_name=${plugin//./[.]}
  coordinate="(:sonar-${artifact_name}${artifact_suffix}-plugin(-zip)?:)[0-9][0-9.]*"
  if ! grep -Eq -- "$coordinate" "$BUILD_GRADLE_FILE"; then
    echo "::error::No plugin coordinate found for '$plugin' in $BUILD_GRADLE_FILE."
    exit 1
  fi
  updates+=(-e "s/$coordinate/\1$RELEASE_VERSION/g")
done

if [[ ${#updates[@]} -eq 0 ]]; then
  echo '::error::No plugin artifacts were specified.'
  exit 1
fi

sed -E -i "${updates[@]}" -- "$BUILD_GRADLE_FILE"
