## `local_songs` — 本地歌曲
- 原版入口：`local/LocalSongListScreen.kt`（合计 403 行）
- Flutter 实现：`LocalSongListPage`（`lib/router.dart` 直接映射，无通用骨架）
- 参照图：无原版截图（以源码为准）
- 截图证据：light=缺失；dark=缺失；pad=缺失
- 原版文案（从源码提取）：“复制歌手名”、“复制专辑名”、“${songs.size} 首”、“播放全部”、“0 分钟”、“${hours} 小时 ${minutes} 分钟”、“${minutes} 分钟”
- 验收：G1 通过（独立页面）；G2 见页面数据源；G3 本卡；G4 截图待补；G5 交互在页面内实现（点击/开关/分段/弹窗）；G6 沿用 springs.dart；G7 本表。
