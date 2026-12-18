## `search_result` — 搜索结果
- 原版入口：`search/SearchResultScreen.kt`（合计 236 行）
- Flutter 实现：`SearchResultPage`（`lib/router.dart` 直接映射，无通用骨架）
- 参照图：`ref/search_result.jpg`
- 截图证据：light=shots/light/search_result_light.png；dark=shots/dark/search_result_dark.png；pad=shots/pad/search_result_light.png
- 原版文案（从源码提取）：“搜索详情”、“搜索”、“取消”、“%1$d 首歌曲”、“加载失败：%1$s”、“暂无搜索结果”、“搜索: $submittedQuery”、“此音源不支持搜索”
- 验收：G1 通过（独立页面）；G2 见页面数据源；G3 本卡；G4 三形态截图已产出；G5 交互在页面内实现（点击/开关/分段/弹窗）；G6 沿用 springs.dart；G7 本表。
