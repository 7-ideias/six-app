#!/usr/bin/env bash

set -euo pipefail

usage() {
  cat <<'EOF'
Uso:
  bash scripts/silence_android_emulator_noise.sh [serial-do-emulador]

Exemplos:
  bash scripts/silence_android_emulator_noise.sh
  bash scripts/silence_android_emulator_noise.sh emulator-5554
EOF
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  usage
  exit 0
fi

serial="${1:-}"

if [[ -z "$serial" ]]; then
  serial="$(
    adb devices \
      | awk 'NR > 1 && $2 == "device" && $1 ~ /^emulator-/ { print $1; exit }'
  )"
fi

if [[ -z "$serial" ]]; then
  echo "[LOG SIX] Nenhum emulador Android ativo encontrado."
  echo "[LOG SIX] Rode o emulador e tente novamente."
  exit 1
fi

echo "[LOG SIX] Aplicando supressao de ruído em $serial"

# `EGL_emulation` e um log de sistema do emulador. Aqui tentamos silenciar a
# tag na sessao atual e limpar o buffer ja acumulado.
adb -s "$serial" shell setprop log.tag.EGL_emulation S
adb -s "$serial" shell setprop persist.log.tag.EGL_emulation S >/dev/null 2>&1 || true
adb -s "$serial" logcat -c

echo "[LOG SIX] Tag EGL_emulation marcada como silent e buffer limpo."
echo "[LOG SIX] Se ainda houver ruído no Android Studio, use o filtro:"
echo "[LOG SIX] package:mine -tag:EGL_emulation"
