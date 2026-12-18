## `local_music` — 本地音乐
- 原版入口：`local/LocalMusicScreen.kt`（合计 151 行）
- Flutter 实现：`LocalMusicPage`（`lib/router.dart` 直接映射，无通用骨架）
- 参照图：无原版截图（以源码为准）
- 截图证据：light=shots/light/local_music_light.png；dark=缺失；pad=缺失
- 原版文案（从源码提取）：“本地音乐”、“歌曲”、“${localSongs.size} 首”、“全部歌曲”、“浏览所有本地歌曲”、“艺术家”、“${artists.size} 位艺术家”、“专辑”、“${albums.size} 张专辑”、“文件夹”、“${folders.size} 个文件夹”
- 验收：G1 通过（独立页面）；G2 见页面数据源；G3 本卡；G4 截图待补；G5 交互在页面内实现（点击/开关/分段/弹窗）；G6 沿用 springs.dart；G7 本表。
