#!/usr/bin/env bash
# device.sh <device-id> <command> : change the state of one simulator or emulator.
#   dark | light | text-big | text-normal | shot <file.png>
#   lang <ar|en> <app-id>            restart the app in that system language (iOS), set it (Android 13+)
#   deny|allow|ask <permission> <app-id>   iOS: camera photos location microphone contacts notifications*
#                                          Android: the full name, android.permission.CAMERA
#   offline | online                 Android only. iOS: qa_net.py mode offline
#   reset                            light, normal text (and online)
# * notifications cannot be set on an iOS simulator: answer the dialog in the app.
# An iOS device id is the one from `xcrun simctl list devices booted`, Android from `adb devices`.
set -euo pipefail
[ $# -ge 2 ] || { sed -n '2,12p' "$0"; exit 1; }
D=$1; C=$2; shift 2
ADB=$(command -v adb || echo "${ANDROID_HOME:-$HOME/Library/Android/sdk}/platform-tools/adb")
if xcrun simctl list devices booted 2>/dev/null | grep -qF "($D)"; then
  S="xcrun simctl"
  case "$C" in
    dark|light) $S ui "$D" appearance "$C" ;;
    text-big) $S ui "$D" content_size accessibility-extra-large ;;
    text-normal) $S ui "$D" content_size large ;;
    shot) mkdir -p "$(dirname "$1")"; $S io "$D" screenshot "$1" >/dev/null 2>&1 ;;
    lang) $S terminate "$D" "$2" 2>/dev/null || true
          $S launch "$D" "$2" -AppleLanguages "($1)" -AppleLocale "$1" >/dev/null ;;
    deny) $S privacy "$D" revoke "$1" "$2" ;;
    allow) $S privacy "$D" grant "$1" "$2" ;;
    ask) $S privacy "$D" reset "$1" "$2" ;;
    offline|online) echo "iOS simulators use this computer's network: use qa_net.py mode offline|pass"; exit 1 ;;
    reset) $S ui "$D" appearance light; $S ui "$D" content_size large ;;
    *) echo "unknown command: $C"; exit 1 ;;
  esac
elif [ -x "$ADB" ] && "$ADB" devices | grep -q "^$D[[:space:]]*device"; then
  A="$ADB -s $D shell"
  case "$C" in
    dark) $A cmd uimode night yes >/dev/null ;;
    light) $A cmd uimode night no >/dev/null ;;
    text-big) $A settings put system font_scale 1.5 ;;
    text-normal) $A settings put system font_scale 1.0 ;;
    shot) mkdir -p "$(dirname "$1")"; "$ADB" -s "$D" exec-out screencap -p > "$1" ;;
    lang) $A cmd locale set-app-locales "$2" --locales "$1" ;;
    deny) $A pm revoke "$2" "$1" ;;
    allow) $A pm grant "$2" "$1" ;;
    ask) $A pm revoke "$2" "$1"; $A pm clear-permission-flags "$2" "$1" user-set user-fixed ;;
    offline) $A svc wifi disable; $A svc data disable ;;
    online) $A svc wifi enable; $A svc data enable ;;
    reset) $A cmd uimode night no >/dev/null; $A settings put system font_scale 1.0; $A svc wifi enable; $A svc data enable ;;
    *) echo "unknown command: $C"; exit 1 ;;
  esac
else echo "no running simulator or emulator with id $D"; exit 1; fi
echo "ok $C $*"
