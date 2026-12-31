#!/usr/bin/env bash
# scripts/lint.sh      confere estilo e formatação
# scripts/lint.sh fix  arruma o que dá para arrumar sozinho
set -euo pipefail
cd "$(dirname "$0")/.."
venv=.godot/lint # pasta já ignorada pelo git e pelo Godot
if ! cmp -s scripts/requirements-lint.txt "$venv/installed.txt"; then
  python3 -m venv --clear "$venv"
  "$venv/bin/pip" install --quiet --disable-pip-version-check --require-hashes --only-binary=:all: \
    -r scripts/requirements-lint.txt
  cp scripts/requirements-lint.txt "$venv/installed.txt"
fi
PATH=$PWD/$venv/bin:$PATH
mapfile -t gd < <(git ls-files '*.gd')
mapfile -t java < <(git ls-files '*.java')

if [ "${1:-}" = fix ]; then
  gdformat "${gd[@]}"
  clang-format -i "${java[@]}"
  ruff check --fix-only --quiet tools
  ruff format tools
fi

gdformat --check "${gd[@]}"
gdlint "${gd[@]}"
clang-format --dry-run --Werror "${java[@]}"
ruff format --check tools
ruff check tools
shellcheck scripts/*.sh
zizmor --quiet --offline .github
echo "lint ok"
