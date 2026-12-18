## `setting/appearance` — 外观
- 原版入口：`setting/AppearanceSettings.kt`（合计 484 行）
- Flutter 实现：`AppearanceSettingsPage`（`lib/router.dart` 直接映射，无通用骨架）
- 参照图：`ref/setting_appearance.jpg`
- 截图证据：light=shots/light/setting_appearance_light.png；dark=shots/dark/setting_appearance_dark.png；pad=shots/pad/setting_appearance_light.png
- 原版文案（从源码提取）：“外观”、“主题”、“跟随系统”、“浅色”、“深色”、“主题色”、“默认”、“跟随封面”、“自定义”、“多彩页面背景”、“适用于歌单、专辑、播客和歌手页面。”、“界面”、“液态玻璃”、“合并导航栏搜索”、“固定底部标签栏”、“滚动页面时，底部标签栏保持展开。”
- 验收：G1 通过（独立页面）；G2 见页面数据源；G3 本卡；G4 三形态截图已产出；G5 交互在页面内实现（点击/开关/分段/弹窗）；G6 沿用 springs.dart；G7 本表。
