## `library` — 媒体库
- 原版入口：`main/library/LibraryScreen.kt,main/library/component/LibraryMobileLayout.kt,main/library/component/BentoDashboard.kt`（合计 1411 行）
- Flutter 实现：`LibraryPage`（`lib/router.dart` 直接映射，无通用骨架）
- 参照图：`ref/library.jpg`
- 截图证据：light=shots/light/library_light.png；dark=shots/dark/library_dark.png；pad=shots/pad/library_light.png
- 原版文案（从源码提取）：“媒体库”、“关注歌手”、“此音源暂不支持这项功能”、“收藏歌曲”、“搜索”、“取消”、“播放全部”、“心动模式”、“暂无搜索结果”、“暂无收藏歌曲”、“全部”、“我创建的”、“我收藏的”、“我的听歌排行”、“还没有创建歌单”、“还没有收藏歌单”
- 验收：G1 通过（独立页面）；G2 见页面数据源；G3 本卡；G4 三形态截图已产出；G5 交互在页面内实现（点击/开关/分段/弹窗）；G6 沿用 springs.dart；G7 本表。
