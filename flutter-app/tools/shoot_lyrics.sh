#!/bin/bash
# Fast multi-size player-lyrics screenshots in one headless process.
#
# Usage: tools/shoot_lyrics.sh ["390x844,320x568,..."] [out_dir]
#
# - Rebuilds the Linux release bundle only when lib/ or pubspec changed.
# - Starts an isolated Xvfb display when needed (software Impeller GLES).
# - One app process renders every viewport through ShotTour, seeding the
#   reference song `III` (tlyric + romalrc) and waiting on LyricsMidHook.ready
#   instead of fixed sleeps.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

FORMS="${1:-390x844,320x568,820x1180,1180x820,844x390,1280x800}"
OUT="${2:-$ROOT/docs/ui_audit/impl_screenshots/lyrics}"
BIN="$ROOT/build/linux/x64/release/bundle/meilox"
DISPLAY_NUM="${MEILOX_LYRICS_DISPLAY:-:141}"

if ! xdpyinfo -display "$DISPLAY_NUM" >/dev/null 2>&1; then
  Xvfb "$DISPLAY_NUM" -screen 0 1920x1440x24 -nolisten tcp >/tmp/xvfb_lyrics.log 2>&1 &
  sleep 0.6
fi

need_build=0
if [ ! -x "$BIN" ]; then
  need_build=1
elif [ -n "$(find lib pubspec.yaml -newer "$BIN" -print -quit 2>/dev/null)" ]; then
  need_build=1
fi
if [ "$need_build" = "1" ]; then
  echo "[shoot_lyrics] building linux release..."
  flutter build linux --release --no-pub >/tmp/build_lyrics.log 2>&1 || {
    tail -n 40 /tmp/build_lyrics.log
    exit 1
  }
fi

mkdir -p "$OUT"
TMP="$(mktemp -d /tmp/meilox_lyrics.XXXXXX)"
export DISPLAY="$DISPLAY_NUM"
export LIBGL_ALWAYS_SOFTWARE=1

echo "[shoot_lyrics] capturing $FORMS ..."
START=$(date +%s)
MEILOX_TOUR_DIR="$TMP" \
MEILOX_TOUR_SCENES=1 \
MEILOX_TOUR_SCENE_ONLY=player_lyrics_mid \
MEILOX_LYRICS=1 \
MEILOX_LYRICS_MID=1 \
MEILOX_TOUR_FORMS="$FORMS" \
  "$BIN" >"$ROOT/docs/ui_audit/tmp/lyrics_shots_fast.log" 2>&1 &
PID=$!

done_flag=0
for _ in $(seq 1 240); do
  if [ -f "$TMP/.scenes_done" ]; then
    done_flag=1
    break
  fi
  if ! kill -0 "$PID" 2>/dev/null; then
    break
  fi
  sleep 0.25
done
kill -9 "$PID" 2>/dev/null || true
wait "$PID" 2>/dev/null || true

count=0
for f in "$TMP"/scene_player_lyrics_mid_*.png; do
  [ -f "$f" ] || continue
  cp "$f" "$OUT/$(basename "$f")"
  count=$((count + 1))
done
ELAPSED=$(( $(date +%s) - START ))
echo "[shoot_lyrics] saved $count screenshots to $OUT in ${ELAPSED}s (done=$done_flag)"
rm -rf "$TMP"
[ "$count" -gt 0 ]
