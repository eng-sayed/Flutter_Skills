#!/usr/bin/env bash
# One process per screen: later testWidgets in the same isolate render blank
# (shared Go.navigatorKey / EasyLocalization singletons).
cd "$(dirname "$0")/../.."
names=${*:-$(grep -oE "name: '[a-z_0-9]+'" test/screenshots/screens_capture_test.dart | cut -d"'" -f2)}
for n in $names; do
  SHOT=$n flutter test test/screenshots/screens_capture_test.dart --update-goldens --run-skipped >/tmp/shot_$n.log 2>&1 \
    && echo "ok   $n" || echo "FAIL $n (see /tmp/shot_$n.log)"
done
