## `setting/equalizer` — 均衡器
- 原版入口：`setting/EqualizerSettings.kt`（合计 219 行）
- Flutter 实现：`EqualizerSettingsPage`（`lib/router.dart` 直接映射，无通用骨架）
- 参照图：无原版截图（以源码为准）
- 截图证据：light=缺失；dark=缺失；pad=缺失
- 原版文案（从源码提取）：“10 段均衡器”、“重置”、“启用均衡器”、“直接处理 Media3 PCM 输出，AutoMix 同样生效。”、“预设”、“前级增益”、“平直”、“原声”、“低音增强”、“古典”、“舞曲”、“电子”、“嘻哈”、“爵士”、“流行”、“摇滚”
- 验收：G1 通过（独立页面）；G2 见页面数据源；G3 本卡；G4 截图待补；G5 交互在页面内实现（点击/开关/分段/弹窗）；G6 沿用 springs.dart；G7 本表。
