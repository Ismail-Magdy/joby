#!/usr/bin/env bash
# Usage: scripts/verify.sh [mobile|design|api|collector|web|admin|all]
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
read -r -a flutter <<<"${FLUTTER:-flutter}"
target="${1:-all}"

# The last line always states the result, even when the output is piped to a file.
report() {
  local status=$?
  if [[ $status -eq 0 ]]; then
    echo "VERIFY PASSED: $target"
  else
    echo "VERIFY FAILED: $target (exit $status)"
  fi
}
trap report EXIT

step() { echo; echo "==> $*"; }
run() { step "$*"; "$@"; }

mobile() {
  clean_appledouble
  local dir="$root/apps/mobile"
  cd "$dir"
  step "mobile app directory: $dir"
  [[ -f .env ]] || { echo "Missing $dir/.env (see docs/development/ENVIRONMENT_VARIABLES.md)"; exit 1; }
  run "${flutter[@]}" --version
  run "${flutter[@]}" pub get
  # Report existing infos and warnings without failing; errors still fail.
  run "${flutter[@]}" analyze --no-fatal-infos --no-fatal-warnings
  if compgen -G "test/*_test.dart" >/dev/null; then
    run "${flutter[@]}" test
  else
    step "mobile tests skipped: the app has no test files"
  fi
  run "${flutter[@]}" build apk --debug
  # Release turns on code shrinking, which reads proguard-rules.pro.
  run "${flutter[@]}" build apk --release
  if [[ "$(uname)" == "Darwin" ]]; then
    run "${flutter[@]}" build ios --debug --no-codesign
  else
    step "iOS build skipped: it needs macOS"
  fi
}

# External drives can add binary "._*" macOS metadata files that break Flutter
# and TypeScript tooling. Remove them from the application folders before building.
clean_appledouble() {
  find "$root/apps" "$root/packages" -name '._*' -type f -delete 2>/dev/null || true
}

design() {
  cd "$root"
  node packages/design_tokens/generate.mjs --check
}

flutter_design_system() {
  cd "$root/packages/flutter_design_system"
  run "${flutter[@]}" pub get
  # Deprecation notices are reported without failing.
  run "${flutter[@]}" analyze --no-fatal-infos
}

admin() {
  clean_appledouble
  (design)
  (flutter_design_system)
  cd "$root/apps/admin"
  run "${flutter[@]}" pub get
  run "${flutter[@]}" analyze --no-fatal-infos
  run "${flutter[@]}" test
  # CanvasKit is bundled, so the page does not depend on a CDN.
  run "${flutter[@]}" build web --release --no-web-resources-cdn
}

# Every Node package: a clean install, then whatever checks it defines.
node_package() {
  clean_appledouble
  cd "$root/apps/$1"
  run npm ci
  run npm run typecheck
  run npm test
}

api() { node_package api; }

collector() { node_package collector; }

web() {
  clean_appledouble
  (design)
  cd "$root/apps/web"
  npm ci
  npm run lint
  npm run typecheck
  npm test
  npm run build
}

case "$target" in
  mobile) mobile ;;
  design) design ;;
  api) (api) ;;
  collector) (collector) ;;
  admin) admin ;;
  web) web ;;
  all) (mobile); (api); (collector); (web); (admin) ;;
  *) echo "Usage: $0 [mobile|design|api|collector|web|admin|all]"; exit 2 ;;
esac
