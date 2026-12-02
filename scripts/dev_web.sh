#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
export SIXAPP_PUBLIC_API_BASE_URL="${SIXAPP_PUBLIC_API_BASE_URL:-${API_BASE_URL:-http://localhost:8082}}"

bash scripts/build_web_with_public_home.sh
exec python3 scripts/dev_web_production_server.py --open-login --port "${SIXAPP_WEB_PORT:-39441}" "$@"
