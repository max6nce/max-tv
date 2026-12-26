#!/usr/bin/env bash
# Ephemeral Secret Service session for headless Max TV runs (CI and local).
#
# Usage: keyring-session.sh <command> [args...]
#
# Starts a private D-Bus session, a virtual X server and an unlocked GNOME
# keyring, then runs the command inside it. Every call in the same job reuses
# the job-wide secret, so the login keyring created by an earlier call is
# unlocked again instead of prompting for a password that nobody can type.
set -euo pipefail

if [ "$#" -eq 0 ]; then
  echo "usage: $0 <command> [args...]" >&2
  exit 2
fi

KEYRING_SECRET_FILE="${KEYRING_SECRET_FILE:-${RUNNER_TEMP:-$(mktemp -d)}/max-tv-keyring-secret}"
if [ ! -s "$KEYRING_SECRET_FILE" ]; then
  (umask 077 && openssl rand -hex 32 > "$KEYRING_SECRET_FILE")
fi
export KEYRING_SECRET_FILE

exec dbus-run-session -- xvfb-run -a bash -ec '
  set -euo pipefail
  export XDG_RUNTIME_DIR="$(mktemp -d)"
  eval "$(cat "$KEYRING_SECRET_FILE" | gnome-keyring-daemon --unlock --components=secrets)"
  eval "$(gnome-keyring-daemon --start --components=secrets)"
  exec "$@"
' _ "$@"
