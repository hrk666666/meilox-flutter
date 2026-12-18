## `account/listening_stats` — 听歌统计
- 原版入口：`account/ListeningStatsScreen.kt`（合计 505 行）
- Flutter 实现：`AccountListeningStatsPage`（`lib/router.dart` 直接映射，无通用骨架）
- 参照图：`ref/account_listening_stats.jpg`
- 截图证据：light=shots/light/account_listening_stats_light.png；dark=缺失；pad=缺失
- 原版文案（从源码提取）：“听歌足迹”、“累计收听”、“关于听歌足迹”、“刷新”、“周”、“月”、“年”、“上一周期”、“收听时长”、“最新”、“下一周期”、“暂时无法加载听歌足迹”、“检查网络后再试一次。”、“重试”、“暂不可用”、“正在更新…”
- 验收：G1 通过（独立页面）；G2 见页面数据源；G3 本卡；G4 截图待补；G5 交互在页面内实现（点击/开关/分段/弹窗）；G6 沿用 springs.dart；G7 本表。
