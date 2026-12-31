#!/usr/bin/env bash
# push_sim.sh <simulator-id> <bundle-id> "title" "body" [key=value …]
# Puts a notification on an iOS simulator without Firebase or APNs: tests the banner, the sound
# and the screen that opens. It proves nothing about the server, the APNs key or the token.
# The app must have the notification permission already.
set -euo pipefail
[ $# -ge 4 ] || { sed -n '2,5p' "$0"; exit 1; }
D=$1; B=$2; T=$3; M=$4; shift 4
F=$(mktemp -t push); trap 'rm -f "$F"' EXIT
# gcm.message_id marks it as an FCM message, otherwise firebase_messaging ignores the tap.
python3 - "$T" "$M" "$@" > "$F" <<'P'
import json, sys, time
t, b, *kv = sys.argv[1:]
p = {"aps": {"alert": {"title": t, "body": b}, "sound": "default"}, "gcm.message_id": f"sim-{time.time():.0f}"}
for x in kv:
    if "=" not in x: sys.exit(f"not key=value: {x}")
    k, v = x.split("=", 1); p[k] = v
print(json.dumps(p, ensure_ascii=False))
P
xcrun simctl push "$D" "$B" "$F"
