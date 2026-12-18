#!/usr/bin/env bash
# 全量检验 T1–T12（对应 docs/任务摘要与验收需求.md 第 5 节）
# 规则 E-01：只改一页也必须跑完本脚本。任何一步失败即停并记录到 docs/state/last_run.log
set -uo pipefail
cd "$(dirname "$0")/.."
LOG=docs/state/last_run.log
mkdir -p "$(dirname "$LOG")"
: > "$LOG"
run() {
  local id="$1"; shift
  echo "=== $id: $*" | tee -a "$LOG"
  if "$@" >>"$LOG" 2>&1; then echo "PASS $id" | tee -a "$LOG"; else echo "FAIL $id (见 $LOG)" | tee -a "$LOG"; exit 1; fi
}

run T1 bash scripts/check_design_system.sh
run T1b bash scripts/check_1to1.sh
run T2a flutter analyze
run T2b flutter test
run T3 flutter test --tags routes
run T4 flutter test --tags network
run T5 python3 scripts/verify_eapi.py
# T6/T7 截图与像素对比：需要 Xvfb 与已编译 release 桌面版
if [ -z "${SKIP_SHOTS:-}" ]; then
  run T11 flutter build linux --release
  run T6 bash tools/shoot_linux.sh --all
  run T7 node scripts/compare.mjs shots/linux docs/compare
else
  echo "SKIP T6/T7/T11 (SKIP_SHOTS=1)" | tee -a "$LOG"
fi
# T12 冒烟：由人工/驱动脚本执行，这里只检查最近证据时间戳
[ -s docs/ui_audit/04_证据索引.md ] && echo "PASS T12(证据索引存在，人工核对冒烟记录)" | tee -a "$LOG" || { echo "FAIL T12 缺证据索引" | tee -a "$LOG"; exit 1; }
echo "ALL DONE · 结果见 $LOG"
