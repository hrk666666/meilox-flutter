#!/bin/bash
# Capture the real Linux desktop build (not a web render).
# Usage: tools/shoot_linux.sh <route> [W] [H] [light|dark]
#        tools/shoot_linux.sh --all [W] [H] [light|dark]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/build/linux/x64/release/bundle/meilox"
DISPLAY_NUM="${MEILOX_DISPLAY:-${DISPLAY:-:101}}"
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

if [[ ! -x "$APP" ]]; then
  echo "Build the Linux release before capturing it." >&2
  exit 1
fi

shoot() (
  local route="$1" name="$2" pid wid geometry
  MEILOX_ROUTE="$route" \
  MEILOX_TAB="${TAB:-}" \
  MEILOX_PAGE="$route" \
  MEILOX_LYRICS="${MEILOX_LYRICS:-0}" \
  MEILOX_DARK="$([ "$DARK" = "dark" ] && echo 1 || echo 0)" \
    "$APP" >"$OUT/$name.log" 2>&1 &
  pid=$!
  trap 'kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true' EXIT
  wid=$(timeout 40 xdotool search --sync --all --onlyvisible \
    --pid "$pid" --name '^meilox$' | sed -n '1p') || {
      echo "MeiloX window timed out. See $OUT/$name.log." >&2
      exit 1
    }
  timeout 12 xdotool windowsize "$wid" "$W" "$H" windowmove "$wid" 0 0
  sleep "${MEILOX_WAIT:-11}"
  geometry=$(xdotool getwindowgeometry --shell "$wid")
  if ! grep -qx "WIDTH=$W" <<<"$geometry" || ! grep -qx "HEIGHT=$H" <<<"$geometry"; then
    echo "MeiloX window failed to resize to the requested viewport." >&2
    exit 1
  fi
  import -window "$wid" "$OUT/$name.png"
  test -s "$OUT/$name.png"
)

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
  exit 0
fi

shoot "$PAGE" "$(echo "$PAGE" | tr '/' '_')_$DARK"
