#!/usr/bin/env bash
# Ephemeral Secret Service session for headless Max TV runs (CI and local).
#
# Usage: keyring-session.sh <command> [args...]
#
# Runs the command with a throwaway data home holding a private D-Bus session,
# a virtual X server and an unlocked GNOME keyring. The user's real keyring is
# never read, unlocked, modified or replaced, and no password prompt can reach
# a display. Build caches keep using the real home through their own variables
# so nothing is downloaded again.
set -euo pipefail

if [ "$#" -eq 0 ]; then
  echo "usage: $0 <command> [args...]" >&2
  exit 2
fi

real_home="$HOME"
scratch="$(mktemp -d)"
chmod 700 "$scratch"
cleanup() { rm -rf "$scratch"; }
trap cleanup EXIT INT TERM

# Throwaway locations: the keyring lives under XDG_DATA_HOME, the D-Bus socket
# and the keyring control directory under XDG_RUNTIME_DIR, the home itself in a
# scratch directory.
export HOME="$scratch/home"
export XDG_RUNTIME_DIR="$scratch/xdg"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_CACHE_HOME="$HOME/.cache"
export XDG_STATE_HOME="$HOME/.local/state"
mkdir -p "$HOME" "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"

# Build caches stay in the real home through their own variables.
export PUB_CACHE="${PUB_CACHE:-$real_home/.pub-cache}"
export GRADLE_USER_HOME="${GRADLE_USER_HOME:-$real_home/.gradle}"
export ANDROID_USER_HOME="${ANDROID_USER_HOME:-$real_home/.android}"
export FLUTTER_CONFIG_DIR="${FLUTTER_CONFIG_DIR:-$real_home/.config/flutter}"

# No exec here: the EXIT trap must survive to delete the scratch directory.
dbus-run-session -- xvfb-run -a bash -ec '
  set -euo pipefail
  # Fresh keyring in the throwaway data home, unlocked with a throwaway secret.
  secret="$(openssl rand -hex 32)"
  eval "$(printf "%s\n" "$secret" | gnome-keyring-daemon --unlock --components=secrets)"
  eval "$(gnome-keyring-daemon --start --components=secrets)"
  exec "$@"
' _ "$@"
