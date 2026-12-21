#!/usr/bin/env bash
# 1:1 门禁（对应 docs/任务摘要与验收需求.md 的 S/G/P/B/D 组规则）
# 任何一项 FAIL 退出码非 0。只读检查，不改文件。
set -uo pipefail
cd "$(dirname "$0")/.."
FAIL=0
say() { printf '%s\n' "$*"; }
fail() { say "FAIL  $*"; FAIL=1; }
pass() { say "PASS  $*"; }

# ---- G-05 禁用废弃/内部 API ----
if grep -rnE "GlassBottomBar|GlassSearchableBottomBar|LiquidGlass\(" lib --include=*.dart >/tmp/g05.txt; then
  fail "G-05 出现废弃/内部 API：$(head -5 /tmp/g05.txt)"; else pass "G-05 无废弃 API"; fi

# ---- G-02 导出的玻璃符号必须覆盖必需清单 ----
need="GlassScaffold GlassAppBar GlassTabBar GlassNavigationShell GlassModalSheet GlassDialog GlassMenu GlassPullDownButton GlassPopover GlassToast GlassMorphAnchor GlassMorphController GlassMorphTrigger GlassMaterialize GlassContainer GlassGroupedSection GlassListTile GlassButton GlassIconButton GlassSegmentedControl GlassSlider GlassSwitch GlassTextField GlassSearchBar ProgressiveBlur GlassSurfaceStyle GlassBackdropGroup"
miss=""
for s in $need; do grep -q "[[:space:]]$s[,)]\?$" lib/design_system/design_system.dart || grep -q "\b$s\b" lib/design_system/design_system.dart || miss="$miss $s"; done
[ -z "$miss" ] && pass "G-02 导出白名单完整" || fail "G-02 design_system.dart 缺导出:$miss"

# ---- S-02 / G-12 页层规范（features 阶段启用；lib/pages 存在时给出计数仅提示） ----
if [ -d lib/features ]; then
  out=$(grep -rn "MeiPage(" lib/features --include=*.dart | grep -vE "/(setting|setting_more|setting_source)/" || true)
  [ -z "$out" ] && pass "S-02 features 无 MeiPage 骨架" || fail "S-02 非设置页仍用 MeiPage: $(echo "$out" | head -3)"
  out=$(grep -rnE "package:liquid_glass_widgets" lib/features --include=*.dart || true)
  [ -z "$out" ] && pass "G-01 features 不直接 import 玻璃库" || fail "G-01 直接 import 库: $(echo "$out" | head -3)"
  out=$(grep -rnE "mock_data|currentContentId|currentTrack\.value\s*=" lib/features --include=*.dart || true)
  [ -z "$out" ] && pass "S-04/D-02 features 无 mock/全局传参" || fail "S-04/D-02: $(echo "$out" | head -3)"
  out=$(grep -rnE "BackdropFilter|ImageFiltered|ImageFilter\.blur|GlassBottomBar|class .*TabBar|class .*BottomBar" lib/features --include=*.dart || true)
  [ -z "$out" ] && pass "G-06/G-07/B-02 features 无自绘替代（官方组件统一由 design_system 封装）" || fail "G-06/G-07/B-02: $(echo "$out" | head -3)"
else
  fail "S-01 尚未建立 lib/features/<feature>/ 结构（页面仍在 lib/pages 聚合文件）"
fi

# ---- P-01/P-02 参数表与选型表必须存在 ----
[ -s docs/glass/params.md ] && pass "P-01 params.md 存在" || fail "P-01 缺 docs/glass/params.md"
[ -s docs/glass/选型表.md ] && pass "G-01 选型表存在" || fail "G-01 缺 docs/glass/选型表.md"

# ---- S-06 67 份页面规格卡 ----
n=$(ls docs/ui_audit/pages/*.md 2>/dev/null | wc -l | tr -d ' ')
[ "$n" -ge 67 ] && pass "S-06 规格卡 $n 份" || fail "S-06 规格卡仅 $n 份（需 67）"

# ---- B-01 每页渐进模糊在规格卡中登记 ----
c=$(grep -l "ProgressiveBlur" docs/ui_audit/pages/*.md 2>/dev/null | wc -l | tr -d ' ')
[ "$c" -ge 67 ] && pass "B-01 渐进模糊登记 $c/67" || fail "B-01 仅 $c 份规格卡登记 ProgressiveBlur"

# ---- G-03 页面层不得出现 glass 卡片（豁免需写进 params.md「豁免」节） ----
if [ -d lib/features ]; then
  out=$(grep -rn "GlassSurfaceStyle.glass" lib/features --include=*.dart || true)
  [ -z "$out" ] && pass "G-03 无 glass 卡片" || fail "G-03 出现 glass 卡片: $(echo "$out" | head -3)"
fi


# ---- I-02 图标必须走上游符号，禁止 cupertino_icons / Material Icons 顶替 ----
if [ -d lib/features ]; then
  out=$(grep -rnE "cupertino_icons|Icons\.[a-z]" lib/features --include=*.dart || true)
  [ -z "$out" ] && pass "I-02 无替代图标" || fail "I-02 features 用了替代图标: $(echo "$out" | head -3)"
  out=$(grep -rnE "Icon\(CupertinoIcons\." lib/features --include=*.dart || true)
  [ -z "$out" ] && pass "I-02 无 CupertinoIcons" || fail "I-02 features 用了 CupertinoIcons: $(echo "$out" | head -3)"
fi
[ -s assets/icons/sf/manifest.json ] && pass "I-01 sf 图标 manifest 存在" || fail "I-01 缺 assets/icons/sf/manifest.json"

# ---- F-01 形态矩阵：每份规格卡必须有 6 形态 ----
if [ -d docs/ui_audit/pages ]; then
  c=0
  for f in docs/ui_audit/pages/*.md; do grep -q "形态矩阵" "$f" && grep -q "844×390" "$f" && grep -q "1280×800" "$f" && c=$((c+1)); done
  [ "$c" -ge 67 ] && pass "F-01 形态矩阵 $c/67" || fail "F-01 仅 $c 份规格卡有完整形态矩阵"
fi

# ---- 7.3 状态文件与证据一致性 ----
if [ -f docs/STATE.md ]; then
  pass "STATE.md 存在"
  for r in $(sed -n '/## done_routes/,/## doing_routes/p' docs/STATE.md | grep -E '^\s*[-*] *[a-z_/]+ *\|' | awk -F'|' '{gsub(/^[ -*]+/,"",$1); gsub(/ /,"",$1); print $1}'); do
    [ -s "docs/ui_audit/pages/$r.md" ] || fail "STATE done 但缺规格卡: $r"
    ls docs/compare/${r}_*.png >/dev/null 2>&1 || fail "STATE done 但缺对比图: $r"
  done
else
  fail "缺 docs/STATE.md"
fi

say "----"
[ "$FAIL" -eq 0 ] && say "ALL PASS" || say "HAS FAIL"
exit "$FAIL"
