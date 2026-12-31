#!/bin/bash
# preflight.sh <project-dir> ios|android : release checks. Reads only, changes nothing,
# prints no secrets. Exit 1 when a FAIL would block the release.
S=$(cd "$(dirname "$0")" && pwd)
cd "$1" 2>/dev/null && [ -f pubspec.yaml ] || { echo "FAIL: no Flutter project at '$1'"; exit 1; }
FAILED=0
ok(){ echo "ok    $*"; }; warn(){ echo "WARN  $*"; }; fail(){ echo "FAIL  $*"; FAILED=1; }
dep(){ grep -qE "^  $1:" pubspec.yaml; }

echo "      $(grep '^version:' pubspec.yaml)"
if [ ! -f pubspec.lock ]; then warn "no pubspec.lock: this build resolves packages nobody tested"
elif git check-ignore -q pubspec.lock 2>/dev/null; then warn "pubspec.lock is gitignored, so versions differ between machines"
else ok "pubspec.lock kept"; fi

case "$2" in
ios)
  [ -d ios ] || { fail "no ios/"; exit 1; }
  P=ios/Runner/Info.plist; X=ios/Runner.xcodeproj/project.pbxproj
  XC=0
  if command -v xcodebuild >/dev/null; then
    V=$(xcodebuild -version 2>/dev/null | awk 'NR==1{print $2}'); XC=${V%%.*}
    # Apple, since 28 April 2026: https://developer.apple.com/news/upcoming-requirements/
    if [ "${XC:-0}" -ge 26 ] 2>/dev/null; then ok "Xcode $V"; else fail "Xcode ${V:-not set up}: App Store Connect needs 26 or later"; fi
  else fail "Xcode not found"; fi

  CHECK="$S/../../flutter-migration/scripts/ios27.py"
  if [ -f "$CHECK" ]; then OUT=$(python3 "$CHECK" --check 2>&1); R=$?
  else OUT="flutter-migration skill not found, looked at Info.plist only"; grep -q UIApplicationSceneManifest $P; R=$?; fi
  [ $R = 0 ] || [ -z "$OUT" ] || echo "$OUT" | sed 's/^/        /'
  echo "$OUT" | grep '^ATTENTION' | sed 's/^ATTENTION:/WARN /'
  if [ $R = 0 ]; then ok "UIScene and minimum iOS"
  elif [ "${XC:-0}" -ge 27 ] 2>/dev/null; then fail "not ready for iOS 27: the app will not launch when built with Xcode $V. Use the flutter-migration skill"
  else warn "not ready for iOS 27: works with Xcode $V, will not launch once built with Xcode 27 (flutter-migration skill)"; fi

  if [ -f ios/Podfile ]; then ok "CocoaPods project: run pod install"; else ok "no Podfile (Swift Package Manager): skip pod install"; fi
  find ios -name PrivacyInfo.xcprivacy -not -path '*/Pods/*' -not -path '*/.symlinks/*' 2>/dev/null | grep -q . && ok "PrivacyInfo.xcprivacy" ||
    warn "no PrivacyInfo.xcprivacy in the app: needed if its own native code uses a required-reason API"
  grep -q ITSAppUsesNonExemptEncryption $P || warn "ITSAppUsesNonExemptEncryption not set: App Store Connect asks on every build"
  dep firebase_core && [ ! -f ios/Runner/GoogleService-Info.plist ] && ! grep -rqs "FirebaseOptions" lib && fail "Firebase without GoogleService-Info.plist or firebase_options.dart"
  grep -qE 'TARGETED_DEVICE_FAMILY = "?[0-9,]*2' $X && warn "the app also runs on iPad: the App Store needs 13-inch iPad screenshots (storeshots --ipad-shots)"
  ;;
android)
  [ -d android ] || { fail "no android/"; exit 1; }
  G=android/app/build.gradle.kts; [ -f $G ] || G=android/app/build.gradle
  K=android/key.properties
  STORES=$(find android android/app -maxdepth 1 \( -name '*.jks' -o -name '*.keystore' \) 2>/dev/null | sort -u)
  if [ -f $K ]; then
    F=$(sed -n 's/^storeFile *= *//p' $K | tr -d '\r')
    case "$F" in /*) SF="$F";; *) SF="android/app/$F";; esac
    if [ -n "$F" ] && [ -f "$SF" ]; then ok "keystore pair"; else fail "key.properties points to a keystore that is not there"; fi
    git check-ignore -q $K 2>/dev/null || warn "$K is not gitignored"
  elif [ -n "$STORES" ]; then fail "$(echo $STORES) without key.properties: may be this app's own key. Do not overwrite it, ask the user"
  else fail "no keystore: copy the unified pair (SKILL.md, B0)"; fi

  REL=$(sed 's://.*::' $G | awk '/buildTypes/{b=1} b&&/release/{r=1} r{print; n+=gsub(/{/,"{")-gsub(/}/,"}"); if(n<=0&&seen)exit; if(n>0)seen=1}')
  if echo "$REL" | grep -qE 'signingConfigs\.(getByName\("debug"\)|debug)'; then fail "release is signed with the debug key ($G)"
  elif echo "$REL" | grep -q signingConfig; then ok "release signing config"
  else fail "release has no signingConfig ($G)"; fi

  # Google Play, since 31 August 2026: API 36 for new apps and updates.
  T=$(sed 's://.*::' $G | sed -nE 's/.*targetSdk(Version)?[ =(]+([^ )]+).*/\2/p' | head -1)
  if [ "$T" = flutter.targetSdkVersion ]; then
    FL=$(command -v flutter); while [ -L "$FL" ]; do L=$(readlink "$FL"); case "$L" in /*) FL=$L;; *) FL=$(dirname "$FL")/$L;; esac; done
    T=$(sed -nE 's/.*targetSdkVersion: Int = ([0-9]+).*/\1/p' "$(dirname "$FL")/../packages/flutter_tools/gradle/src/main/kotlin/FlutterExtension.kt" 2>/dev/null)
  fi
  case "$T" in ''|*[!0-9]*) warn "targetSdk not understood, check it is 36 or higher";;
    *) if [ "$T" -ge 36 ]; then ok "targetSdk $T"; else fail "targetSdk $T: Google Play needs 36 or higher"; fi;; esac
  grep -qs USE_FULL_SCREEN_INTENT android/app/src/main/AndroidManifest.xml && warn "USE_FULL_SCREEN_INTENT: Google Play allows it for calling and alarm apps only"
  dep firebase_core && [ ! -f android/app/google-services.json ] && ! grep -rqs "FirebaseOptions" lib && fail "Firebase without google-services.json or firebase_options.dart"
  ;;
*) echo "usage: preflight.sh <project-dir> ios|android"; exit 1;;
esac
[ $FAILED = 0 ] && echo "RESULT: ready" || echo "RESULT: fix the FAIL lines first"
exit $FAILED
