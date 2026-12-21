#!/usr/bin/env bash
# Para um emulador ou aparelho Android de testes já autorizado no adb.
set -euo pipefail
apk="$1"
pkg=com.kauan.noitedahorda.industria
adb get-state
abis="$(adb shell getprop ro.product.cpu.abilist | tr -d '\r')"
echo "ABI $abis"
if [[ "$abis" != *arm64-v8a* ]]; then echo 'Este dispositivo não executa ARM64.'; exit 2; fi
adb install -r "$apk"
adb shell pm path "$pkg"
adb shell dumpsys package "$pkg" | grep -E 'versionName=0\.11\.58|versionCode=251 ' || exit 3
adb shell am force-stop "$pkg"
adb shell monkey -p "$pkg" -c android.intent.category.LAUNCHER 1
proc=""
for ((i=0;i<80;i++)); do
  sleep 2
  pid="$(adb shell pidof "$pkg" 2>/dev/null | tr -d '\r' || true)"
  if [[ -z "$pid" && -n "$proc" ]]; then echo 'Processo encerrado.'; exit 4; fi
  [[ -n "$pid" ]] || continue
  proc="$pid"
  registro="$(adb logcat -d --pid="$pid" -v brief | grep -E 'HORDA_BOOT_|SCRIPT ERROR|FATAL EXCEPTION|AndroidRuntime: FATAL|Godot Engine' || true)"
  if grep -qE 'SCRIPT ERROR|FATAL EXCEPTION|HORDA_BOOT_FAIL' <<<"$registro"; then echo "$registro" | tail -25; exit 5; fi
  if grep -q 'HORDA_BOOT_READY scene=NoiteDaHorda' <<<"$registro"; then
    echo "$registro" | tail -12
    sleep 5
    adb shell pidof "$pkg" | tr -d '\r' | grep -Fxq "$pid"
    echo 'Menu aberto e processo ativo.'
    exit 0
  fi
done
echo 'A abertura do menu não foi confirmada no tempo previsto.'
exit 6

