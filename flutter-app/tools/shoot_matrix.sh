#!/bin/bash
# Multi-form + dark-mode scene capture in one headless process per batch.
# Usage: tools/shoot_matrix.sh <out_dir> <forms> [dark=0|1] [scene_only]
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
OUT="${1:?out dir}"
FORMS="${2:-390x844}"
DARK="${3:-0}"
ONLY="${4:-}"
BIN="$ROOT/build/linux/x64/release/bundle/meilox"
DISPLAY_NUM="${MEILOX_MATRIX_DISPLAY:-:142}"

if [ ! -x "$BIN" ]; then
  echo "missing $BIN; run flutter build linux --release first" >&2
  exit 1
fi
if ! xdpyinfo -display "$DISPLAY_NUM" >/dev/null 2>&1; then
  Xvfb "$DISPLAY_NUM" -screen 0 1920x1440x24 -nolisten tcp >/tmp/xvfb_matrix.log 2>&1 &
  sleep 0.6
fi
mkdir -p "$OUT"
TMP="$(mktemp -d /tmp/meilox_matrix.XXXXXX)"
export DISPLAY="$DISPLAY_NUM" LIBGL_ALWAYS_SOFTWARE=1
if [ -n "$ONLY" ]; then
  export MEILOX_TOUR_SCENE_ONLY="$ONLY"
else
  unset MEILOX_TOUR_SCENE_ONLY || true
fi
MEILOX_TOUR_DIR="$TMP" \
MEILOX_TOUR_SCENES=1 \
MEILOX_TOUR_FORMS="$FORMS" \
MEILOX_DARK="$DARK" \
  "$BIN" >/tmp/meilox_matrix_${DISPLAY_NUM#:}.log 2>&1 &
PID=$!
for i in $(seq 1 720); do
  kill -0 "$PID" 2>/dev/null || break
  [ -f "$TMP/.scenes_done" ] && break
  sleep 1
done
kill "$PID" 2>/dev/null || true
wait "$PID" 2>/dev/null || true
cp "$TMP"/*.png "$OUT"/ 2>/dev/null || true
ls "$OUT" | wc -l
