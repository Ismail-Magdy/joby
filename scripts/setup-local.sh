#!/usr/bin/env bash
# One-time local setup: installs packages, writes the untracked settings files
# with fresh random secrets (never printed), and prepares the local database.
# Safe to run again: existing secrets and data are kept.
# Usage: bash scripts/setup-local.sh you@example.com "Your Name"
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
email="${1:?Usage: bash scripts/setup-local.sh you@example.com \"Your Name\"}"
name="${2:?Give your name as the second argument}"

# macOS metadata files on external drives break npm tooling.
find "$root/apps" "$root/packages" -name '._*' -type f -delete 2>/dev/null || true

# value FILE KEY: the value of KEY, or nothing.
value() { [ -f "$1" ] && sed -n "s/^$2=//p" "$1" | head -1 || true; }
# set_value FILE KEY VALUE: replaces or appends one line.
set_value() {
  local tmp; tmp="$(mktemp)"
  { grep -v "^$2=" "$1" || true; printf '%s=%s\n' "$2" "$3"; } > "$tmp"
  cat "$tmp" > "$1"; rm -f "$tmp"
}

api="$root/apps/api/.dev.vars"
[ -f "$api" ] || cp "$root/apps/api/.dev.vars.example" "$api"
for key in WEB_API_SECRET INGEST_SECRET; do
  current="$(value "$api" "$key")"
  [ "${#current}" -ge 32 ] || set_value "$api" "$key" "$(openssl rand -hex 32)"
done

web="$root/apps/web/.env.local"
[ -f "$web" ] || cp "$root/apps/web/.env.example" "$web"
set_value "$web" API_URL "http://localhost:8787"
set_value "$web" WEB_API_SECRET "$(value "$api" WEB_API_SECRET)"

collector="$root/apps/collector/.env"
[ -f "$collector" ] || cp "$root/apps/collector/.env.example" "$collector"
set_value "$collector" INGEST_SECRET "$(value "$api" INGEST_SECRET)"

admin="$root/apps/admin/env/local.json"
if [ -f "$admin" ] && ! grep -q '"API_URL"' "$admin"; then mv "$admin" "$admin.old"; fi
[ -f "$admin" ] || cp "$root/apps/admin/env/example.json" "$admin"

for app in api web collector; do (cd "$root/apps/$app" && npm ci); done
(cd "$root/apps/api" && npm run db:migrate && npm run admin:add -- "$email" "$name")

echo
echo "Ready. Optional sample jobs: (cd apps/api && npm run db:seed)"
echo "Then see docs/development/LOCAL_SETUP.md to start the three apps."
