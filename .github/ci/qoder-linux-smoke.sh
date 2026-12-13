#!/usr/bin/env bash
set -euo pipefail

out=$1
pkg=$2
desktop="$out/share/applications/$pkg.desktop"
launcher=$(sed -n 's/^Exec=\([^ ]*\).*/\1/p' "$desktop" | head -1)
test "$launcher" = "$out/bin/$pkg"
profile=$(mktemp -d)
export HOME="$profile" XDG_CONFIG_HOME="$profile/config" XDG_CACHE_HOME="$profile/cache" XDG_DATA_HOME="$profile/data"
export XDG_RUNTIME_DIR="$profile/runtime"
mkdir -m 700 "$XDG_RUNTIME_DIR"
unset WAYLAND_DISPLAY
export XDG_SESSION_TYPE=x11 GDK_BACKEND=x11
Xvfb -displayfd 1 -screen 0 1280x800x24 -nolisten tcp > "$profile/display" &
xvfb=$!
trap 'kill "$xvfb" 2>/dev/null || true' EXIT
for i in {1..50}; do [[ -s "$profile/display" ]] && break; sleep 0.1; done
export DISPLAY=":$(cat "$profile/display")"
"$launcher" --user-data-dir="$profile/user" > "$profile/app.log" 2>&1 &
app=$!
trap 'kill "$app" "$xvfb" 2>/dev/null || true' EXIT
for i in {1..40}; do
  kill -0 "$app" 2>/dev/null || break
  if ps -eo args= | awk -v dir="$profile/user" 'index($0, "--user-data-dir=" dir) && /--type=renderer/ && $0 !~ /awk/ { found=1 } END { exit !found }'; then
    echo "$pkg started a renderer on $(uname -m)"
    exit 0
  fi
  sleep 1
done
tail -40 "$profile/app.log"
exit 1
