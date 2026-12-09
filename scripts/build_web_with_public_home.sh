#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cd "$ROOT_DIR"

source "$ROOT_DIR/scripts/lib/resolve_node.sh"
NODE_BIN="$(resolve_node)"
API_URL="$("$NODE_BIN" scripts/lib/resolve_public_api_base_url.mjs)"
export SIXAPP_PUBLIC_API_BASE_URL="$API_URL"

GOOGLE_WEB_CLIENT_ID="841074493827-srvp19o45fh2edon9gq1kgcr1nhrtk5u.apps.googleusercontent.com"
GOOGLE_WEB_CLIENT_ID_LEGACY="194419403668-manc56voom9d29bv0n7m4pilub8j864a.apps.googleusercontent.com"

echo "[LOG SIX] Building Flutter Web with public HTML home"
echo "[LOG SIX] Web API base URL: $API_URL"

# Resolve only when manifests/SDK change or cached packages are unavailable.
CACHE_DIR=".dart_tool/six_web_build"
mkdir -p "$CACHE_DIR"
# Serialize builds that write to the same output directory.
exec 9>"$CACHE_DIR/build.lock"
flock 9

DEPENDENCIES_KEY="$(python3 scripts/lib/web_build_fingerprint.py dependencies)"
if [[ "${SIXAPP_REFRESH_DEPS:-0}" == 1 ]] ||
   [[ "$(cat "$CACHE_DIR/dependencies" 2>/dev/null || true)" != "$DEPENDENCIES_KEY" ]] ||
   ! python3 scripts/lib/web_build_fingerprint.py packages-valid; then
  echo "[LOG SIX] Preparando dependencias (cache local primeiro)"
  if [[ "${SIXAPP_REFRESH_DEPS:-0}" == 1 ]]; then
    flutter pub get
  else
    flutter pub get --offline || flutter pub get
  fi
  python3 scripts/lib/web_build_fingerprint.py dependencies > "$CACHE_DIR/dependencies"
fi

SOURCE_KEY="$(python3 scripts/lib/web_build_fingerprint.py sources)"
OPTIMIZATION="${SIXAPP_WEB_OPTIMIZATION:-4}"
case "$OPTIMIZATION" in
  0|1|2|3|4) ;;
  *) echo "[ERRO SIX] SIXAPP_WEB_OPTIMIZATION deve estar entre 0 e 4." >&2; exit 1 ;;
esac
BUILD_KEY="$SOURCE_KEY:$API_URL:O$OPTIMIZATION"
echo "[LOG SIX] Otimizacao Web: O$OPTIMIZATION"
BUILD_COMMIT="$(git rev-parse HEAD)"
BUILD_DIRTY="$(git status --porcelain --untracked-files=no | wc -l)"
REUSED_BUILD=0
if [[ "${SIXAPP_REUSE_WEB_BUILD:-0}" == 1 && "${SIXAPP_FORCE_WEB_BUILD:-0}" != 1 &&
      -f build/web/flutter.html && -f build/web/main.dart.js &&
      "$(cat "$CACHE_DIR/sources" 2>/dev/null || true)" == "$BUILD_KEY" &&
      "$(cat "$CACHE_DIR/outputs" 2>/dev/null || true)" == "$(python3 scripts/lib/web_build_fingerprint.py outputs)" ]]; then
  echo "[LOG SIX] Reutilizando Flutter Web: codigo e configuracao sem alteracoes"
  REUSED_BUILD=1
  cp build/web/flutter.html build/web/index.html
else
  # Invalidate before compiling so failed/interrupted builds cannot be reused.
  rm -f "$CACHE_DIR/sources" "$CACHE_DIR/outputs" build/web/build-info.json
  flutter build web --release --optimization-level="$OPTIMIZATION" --no-pub --no-wasm-dry-run --dart-define="API_BASE_URL=$API_URL"
fi

grep -Fq 'name="sixapp-entrypoint" content="flutter-app"' build/web/index.html || {
  echo "[ERRO SIX] Flutter build nao gerou index.html com marker flutter-app" >&2
  exit 1
}

# A rota Flutter de compatibilidade ainda nasce do web/index.html. Garante que
# o client_id usado pelo GoogleSignIn seja o mesmo Web Client de producao usado
# pelo backend/Keycloak, mesmo enquanto o HTML fonte legado e limpo em etapa
# posterior.
sed -i "s/${GOOGLE_WEB_CLIENT_ID_LEGACY}/${GOOGLE_WEB_CLIENT_ID}/g" build/web/index.html
if grep -Fq "$GOOGLE_WEB_CLIENT_ID_LEGACY" build/web/index.html; then
  echo "[ERRO SIX] Flutter Web ainda contem Google Web Client ID legado" >&2
  exit 1
fi

