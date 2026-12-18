## `find_music` — 发现
- 原版入口：`main/findmusic/FindMusicScreen.kt,source/SourceBrowseScreen.kt`（合计 1469 行）
- Flutter 实现：`ExplorePage`（`lib/router.dart` 直接映射，无通用骨架）
- 参照图：`ref/find_music.jpg`
- 截图证据：light=shots/light/find_music_light.png；dark=shots/dark/find_music_dark.png；pad=shots/pad/find_music_light.png
- 原版文案（从源码提取）：“发现”、“暂无推荐内容”、“暂无发现内容”、“内容加载失败”、“切换音源”、“内容分类”、“媒体库”、“关注歌手”、“下载”、“登录以同步音乐库”、“我喜欢的音乐”、“暂无搜索结果”、“上传”、“清空历史”、“搜索”、“取消”
- 验收：G1 通过（独立页面）；G2 见页面数据源；G3 本卡；G4 三形态截图已产出；G5 交互在页面内实现（点击/开关/分段/弹窗）；G6 沿用 springs.dart；G7 本表。
