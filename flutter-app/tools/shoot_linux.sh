#!/bin/bash
# Capture the real Linux desktop build (not a web render).
# Usage: tools/shoot_linux.sh <route> [W] [H] [light|dark]
#        tools/shoot_linux.sh --all [W] [H] [light|dark]
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/build/linux/x64/release/bundle/meilox"
DISPLAY_NUM="${MEILOX_DISPLAY:-:101}"
OUT="${OUT:-$ROOT/shots/linux}"
PAGE="${1:-home}"
W="${2:-390}"
H="${3:-844}"
DARK="${4:-light}"
mkdir -p "$OUT"
export DISPLAY="$DISPLAY_NUM"

if ! xdpyinfo >/dev/null 2>&1; then
  echo "no X display on $DISPLAY_NUM" >&2
  exit 1
fi

true
sleep 0.5

shoot() {
  local route="$1" name="$2"
  MEILOX_ROUTE="$route" \
  MEILOX_TAB="${TAB:-}" \
  MEILOX_PAGE="${PAGE}" \
  MEILOX_LYRICS="${MEILOX_LYRICS:-0}" \
  MEILOX_DARK="$([ "$DARK" = "dark" ] && echo 1 || echo 0)" \
    "$APP" >/tmp/meilox_linux_$$.log 2>&1 &
  local pid=$!
  local wid=""
  for i in $(seq 1 24); do
    sleep 0.5
    wid=$(xdotool search --name "^meilox$" 2>/dev/null | tail -1)
    [ -n "$wid" ] && break
  done
  if [ -n "$wid" ]; then
    xdotool windowsize "$wid" "$W" "$H"
    xdotool windowmove "$wid" 0 0
    xdotool windowactivate "$wid" 2>/dev/null || true
    # Give the live data, cover downloads and glass shaders time to settle.
    sleep "${MEILOX_WAIT:-11}"
    import -window "$wid" "$OUT/$name.png"
  else
    sleep 2
    import -window root "$OUT/$name.png"
  fi
  kill -9 "$pid" 2>/dev/null || true
  wait "$pid" 2>/dev/null || true
  sleep 0.6
}

if [ "$PAGE" = "--all" ]; then
  ROUTES=$(python3 - "$ROOT/lib/routes.dart" <<'PYEOF'
import re, sys
src = open(sys.argv[1], encoding='utf-8').read()
for m in re.finditer(r"AppRoute\(\s*'([^']+)'", src):
    print(m.group(1))
PYEOF
)
  for r in $ROUTES; do
    name=$(echo "$r" | tr '/' '_')
    shoot "$r" "${name}_$DARK"
  done
  true
  exit 0
fi

shoot "$PAGE" "$(echo "$PAGE" | tr '/' '_')_$DARK"
true
