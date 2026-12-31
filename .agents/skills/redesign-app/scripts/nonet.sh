#!/usr/bin/env bash
# nonet.sh <command …>
# Runs a command that can reach this computer only. Screens with a live chat
# open their socket by themselves, and HttpOverrides does not stop it.
set -euo pipefail
case "$(uname)" in
  Darwin)
    exec sandbox-exec -p '(version 1)(allow default)(deny network-outbound (remote ip "*:*"))(allow network-outbound (remote ip "localhost:*"))' "$@" ;;
  Linux)
    # A namespace of its own has no network; its loopback must be raised.
    exec unshare -rn sh -c 'ip link set lo up; exec "$@"' sh "$@" ;;
  *) echo "STOP: no way to block the network on $(uname)" >&2; exit 1 ;;
esac
