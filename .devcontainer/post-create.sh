#!/usr/bin/env bash
# Runs again on every rebuild: everything here must be idempotent.
set -euo pipefail
cd "$(dirname "$0")/.."

# The bind mount is owned by a host UID, so git refuses the repo as dubious ownership.
grep -qxF "$PWD" <<<"$(git config --global --get-all safe.directory || true)" \
  || git config --global --add safe.directory "$PWD"

# The first container is opened before the app exists.
[ -f bin/setup ] || exit 0
bin/setup --skip-server
