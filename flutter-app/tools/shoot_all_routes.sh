#!/bin/bash
# Capture every registered route (68+) into one directory in a single process.
# Usage: tools/shoot_all_routes.sh [out_dir] [forms] [song=1|0]
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
OUT="${1:-$ROOT/docs/ui_audit/impl_screenshots/all_routes}"
FORMS="${2:-390x844}"
SONG="${3:-1}"
DISPLAY_NUM="${MEILOX_ROUTES_DISPLAY:-:143}"
BIN="$ROOT/build/linux/x64/release/bundle/meilox"

if ! xdpyinfo -display "$DISPLAY_NUM" >/dev/null 2>&1; then
  Xvfb "$DISPLAY_NUM" -screen 0 1920x1440x24 -nolisten tcp >/tmp/xvfb_routes.log 2>&1 &
  sleep 0.8
fi

mkdir -p "$OUT"
rm -f "$OUT/.tour_done"
export DISPLAY="$DISPLAY_NUM" LIBGL_ALWAYS_SOFTWARE=1
MEILOX_TOUR_DIR="$OUT" \
MEILOX_TOUR_SONG="$SONG" \
MEILOX_TOUR_FORMS="$FORMS" \
  "$BIN" >/tmp/meilox_routes_run.log 2>&1 &
PID=$!

for _ in $(seq 1 900); do
  if [ -f "$OUT/.tour_done" ]; then break; fi
  if ! kill -0 "$PID" 2>/dev/null; then break; fi
  sleep 1
done
kill "$PID" 2>/dev/null || true
wait "$PID" 2>/dev/null || true

COUNT=$(ls "$OUT"/*.png 2>/dev/null | wc -l)
DONE=$([ -f "$OUT/.tour_done" ] && echo 1 || echo 0)
echo "shoot_all_routes: $COUNT screenshots, done=$DONE, out=$OUT"
[ "$COUNT" -gt 0 ]
