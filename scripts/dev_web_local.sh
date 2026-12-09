#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
if ! command -v flutter >/dev/null 2>&1; then
  for flutter_root in "${FLUTTER_ROOT:-}" "${FLUTTER_HOME:-}" "$HOME/dev/flutter" "$HOME/flutter"; do
    if [[ -n "$flutter_root" && -x "$flutter_root/bin/flutter" ]]; then
      export PATH="$flutter_root/bin:$PATH"
      break
    fi
  done
fi
exec python3 scripts/dev_web_local.py "$@"
