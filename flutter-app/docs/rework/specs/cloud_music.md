## `cloud_music` — 云盘
- 原版入口：`cloud/CloudMusicScreen.kt`（合计 485 行）
- Flutter 实现：`CloudMusicPage`（`lib/router.dart` 直接映射，无通用骨架）
- 参照图：无原版截图（以源码为准）
- 截图证据：light=shots/light/cloud_music_light.png；dark=缺失；pad=缺失
- 原版文案（从源码提取）：“云盘”、“已使用 %1$s，共 %2$s”、“上传”、“刷新”、“正在上传 · %1$d%%”、“云盘里还没有歌曲”、“歌曲暂不可用”、“删除”、“重试”
- 验收：G1 通过（独立页面）；G2 见页面数据源；G3 本卡；G4 截图待补；G5 交互在页面内实现（点击/开关/分段/弹窗）；G6 沿用 springs.dart；G7 本表。
