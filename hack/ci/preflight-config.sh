#!/usr/bin/env bash
# Verifies required CI configuration is present without printing any values.
# Usage: preflight-config.sh VAR [VAR...]
set -eu

missing=()
for name in "$@"; do
  if [ -z "${!name:-}" ]; then
    missing+=("$name")
  fi
done

if [ "${#missing[@]}" -gt 0 ]; then
  for name in "${missing[@]}"; do
    echo "::error title=Missing configuration::${name} is not set (repository owner must configure it; see docs/dependency-custody/configuration-requirements.md)"
  done
  exit 1
fi
echo "All required configuration present: $*"
