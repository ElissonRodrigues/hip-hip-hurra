#!/usr/bin/env bash
# Confere o APK pronto: assinatura, permissões e conteúdo. Uso: scripts/check_apk.sh arquivo.apk
# EXPECTED_SIGNER: SHA-256 do certificado exigido (opcional).
set -euo pipefail
tools=${ANDROID_HOME:-$HOME/Android/Sdk}/build-tools/36.1.0
fail() { echo "APK reprovado: $1" >&2; exit 1; }

signer=$("$tools/apksigner" verify --print-certs "$1") || fail "assinatura"
grep -qF "SHA-256 digest: ${EXPECTED_SIGNER:-}" <<< "$signer" || fail "assinado com outra chave"
permissions=$("$tools/aapt" dump permissions "$1" | grep '^uses-permission')
[ "$permissions" = "uses-permission: name='android.permission.RECORD_AUDIO'" ] || fail "permissões inesperadas: $permissions"

files=$(unzip -Z1 "$1")
for needed in assets/character/LICENSE-Microsoft-Rocketbox.md assets/ui/fonts/OFL.txt br/com/hiphiphurra/voice/model.bin; do
  grep -qxF "$needed" <<< "$files" || fail "falta $needed"
done
if grep -E '^assets/(tests|tools|scripts)/' <<< "$files"; then fail "foi junto o que é só de desenvolvimento"; fi
[ "$(stat -c %s "$1")" -lt 100000000 ] || fail "passou de 100 MB"
echo "apk ok"
