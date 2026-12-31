#!/usr/bin/env bash
# Baixa o Godot e o modelo Android para onde o build.sh procura. Só arquivos oficiais, conferidos pelo SHA-256.
set -euo pipefail
url=https://github.com/godotengine/godot-builds/releases/download/4.8-stable
godot=$HOME/godot/4.8
templates=$HOME/.local/share/godot/export_templates/4.8.stable
mkdir -p "$godot" "$templates"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

download() { # arquivo, sha256
  curl -fsSL --retry 3 -o "$tmp/$1" "$url/$1"
  echo "$2  $tmp/$1" | sha256sum --check --quiet
}
if [ ! -f "$godot/Godot_v4.8-stable_linux.x86_64" ]; then
  download Godot_v4.8-stable_linux.x86_64.zip df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893
  unzip -q "$tmp/Godot_v4.8-stable_linux.x86_64.zip" -d "$godot"
fi
if [ ! -f "$templates/android_source.zip" ]; then
  download Godot_v4.8-stable_export_templates.tpz b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78
  unzip -qj "$tmp/Godot_v4.8-stable_export_templates.tpz" templates/android_source.zip templates/version.txt -d "$templates"
fi

# Confere também o que já estava aqui: no CI isto pode ter vindo do cache.
sha256sum --check --quiet <<EOF
282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a  $godot/Godot_v4.8-stable_linux.x86_64
2080fcfd2ce973b4bf3553caf114ee4b5be013983cd82ca3ddd89a9d09305be1  $templates/android_source.zip
e176cfdca00931c30c1f60a3958fd0003733c662b59e8d60e551c20c71373d4f  $templates/version.txt
EOF
