#!/usr/bin/env bash
# Mostra o trecho do CHANGELOG.md de uma versão. Uso: scripts/release_notes.sh 1.8
set -euo pipefail
cd "$(dirname "$0")/.."
notes=$(awk -v title="## $1" '$0 == title {found = 1; next} /^## / {found = 0} found' CHANGELOG.md)
[ -n "${notes//[[:space:]]/}" ] || { echo "Falta a versão $1 no CHANGELOG.md" >&2; exit 1; }
echo "$notes"
