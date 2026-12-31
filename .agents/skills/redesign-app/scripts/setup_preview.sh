#!/usr/bin/env bash
# setup_preview.sh <app-dir>
# Puts the preview tools in test/preview and keeps them out of git.
set -euo pipefail
[[ $# -eq 1 && -f "$1/pubspec.yaml" ]] || { echo "usage: setup_preview.sh <app-dir>" >&2; exit 1; }
here="$(cd "$(dirname "$0")/.." && pwd)"
cd "$1"
out=test/preview
[[ -e $out ]] && { echo "STOP: $out already exists" >&2; exit 1; }
pkg="$(sed -n 's/^name: *//p' pubspec.yaml | tr -d "\"' \r")"
has() { grep -qE "^  $1:" pubspec.yaml; }

mkdir -p $out
cp "$here"/templates/preview/* $out/
cp $out/hook.dart $out/hook_new.txt
# Before the redesign there is no palette flag to set.
grep -rq "class RtTheme" lib || cp $out/hook_base.txt $out/hook.dart
has google_maps_flutter && has geolocator || rm $out/map_stub.dart

{
  has firebase_core && cat <<'D'
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
D
  echo "import 'package:flutter/services.dart';"
  has flutter_local_notifications && echo "import 'package:flutter_local_notifications/flutter_local_notifications.dart' show AndroidFlutterLocalNotificationsPlugin;"
  echo "import 'package:flutter_test/flutter_test.dart';"
  [[ -f $out/map_stub.dart ]] && cat <<'D'
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:google_maps_flutter_platform_interface/google_maps_flutter_platform_interface.dart';
import 'map_stub.dart';
D
  echo
  echo "/// Stand-ins for the plugins this app uses, written by setup_preview.sh."
  echo "Future<void> setUpPlugins(TestDefaultBinaryMessenger messenger) async {"
  has flutter_local_notifications && echo "  AndroidFlutterLocalNotificationsPlugin.registerWith();"
  has firebase_core && cat <<'D'
  setupFirebaseCoreMocks();
  await Firebase.initializeApp();
D
  has firebase_messaging && cat <<'D'
  messenger.setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/firebase_messaging'),
    (call) async => switch (call.method) {
      final m when m.contains('getToken') => {'token': 'preview'},
      final m when m.contains('ermission') || m.contains('Settings') => {
        for (final k in [
          'authorizationStatus', 'alert', 'announcement', 'badge', 'carPlay',
          'criticalAlert', 'provisional', 'sound', 'lockScreen',
          'notificationCenter', 'showPreviews', 'timeSensitive',
          'providesAppNotificationSettings',
        ])
          k: 1,
      },
      _ => null,
    },
  );
D
  [[ -f $out/map_stub.dart ]] && cat <<'D'
  GoogleMapsFlutterPlatform.instance = StubMaps();
  GeolocatorPlatform.instance = StubGeo();
D
  echo "}"
} > $out/plugins.dart

# One file per part: `flutter test` runs files in parallel.
for i in 0 1 2; do
  for mode in ar-light ar-dark en-light en-dark; do
    printf "import 'harness.dart';\nimport 'shots.dart';\n\nvoid main() => runShots(shots, '%s', part: %d, of: 3);\n" $mode $i > "$out/${mode/-/_}_${i}_test.dart"
  done
  printf "import 'probes.dart';\nimport 'shots.dart';\n\nvoid main() => runBack(shots, part: %d, of: 3);\n" $i > "$out/back_${i}_test.dart"
done
for i in 0 1 2 3 4 5; do
  printf "import 'probes.dart';\nimport 'shots.dart';\n\nvoid main() => runAct(shots, part: %d, of: 6);\n" $i > "$out/act_${i}_test.dart"
done
sed -i.bak "s/<pkg>/$pkg/g" $out/*.dart $out/*.txt && rm -f $out/*.bak
dart format $out > /dev/null

if git rev-parse --git-dir > /dev/null 2>&1; then
  exclude="$(git rev-parse --git-path info/exclude)"
  line="/$(git rev-parse --show-prefix)$out/"
  mkdir -p "$(dirname "$exclude")"
  grep -qxF "$line" "$exclude" 2>/dev/null || echo "$line" >> "$exclude"
fi
echo "OK $out (package $pkg, not tracked by git)"
echo "Next: hook.dart (dark flag), harness.dart (ADAPT lines), data.dart, shots.dart"
