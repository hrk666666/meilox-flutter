## `setting/sources` — 音源管理
- 原版入口：`source/SourceManagementScreen.kt`（合计 719 行）
- Flutter 实现：`SourceManagementPage`（`lib/router.dart` 直接映射，无通用骨架）
- 参照图：`ref/setting_sources.jpg`
- 截图证据：light=shots/light/setting_sources_light.png；dark=缺失；pad=缺失
- 原版文案（从源码提取）：“插件市场”、“音源管理”、“刷新插件市场”、“检查更新”、“部分插件暂时无法加载”、“暂无可用插件”、“MeiloX 官方”、“第三方”、“保存配置”、“从文件更新”、“从链接更新”、“移除音源”、“版本”、“更新至 %1$s”、“状态”、“插件执行失败，可停用后重新启用”
- 验收：G1 通过（独立页面）；G2 见页面数据源；G3 本卡；G4 截图待补；G5 交互在页面内实现（点击/开关/分段/弹窗）；G6 沿用 springs.dart；G7 本表。
