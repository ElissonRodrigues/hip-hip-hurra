#!/usr/bin/env bash
# scripts/build.sh       testa e gera HipHipHurra.apk
# scripts/build.sh test  só testa
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-$HOME/godot/4.8/Godot_v4.8-stable_linux.x86_64}
SDK=${ANDROID_HOME:-$HOME/Android/Sdk}

if [ ! -d android/build ]; then
  templates=$HOME/.local/share/godot/export_templates/4.8.stable
  mkdir -p android/build
  unzip -qo "$templates/android_source.zip" -d android/build
  touch android/build/.gdignore
  cp "$templates/version.txt" android/.build_version
fi
chmod +x android/build/gradlew
# O Gradle recusa qualquer biblioteca baixada com outro SHA-256.
cp scripts/gradle-verification.xml android/build/gradle/verification-metadata.xml
grep -q '^distributionSha256Sum=' android/build/gradle/wrapper/gradle-wrapper.properties ||
  printf '\ndistributionSha256Sum=%s\n' 6f74b601422d6d6fc4e1f9a1ab6522f642c2fdcbc15ae33ebd30ba3d7198e854 \
    >> android/build/gradle/wrapper/gradle-wrapper.properties

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# --- parte Android ---
unzip -qoj android/build/libs/release/godot-lib.template_release.aar classes.jar -d "$tmp"
mkdir "$tmp/classes" "$tmp/aar"
javac --release 17 -Xlint:-options -cp "$SDK/platforms/android-36/android.jar:$tmp/classes.jar" \
  -d "$tmp/classes" addons/hurra_voice/*.java
javac -d "$tmp/tests" addons/hurra_voice/{KnockDetector,HipHipDetector}.java tests/*.java
cp addons/hurra_voice/model.bin "$tmp/classes/br/com/hiphiphurra/voice/"
cp addons/hurra_voice/model.bin "$tmp/tests/br/com/hiphiphurra/voice/"
java -cp "$tmp/tests" br.com.hiphiphurra.voice.KnockDetectorTest
java -cp "$tmp/tests" br.com.hiphiphurra.voice.HipHipDetectorTest tests/samples/positive tests/samples/negative
jar --create --file "$tmp/aar/classes.jar" -C "$tmp/classes" .
cp addons/hurra_voice/AndroidManifest.xml "$tmp/aar/"
jar --create --no-manifest --file addons/hurra_voice/HurraVoice.aar -C "$tmp/aar" .

# --- jogo ---
# Importa sempre: arquivo ou classe que chegou depois da última vez não existe para os testes.
# O Godot importa e não fecha sozinho: espera a última mensagem.
"$GODOT" --headless --path . --import > "$tmp/import.txt" 2>&1 &
import=$!
for _ in $(seq 900); do
  if grep -q 'DONE.*loading_editor_layout' "$tmp/import.txt" || ! kill -0 "$import" 2>/dev/null; then break; fi
  sleep 1
done
kill "$import" 2>/dev/null || true
wait "$import" || true

run_test() { # nome do teste, última linha esperada
  timeout 180 "$GODOT" --headless --path . -s "tests/$1.gd" 2>&1 | tee "$tmp/$1.txt"
  grep -qx "$2" "$tmp/$1.txt"
  if grep -E 'SCRIPT ERROR|SHADER ERROR|Failed loading|not found' "$tmp/$1.txt"; then return 1; fi
}
run_test test_hip_hip "ok"
run_test test_voice "voice ok"
run_test test_wardrobe "wardrobe ok"
run_test test_race "race ok"
if [ "${1:-}" = test ]; then exit; fi

# Sem outra chave indicada, usa a de depuração deste computador: serve para instalar direto, não para a Play Store.
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-$HOME/.android/debug.keystore}
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=${GODOT_ANDROID_KEYSTORE_RELEASE_USER:-androiddebugkey}
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:-android}
rm -f HipHipHurra.apk
"$GODOT" --headless --path . --export-release Android HipHipHurra.apk
scripts/check_apk.sh HipHipHurra.apk
ls -lh HipHipHurra.apk