grep -Fq "$GOOGLE_WEB_CLIENT_ID" build/web/index.html || {
  echo "[ERRO SIX] Flutter Web nao contem Google Web Client ID de producao" >&2
  exit 1
}

cp build/web/index.html build/web/flutter.html
cp web/public_home.html build/web/index.html
cp web/public_login.html build/web/login.html
cp web/public_register.html build/web/register.html
cp web/public_forgot_password.html build/web/forgot-password.html
cp web/public_onboarding.html build/web/onboarding.html
cp web/public_checkout.html build/web/checkout.html
cp web/public_agenda_link.html build/web/agenda-link.html
cp web/public_billing_return.html build/web/billing-return.html
"$NODE_BIN" scripts/generate_app_associations.mjs build/web/.well-known
cp web/public_catalog.html build/web/catalogo.html
cp web/public_collaborator_invite.html build/web/collaborator-invite.html
cp web/public_customer_signup.html build/web/customer-signup.html
cp web/public_privacy.html build/web/privacy.html
cp web/public_terms.html build/web/terms.html
rm -f build/web/public_home.html
rm -f build/web/public_login.html
rm -f build/web/public_register.html
rm -f build/web/public_forgot_password.html
rm -f build/web/public_onboarding.html
rm -f build/web/public_checkout.html
rm -f build/web/public_agenda_link.html
rm -f build/web/public_billing_return.html
rm -f build/web/public_catalog.html
rm -f build/web/public_collaborator_invite.html
rm -f build/web/public_customer_signup.html
rm -f build/web/public_privacy.html
rm -f build/web/public_terms.html

if [ -d web/site-assets ]; then
  rm -rf build/web/site-assets
  cp -R web/site-assets build/web/site-assets
fi

"$NODE_BIN" scripts/generate_public_web_config.mjs build/web/site-assets/js/public-config.js

if [ -f web/flutter_service_worker.js ]; then
  cp web/flutter_service_worker.js build/web/flutter_service_worker.js
fi

bash scripts/verify_web_strategy_a.sh
bash scripts/verify_public_legal_pages.sh
bash scripts/verify_public_google_auth.sh
"$NODE_BIN" --test scripts/tests/google_auth_core_test.mjs

echo "[LOG SIX] Public home: build/web/index.html"
echo "[LOG SIX] Public login: build/web/login.html"
echo "[LOG SIX] Public register: build/web/register.html"
echo "[LOG SIX] Public forgot password: build/web/forgot-password.html"
echo "[LOG SIX] Public onboarding: build/web/onboarding.html"
echo "[LOG SIX] Public checkout: build/web/checkout.html"
echo "[LOG SIX] Public catalog: build/web/catalogo.html"
echo "[LOG SIX] Public collaborator invitation: build/web/collaborator-invite.html"
echo "[LOG SIX] Public customer signup: build/web/customer-signup.html"
echo "[LOG SIX] Public privacy policy: build/web/privacy.html"
echo "[LOG SIX] Public terms of service: build/web/terms.html"
echo "[LOG SIX] Flutter entry: build/web/flutter.html"

# Never associate an older artifact with sources edited during compilation.
if [[ "$(python3 scripts/lib/web_build_fingerprint.py sources)" != "$SOURCE_KEY" ]]; then
  rm -f "$CACHE_DIR/sources" "$CACHE_DIR/outputs" build/web/build-info.json
  echo "[ERRO SIX] Fontes mudaram durante o build. Execute novamente antes de servir." >&2
  exit 1
fi

if [[ "$REUSED_BUILD" == 0 ]]; then
  python3 - "$BUILD_COMMIT" "$SOURCE_KEY" "$API_URL" "$BUILD_DIRTY" "$OPTIMIZATION" <<'PYINFO'
import datetime
import hashlib
import json
from pathlib import Path
import sys

commit, sources, api_url, dirty_count, optimization = sys.argv[1:]
Path('build/web/build-info.json').write_text(json.dumps({
    'commit': commit,
    'optimizationLevel': int(optimization),
    'trackedChanges': int(dirty_count),
    'sourceFingerprint': sources,
    'apiBaseUrl': api_url,
    'builtAt': datetime.datetime.now(datetime.timezone.utc).isoformat(),
    'mainDartJsSha256': hashlib.sha256(Path('build/web/main.dart.js').read_bytes()).hexdigest(),
}, indent=2) + '\n')
PYINFO
fi

# Publish the original input key only after composition and validation succeed.
if [[ "${SIXAPP_REUSE_WEB_BUILD:-0}" == 1 ]]; then
  printf '%s\n' "$BUILD_KEY" > "$CACHE_DIR/sources"
  python3 scripts/lib/web_build_fingerprint.py outputs > "$CACHE_DIR/outputs"
fi
