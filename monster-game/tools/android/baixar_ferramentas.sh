#!/usr/bin/env bash
set -euo pipefail

pasta="${1:?Informe a pasta de ferramentas.}"
mkdir -p "$pasta"
cd "$pasta"

godot_zip=godot-4.5.1.zip
curl -fLsS --retry 3 -o "$godot_zip" \
  https://github.com/godotengine/godot-builds/releases/download/4.5.1-stable/Godot_v4.5.1-stable_linux.x86_64.zip
printf '%s  %s\n' 02ec53d1cc7dbb9cc6355393c61b9ab43d1244751a124f10248a4802830788cd "$godot_zip" | sha256sum -c -
unzip -oq "$godot_zip"
chmod +x Godot_v4.5.1-stable_linux.x86_64

if [[ "${2:-}" == "--so-godot" ]]; then
  exit 0
fi

sdk_zip=build-tools35.zip
curl -fLsS --retry 3 -o "$sdk_zip" https://dl.google.com/android/repository/build-tools_r35_linux.zip
printf '%s  %s\n' 2cfaa0bbb2336e9ec18ed3ecea84fa2e2af607bc "$sdk_zip" | sha1sum -c -
unzip -oq "$sdk_zip" -d sdk
curl -fLsS --retry 3 -o base-0.10.41.apk \
  https://github.com/kauanbraga125-sketch/horda-zumbi/releases/download/v0.10.41/Horda-Zumbi-v0.10.41-TESTE-1M-ESGOTO-ARM64.apk
printf '%s  %s\n' bd7581e252a8992b131e17e003feb495323a6e2637512a4a0d862b20ccaf766e base-0.10.41.apk | sha256sum -c -
