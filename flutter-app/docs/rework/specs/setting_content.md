## `setting/content` — 内容设置
- 原版入口：`setting/ContentsSetting.kt`（合计 147 行）
- Flutter 实现：`ContentSettingsPage`（`lib/router.dart` 直接映射，无通用骨架）
- 参照图：无原版截图（以源码为准）
- 截图证据：light=shots/light/setting_content_light.png；dark=缺失；pad=缺失
- 原版文案（从源码提取）：“播客”、“播客发现、订阅与节目”、“下载”、“离线音乐与下载管理”、“云盘”、“网易云盘、上传与容量”、“最近播放”、“本机及账号播放记录”、“内容设置”、“内容模块”、“导航栏”、“拖动排序”、“上移”、“下移”、“打开开关显示标签，拖动右侧手柄调整顺序。首页固定在最前，设置固定在可选标签之后。”
- 验收：G1 通过（独立页面）；G2 见页面数据源；G3 本卡；G4 截图待补；G5 交互在页面内实现（点击/开关/分段/弹窗）；G6 沿用 springs.dart；G7 本表。
