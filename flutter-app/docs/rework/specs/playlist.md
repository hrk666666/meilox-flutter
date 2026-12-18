## `playlist` — 歌单
- 原版入口：`source/SourceContentScreen.kt,playlist/component/PlaylistHeader.kt,playlist/component/PlaylistTrackList.kt`（合计 2262 行）
- Flutter 实现：`PlaylistPage`（`lib/router.dart` 直接映射，无通用骨架）
- 参照图：`ref/playlist.jpg`
- 截图证据：light=shots/light/playlist_light.png；dark=shots/dark/playlist_dark.png；pad=shots/pad/playlist_light.png
- 原版文案（从源码提取）：“更多操作”、“我喜欢的音乐”、“歌单”、“专辑”、“歌手名称”、“歌曲”、“已添加 %1$d 项到下载队列”、“内容加载失败”、“登录”、“重试”、“下载全部（%1$d 首）”、“取消收藏歌单”、“收藏歌单”、“取消收藏专辑”、“收藏专辑”、“编辑顺序”
- 验收：G1 通过（独立页面）；G2 见页面数据源；G3 本卡；G4 三形态截图已产出；G5 交互在页面内实现（点击/开关/分段/弹窗）；G6 沿用 springs.dart；G7 本表。
