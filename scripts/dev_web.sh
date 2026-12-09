#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Desktop IDEs may inherit a smaller PATH than an interactive terminal.
if ! command -v flutter >/dev/null 2>&1; then
  for flutter_root in "${FLUTTER_ROOT:-}" "${FLUTTER_HOME:-}" "$HOME/dev/flutter" "$HOME/flutter"; do
    if [[ -n "$flutter_root" && -x "$flutter_root/bin/flutter" ]]; then
      export PATH="$flutter_root/bin:$PATH"
      break
    fi
  done
fi
for tool in flutter python3; do
  command -v "$tool" >/dev/null 2>&1 || {
    echo "[DEV WEB] Ferramenta ausente no PATH: $tool" >&2
    exit 1
  }
done
export SIXAPP_PUBLIC_API_BASE_URL="${SIXAPP_PUBLIC_API_BASE_URL:-${API_BASE_URL:-http://localhost:8082}}"

# Preserve the normal browser profile/tab for the standard IDE launch.
# Opt into Flutter's separate debug browser with SIXAPP_WEB_MODE=debug.
MODE="${SIXAPP_WEB_MODE:-preview}"
case "$MODE" in
  debug)
    exec bash scripts/dev_web_hot_reload.sh "$@"
    ;;
  preview) ;;
  *)
    echo "[DEV WEB] SIXAPP_WEB_MODE invalido: $MODE. Use debug ou preview." >&2
    exit 1
    ;;
esac

# Local preview favors compilation speed; production builds keep their default O4.
export SIXAPP_WEB_OPTIMIZATION="${SIXAPP_WEB_OPTIMIZATION:-1}"

# Local preview reuses a verified release build when its inputs are unchanged.
# SIXAPP_FORCE_WEB_BUILD=1 rebuilds; SIXAPP_REFRESH_DEPS=1 resolves online.
export SIXAPP_REUSE_WEB_BUILD="${SIXAPP_REUSE_WEB_BUILD:-1}"
bash scripts/build_web_with_public_home.sh
exec python3 scripts/dev_web_production_server.py --open-login --port "${SIXAPP_WEB_PORT:-39441}" "$@"
