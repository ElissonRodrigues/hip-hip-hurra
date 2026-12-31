#!/usr/bin/env bash
# Diz ao CI qual é a versão e se ela deve ser publicada. Falha se a versão nova estiver incompleta.
# Usa GH_TOKEN, GITHUB_REPOSITORY e IS_MAIN.
set -euo pipefail
cd "$(dirname "$0")/.."
read_code() { sed -n 's/^version\/code=//p'; }
version=$(sed -n 's/^version\/name="\(.*\)"$/\1/p' export_presets.cfg)
code=$(read_code < export_presets.cfg)
[[ $version =~ ^[0-9]+(\.[0-9]+)+$ && $code =~ ^[0-9]+$ ]] || { echo "Versão inválida no export_presets.cfg" >&2; exit 1; }
echo "version=$version"

tags=$(gh release list --repo "$GITHUB_REPOSITORY" --limit 1000 --json tagName,isLatest --jq '.[] | "\(.tagName) \(.isLatest)"')
if grep -q "^v$version " <<< "$tags"; then
  echo "publish=false"
  exit
fi
scripts/release_notes.sh "$version" > /dev/null
latest=$(sed -n 's/ true$//p' <<< "$tags")
if [ -n "$latest" ]; then
  previous=$(gh api -H 'Accept: application/vnd.github.raw' "repos/$GITHUB_REPOSITORY/contents/export_presets.cfg?ref=$latest" | read_code)
  # O Android só atualiza se este número subir.
  [ "$code" -gt "$previous" ] || { echo "version/code=$code precisa ser maior que $previous, o da $latest" >&2; exit 1; }
fi
echo "publish=$IS_MAIN"
