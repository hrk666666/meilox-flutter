## `history` — 播放历史
- 原版入口：`history/HistoryScreen.kt`（合计 152 行）
- Flutter 实现：`HistoryPage`（`lib/router.dart` 直接映射，无通用骨架）
- 参照图：无原版截图（以源码为准）
- 截图证据：light=缺失；dark=缺失；pad=缺失
- 原版文案（从源码提取）：“最近播放”、“刷新”、“清空历史”、“加载失败：%1$s”、“暂无播放记录”
- 验收：G1 通过（独立页面）；G2 见页面数据源；G3 本卡；G4 截图待补；G5 交互在页面内实现（点击/开关/分段/弹窗）；G6 沿用 springs.dart；G7 本表。
