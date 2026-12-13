#!/usr/bin/env bash
# Run inside the container: what it was configured to have is really there.
set -euo pipefail
cd "$(dirname "$0")/.."

for tool in fd rg nvim gh psql pg_dump age shellcheck; do
  command -v "$tool" >/dev/null || { echo "Missing: $tool" >&2; exit 1; }
done

[ "$(ruby -e 'print RUBY_VERSION')" = "$(sed 's/^ruby-//' .ruby-version)" ] || { echo "Wrong Ruby" >&2; exit 1; }

bash .devcontainer/post-create.sh >/dev/null
bash .devcontainer/post-create.sh >/dev/null

# What VS Code leaves here when the host keeps its hooks in a folder of its own.
host_config="$(mktemp)"
git config --file "$host_config" core.hooksPath /nowhere
GIT_CONFIG_GLOBAL="$host_config" bin/check-private-words --install
rm "$host_config"

PGPASSWORD="$DATABASE_PASSWORD" psql -h "$DATABASE_HOST" -U "$DATABASE_USERNAME" -Atc "select 1" unpivotal_development >/dev/null

echo "tools present, prepared twice, database reachable"
