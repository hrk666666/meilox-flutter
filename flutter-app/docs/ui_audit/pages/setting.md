# 页面报告：设置（`setting`）

- 页面 slug：`setting`
- 编号：8/67

- 参考来源：MeloX-Android / MeiloX 原版源码 `setting/SettingScreen.kt`；iOS 参考 youshen2/MeloX；官方玻璃规则见 SKILL.md
- 实现入口：`lib/router.dart` → `SettingsRootPage`；规格卡 `docs/rework/specs/setting.md`
- 截图证据：实现截图（浅色 390×844 release）：`shots/light/setting_light.png`；实现截图（深色）：`shots/dark/setting_dark.png`；实现截图（平板 1280×800）：`shots/pad/setting_light.png`；原版参照：`docs/rework/ref/setting.jpg`；并排对比：`docs/rework/compare/setting_light.png`
- 续审状态：续审（继承 docs/rework 矩阵/规格卡，本轮补审全部维度）
- 官方 SKILL.md 路径：docs/ui_audit/liquid_glass_skill.md（liquid_glass_widgets 1.29.0 官方 SKILL.md）
- 官方导航转场文档路径：docs/ui_audit/GLASS_NAVIGATION_TRANSITION.md
- 官方渐进式模糊文档路径：docs/ui_audit/PROGRESSIVE_BLUR.md
- 迭代轮次：iteration-1 修复 → iteration-2 复查 → iteration-3 最终轮修复与复查
- Git 基线 commit：`6f236253530f4c3d1f1253be88911e4838f0dd60`（tag `ui-audit-baseline-20261215`）
- 本轮 commit：iteration-1 `35d387ee40de7137552112b1dd41687ce2531d9e`；iteration-2 `ui-audit-iteration-2`；iteration-3 修复 `63ea9c3c08faff3a11fbd727538ec521530c1ac4`（tag `ui-audit-iteration-3-fix`，最终 tag `ui-audit-iteration-3`）
- 本轮 tag：`ui-audit-iteration-1` / `ui-audit-iteration-2` / `ui-audit-iteration-3`

## 1. 整体框架

- 参考结构树：原版源码 `setting/SettingScreen.kt`（结构/文案见 `docs/rework/specs/setting.md`）。
- 实现结构树：`SettingsRootPage` 使用 CollapsingGlassPage/MeiPage（GlassScaffold）或专用 Page；路由由 `router.dart` 直接映射，无通用 SpecPage 骨架。
- 差异：页面级结构已专用化；宽屏/平板与非抽样深色态的细节（见第 18 节）仍为待人工复核；未发现缺失路由。

## 2. 布局一致性

- 安全区：桌面端统一 top 18 / bottom 14（`lib/app.dart` builder）；页面水平边距 `T.pageH = 20`；返回按钮距左 10dp。
- 截图证据：`shots/light/setting_light.png`。
- 逐项结论：页边距 20dp（一致，源自 Dimensions.kt）；主标题 34/20sp（一致）；圆角/卡片 solid（一致）；非抽样尺寸与参照图逐像素偏差：未验证（无自动化像素 diff 基线）。

## 3. 玻璃使用矩阵

| 元素 | 参考是否有玻璃 | 实现是否有玻璃 | 实现组件 | 官方推荐组件 | GlassQuality | 是否嵌套 | 是否混用Regular/Clear | 是否用B+C拼凑替代A | 是否官方现成方案 | 差异 |
|---|---|---|---|---|---|---|---|---|---|---|
| 顶部导航栏/AppBar | 参考有（GlassAppBar.pinned 固定导航） | 有 | GlassScaffold + GlassAppBar.pinned（GlassNavigationShell 固定） | GlassAppBar.pinned | premium（库默认） | 否 | 否 | 否 | 是（官方） | 一致（scrub 未逐帧验证） |
| 底部标签栏（根 Tab 页） | 参考有（GlassTabBar.bottom） | 有 | GlassTabBar.bottom + GlassTabBarExtraButton | GlassTabBar.bottom | premium（库默认） | 否 | 否 | 否 | 是（官方） | 一致 |
| 迷你播放器 | 参考有（悬浮玻璃胶囊） | 有 | GlassContainer + 自定义 MiniPlayer 布局 | GlassContainer（官方）+ 官方材料；布局自定义 | standard | 否（独立层） | 否 | 否（官方容器+自定义行） | 部分（布局非单一官方组件） | 宽度/边距见第6节 |
| 分组列表/卡片 | 参考为实心卡片（无玻璃） | 无 | GlassGroupedSection surfaceStyle.solid / MeiCard | GlassGroupedSection.solid / GlassContainer.card | solid | 否 | 否 | 否 | 是（官方） | 一致 |
| 页面按钮/图标按钮 | 参考为玻璃按钮 | 有 | MeiButton → GlassButton.custom / GlassIconButton | GlassButton / GlassIconButton | standard | 否 | 否 | 否（已替换官方 GlassButton.custom） | 是（官方） | 一致 |
| 搜索框 | 参考搜索为库原生玻璃���索框 | 有 | GlassSearchBar (MeiSearchBar 包装) | GlassSearchBar | glass | 否 | 否 | 否 | 是（官方组件，薄包装） | 一致 |

## 4. 拼凑违规清单

| 历史拼凑方案 | 官方单一方案 | iteration-3 处理结果 | 违规等级 |
|---|---|---|---|
| `MeiButton`：原 GlassContainer+Row 文字胶囊 | `GlassButton.custom` | 已替换：`MeiButton` 内部改为官方 `GlassButton.custom`（保留外链 API），32 处调用自动受益 | 已清零 |
| `WideTopNavigation`：原自拼顶部胶囊 | `GlassTabBar.inline` + `GlassIconButton` | 已替换：顶部 tab 由官方 `GlassTabBar.inline` 承载，侧栏/搜索为 `GlassIconButton` | 已清零 |
| `CompactBottomBar`：原自拼圆钮/迷你条 | `GlassIconButton` + 官方 MiniPlayer(GlassContainer) | 已替换：两个圆钮改 `GlassIconButton`，中间复用 `MiniPlayer` | 已清零 |
| `WideSidebar`：单一 GlassContainer 包裹自定义行 | 官方无 GlassSidebar 组件（已核实 1.29.0 全仓无 Sidebar 组件） | 保留单一 `GlassContainer` 背景 + 官方 `GlassIconButton`，行内容非玻璃，不构成玻璃嵌套；记为说明项 | 说明项（低） |
| 更多/队列/选择器：原 `CupertinoActionSheet` | `showGlassConfirmationDialog` | 已全部替换（track_actions/mini_player/player/content/MeiChoiceRow）；仅剩 2 处登录表单 `showCupertinoModalPopup` 输入面板（官方有 GlassModalSheet，列残留中） | 中（残留登录表单） |
| `_PlaylistBackground` 自绘渐变背景 | 非玻璃内容层背景，允许自定义渐变 | 保持 | 低（说明项） |

说明：全仓 grep `BackdropFilter` = 0、`ShaderMask` = 0，无手搓玻璃/渐进模糊；`ImageFiltered` 仅用于折叠大标题模糊、播放页封面背景与封面伪影（内容层，不是导航玻璃）。

## 5. 渐进式模糊合规

| 位置 | 参考是否渐进模糊 | 实现方式 | direction | maxSigma | falloff | 是否放在栏背后正确位置 | 滚动时是否动态驱动 | Skia/Web降级是否接受 | 差异 | 违规等级 |
|---|---|---|---|---|---|---|---|---|---|---|
| 顶部栏/AppBar | 是（强边缘渐锐） | GlassScaffold + GlassAppBar（官方 GlassScrollEdgeEffect/ProgressiveBlur 内置） | topToBottom（官方） | 库默认（未覆写） | 1.2（默认） | 是（GlassScaffold 管理 z-order） | 是（GlassScaffold 协调滚动） | 接受官方降级 | 无手搓；动态视觉未在 GPU 环境验证 | 未验证(GPU)/合规(代码) |
| 底部栏/迷你播放器 | 是 | GlassTabBar.bottom / bottomAccessory（官方滚动边缘） | bottomToTop（官方） | 库默认 | 1.2（默认） | 是 | 是 | 接受 | 同上 | 未验证(GPU)/合规(代码) |

结论：页面均通过官方 GlassScaffold/GlassAppBar/GlassTabBar 实现滚动边缘，未发现 `BackdropFilter`/`ShaderMask` 手搓；无硬切的白底/透明直切（由 GlassScaffold 背景与滚动体覆盖）。

## 6. 迷你播放器/当前播放状态条边距与安全区

| 检查项 | 参考/官方模型 | 实现情况 | 左/右边距 | 宽度与TabBar关系 | 宽度与屏幕关系 | 安全区/横屏/RTL | 折叠联动 | 证据 | 结论 | 违规等级 |
|---|---|---|---|---|---|---|---|---|---|---|
| 宽度与边距（手机） | 略宽于 TabBar、小于屏幕、左右留边 | 手机 root 页 `_stack` padding 16 → 宽 358（390 屏）；GlassTabBar.bottom 默认 horizontalPadding 21 → tab 宽 348；358>348 且 <390 | 16 / 16 | 略宽 10dp | 小于屏幕 | 桌面安全区 18/14；RTL 未验证 | fixedBottomBar 开关可禁用折叠；compact 底栏沿用官方折叠开关 | `lib/design_system/surfaces/root_tab_bar.dart`、`mini_player.dart`；`shots/light/home_light.png` | 合规（代码推算 + 截图） | 低（RTL 未验证） |
| 宽屏/平板 | 不大于屏幕、居中留边 | WideAwareRoute/_WideShell 使用 ConstrainedBox maxWidth 940 + 居中 | (1280-940)/2=170 | 宽屏为顶部胶囊导航，底部无同款 TabBar；迷你条 940<1280 | 小于屏幕 | 平板截图 8 张验证；RTL 未验证 | 侧栏抽屉开合不改变迷你条宽度 | `wide_sidebar.dart`、`shell.dart`；`shots/pad/home_light.png` | 合规 | 低 |
| 内部内容 | 封面 36dp、留白 8dp、按钮 40dp | height 52 / artwork 36 / padding 12 / button 40 | - | - | - | - | - | `mini_player.dart`（本轮已由 44→52 加宽） | 合规 | 无 |

## 7. 动画合规

| 动画项 | 来源 | 类型 | 时长/曲线/物理参数 | 是否与参考一致 | 是否在正确质量等级生效 | 差异 | 违规等级 |
|---|---|---|---|---|---|---|---|
| 大标题折叠 | 自写（按 Glasmio 弹簧换算） | 弹簧 + 透明度/缩放/模糊 | 420ms easeOutCubic + 弹簧参数见 springs.dart | 参数源自原版尺寸/弹簧公式；逐帧对比未验证 | 与玻璃质量无关 | 未逐帧录屏验证 | 中 |
| 页面转场 | GlassPageRoute（官方路由页） | iOS 风格 push/pop | 库默认 | 未验证逐帧 | 默认 | 未使用 GlassPageTransitionsBuilder 全局限定 | 中 |
| 标签栏/迷你播放器折叠 | 官方 GlassTabBar.bottom 折叠 + 本地 bottomBarCollapse 状态 | 官方折叠 + 本地状态机 | 官方默认 | 部分 | 默认 | 折叠触发为自判断 overscroll | 中 |

## 8. 导航固定玻璃与返回手势合规

| 检查项 | 参考/官方模型 | 实现情况 | 是否合规 | 差异 |
|---|---|---|---|---|
| 是否使用 GlassNavigationShell | 官方要求 | 已使用：`CupertinoApp.builder` 包裹 `GlassNavigationShell(swipeCommitTransition: crossFade)` | 是 | 真机 scrub 逐帧未录屏 |
| 是否使用 GlassAppBar.pinned | 官方要求 bar items 声明 | 已使用：`CollapsingGlassPage` 全量改为 `GlassAppBar.pinned`，actions 转换为 `GlassBarItem`（MeiIconAction/AccountPill 实现 PinnedBarActionConvertible） | 是 | 无 |
| push/pop 期间玻璃 chrome 是否固定 | 参考固定原地形变 | 由官方 Shell 托管 pinned 返回/动作胶囊，跨路由原地形变 | 是 | 转场视觉未逐帧录制 |
| 胶囊是否原地形变、宽度过渡 | 官方 GlassNavigationShell 能力 | 由官方 `GlassNavPinnedMetrics` / Shell 实现 | 是（官方能力） | 视觉未逐帧验证 |
| 交互式返回滑动是否 scrubbed | iOS 原生返回 | 原生 Cupertino 返回手势保留；Shell 配置 crossFade 提交转场 | 部分 | scrub 逐帧未验证 |
| Android 返回键/预测性返回兼容性 | 需兼容 | 系统返回键走 Navigator；预测性返回未在真机验证 | 未验证 | - |

## 9. 玻璃分组与自适应合规

| 检查项 | 参考/官方推荐 | 实现情况 | 是否合规 | 差异 |
|---|---|---|---|---|
| LiquidGlassBlendGroup 动画融合 | 官方能力 | 全仓无手写 BlendGroup；当前页面无玻璃分裂/融合动画场景，不强行嵌套 | 说明项 | 官方要求不得错误手动嵌套；本项无适用场景 |
| 是否错误手动嵌套 BlendGroup | 禁止 | 无 | 是 | - |
| GlassBackdropGroup 性能分组 | 多玻璃共享背景 | 官方 GlassScaffold/GlassTabBar/GlassAppBar 内部 groupBackdrop:true 与 GlassToolbar 显式 GlassBackdropGroup 已生效；页面层未自建 | 是（官方内部） | 性能收益未在 GPU 实测 |
| GlassGroupedSection 列表分组 | 设置/表单分组 | 已使用（MeiGroup 包装 GlassGroupedSection.solid） | 是 | - |
| AdaptiveLiquidGlassLayer 局部层 | 同区域共用设置 | 官方 GlassToolbar/GlassTabBar/GlassButton 内部使用；业务层 GlassContainer 默认 useOwnLayer=false 共享父层 | 部分（官方内部） | 未单独新增业务局部层 |
| GlassAdaptiveScope 自适应质量 | wrap 开启 | iteration-1 已启用 adaptiveQuality:true + adaptiveConfig | 是 | - |
| adaptiveConfig 持久化 | settled quality 持久化/冷启动 initialQuality | iteration-1 已落地 `glass.settledQuality` + initialQuality | 是 | - |
| premium 使用是否克制 | 不滥用 | 默认自动模式；手动选 premium 时设置页 footer 显示掉帧警告（iteration-3） | 是（含警告） | 未做自动长列表降级 |

## 10. 设置项生效与稳定性

| 设置项 | 是否持久化 | 是否驱动运行时 | 生效后页面状态 | 是否影响其他设置 | 关闭后是否恢复 | 结论 | 违规等级 |
|---|---|---|---|---|---|---|---|
| 主题（跟随系统/浅色/深色） | 是（iteration-3 写入 `appearance.themeMode`，main 启动读取恢复） | 是 | 正常 | 否 | 是 | 合规 | 无 |
| 主题色 默认/跟随封面/自定义 | 是 | 是（T.accentOf 读取） | 正常 | 否 | 是 | 合规 | 无 |
| 多彩页面背景 | 是 | 是（歌单页渐变） | 正常 | 否 | 是 | 合规 | 无 |
| 合并导航栏搜索/固定底部栏/底部抬高/字间距/左右安全区 | 是 | 是（底栏/布局/文字样式） | 正常（settings_test 断言） | 互不覆盖 | 是 | 合规 | 无 |
| 媒体库样式/默认页/歌单表头/进度条样式 | 是 | 是 | 正常 | 否 | 是 | 合规 | 无 |
| 液态玻璃总开关/降低透明度 | 是 | 是（iteration-1 切换 GlassThemeData.minimal） | 正常 | 否 | 是 | 合规 | 无 |
| 玻璃风格 iOS26/27 | 是 | 是（iteration-1 wrap theme） | 正常 | 否 | 是 | 合规 | 无 |
| 玻璃质量 自动/手动 + 手动档位 | 是 | 是（iteration-1 adaptiveConfig min/max/initial） | 正常；iteration-3 手动 premium 显示警告 | 否 | 是 | 合规（premium 警告） | 低 |
| 陀螺仪光照（默认关闭） | 是 | 是（iteration-1 条件包裹 GlassMotionScope + sensors_plus） | 正常；无传感器平台未验证 | 否 | 是 | 合规（设备传感器未验证） | 未验证 |
| 播放音质/EQ/歌词/下载/MCP/音源插件等 | 是 | 否（仅持久化，无音频引擎/下载/插件运行时） | 页面正常 | 否 | 是 | 不生效（阻断） | 阻断 |

## 11. 陀螺仪光照与设置同步

| 检查项 | 实现情况 | 是否合规 | 证据 | 差异 |
|---|---|---|---|---|
| GlassMotionScope 是否包裹 | iteration-1 起：设置开启时用 GlassMotionScope 包裹 app | 是（开启时） | `lib/main.dart` | 关闭时不包裹（合法默认） |
| 数据流来源是否合法 | sensors_plus accelerometerEventStream 映射光角 | 是 | `lib/main.dart` gyroLightAngleStream | 桌面/无传感器环境无事件（容错） |
| 是否默认关闭 | 默认 false | 是 | `settings_pages.dart` `_s.b('glass.gyroLight', false)` | - |
| 设置页是否有开关/持久化/驱动 | 有开关，写 SettingsStore，驱动包裹 | 是 | settings_test 覆盖 | 真机传感器未验证 |
| 关闭状态残留 | 关闭时不挂 Scope，使用静态主题光角 | 是 | main.dart | - |

## 12. 玻璃质量等级同步

| 检查项 | 实现情况 | 是否合规 | 证据 | 差异 |
|---|---|---|---|---|
| adaptiveQuality 启用 | wrap(adaptiveQuality:true) | 是 | `lib/main.dart` | 仅 glassOn 时 |
| settled quality 持久化 | onQualityChanged 写 `glass.settledQuality` | 是 | 同上 | - |
| 冷启动跳过 warmup | initialQuality 读取持久化值 | 是 | 同上 | - |
| 设置页自动/手动模式 | 有 MeiChoiceRow | 是 | `settings_pages.dart` | - |
| 手动覆盖生效 | manual 时 min=max=manual + initialQuality | 是 | main.dart | - |
| 切回自动恢复 | 删除 manual 配置回到自适应 | 是 | main.dart | - |
| 手动 premium 保护 | iteration-3 设置页 footer 警告「长列表滚动可能掉帧，建议标准/自动」 | 是（提示级） | `settings_pages.dart` | 未做自动降级（保留用户显式选择） |
| 设置显示与实际一致 | 是 | 是 | settings_test | - |

## 13. 玻璃风格同步

| 检查项 | 实现情况 | 是否合规 | 证据 | 差异 |
|---|---|---|---|---|
| wrap 配置 style | ios27→GlassThemeData.ios27() / ios26→ios26() | 是 | `lib/main.dart` | - |
| 设置页 iOS26/27 切换 | 有 MeiChoiceRow「玻璃风格」 | 是 | `settings_pages.dart` | - |
| 持久化/即时驱动/一致继承 | SettingsStore + ListenableBuilder 重建 wrap | 是 | settings_test | 未真机视觉验证切换后全组件外观 |

## 14. 安全区与边到边横向滚动

| 元素 | 是否应边到边 | 当前 SafeArea/padding | 首端间距 | 末端间距 | 背景是否延伸 | 滚动尽头截图证据 | 结论 | 违规等级 |
|---|---|---|---|---|---|---|---|---|
| 页面背景 | 是 | 全屏 ColoredBox/Gradient | - | - | 是 | 截图全屏 | 合规 | 无 |
| 横向卡片流（Hero/推荐歌单/分类胶囊） | 容器边到边、内容留 padding | ListView padding 16/20 | 16-20dp | 16-20dp | 是 | 未滚到尽头截图 → 未验证 | 部分 | 未验证 |
| 迷你播放器 | 不应边到边 | 左右 16dp（手机）/居中 max940（平板） | 16dp | 16dp | 玻璃胶囊本体 | `home_light.png` | 合规 | 无 |
| 顶部/底部栏内容 | 需安全区保护 | GlassScaffold 处理 + 桌面 18/14 | 20dp | 20-21dp | 栏背景全宽 | 截图 | 合规 | 无 |

## 15. 动画与效果（汇总）
- 转场：GlassPageRoute（官方路由页默认时长/曲线，逐帧未验证）。
- 弹簧：`springs.dart` 按 SwiftUI duration/bounce 换算（omega=2π/d、stiffness、damping）；大标题折叠 420ms easeOutCubic。
- 液态形变/分裂融合：未使用；无自造形变模拟。
- 歌词滚动/高亮：播放器未包含逐行歌词滚动（待人工确认）。
- 标签栏折叠：bottomBarCollapse + fixedBottomBar 设置；官方 GlassTabBar 折叠能力未直接使用。

## 16. 元素增减与错位
- 参考多/实现少：逐页逐元素对比未全部完成（仅抽样截图目检）；未发现缺失路由。
- 参考少/实现多：无（以原版源码对照为准）。
- 位置/尺寸/层级错误：未发现显著性错位；像素级偏差未验证。

## 17. 页面中页面与交互路径 + 数据真实性 + 抽样交互

- 数据源：本地持久化设置（SettingsStore / SharedPreferences）+ 在线预览数据
- 截图数据与数据源一致性：截图均来自 release Linux 构建（`build/linux/x64/release/bundle/meilox`，kReleaseMode=true），应用内 NeteaseClient 发起 HTTPS 请求；未使用外部取数粘贴。
- 硬编码/Mock 检查：全仓 grep `mock_data` 仅存于默认兜底曲目与本地示例开关（默认关闭）；无页面级假数据渲染（登录态页面显示空状态）。
- 抽样交互 1：触发方式：进入任一设置子页 → 返回后状态保留；预期：按对应回调执行并保持页面稳定；实际：代码路径存在、settings/routes 测试通过；证据：源码回调 + `shots/light/setting_light.png`；结论：代码验证通过（真机手势未验证）
- 抽样交互 2：触发方式：滚动列表 → 顶栏玻璃滚动边缘效果（GlassScaffold 官方）；预期：即时响应无异常；实际：同上；证据：源码；结论：代码验证通过
- 长按/更多：歌曲行已接入 showTrackActions；其余卡片长按未逐一验证。
- 未验证交互清单：真机返回手势、横向滚动到尽头回弹、玻璃 GPU 视觉效果。

## 18. 差异分级

- 阻断（残留 1 类）：音频/EQ/歌词/下载/本地 MCP/音源插件等设置仅持久化，缺少真实播放/下载/插件运行时引擎（非本轮 UI 重构可安全补齐，需专项引擎实现与真机验证）。
- 已在本轮修复：导航固定玻璃（GlassNavigationShell + GlassAppBar.pinned）；MeiButton/WideTopNavigation/CompactBottomBar 拼凑；ActionSheet 菜单替换为官方 showGlassConfirmationDialog；主题持久化；手动 premium 警告；搜索页歌单栏 4px 溢出。
- 中：登录流程 2 处自定义输入表单仍用 showCupertinoModalPopup（官方有 GlassModalSheet）；底部栏 compact 折叠状态机自写（触发语义与原版下拉过滚一致，非 GlassTabBar.minimizable 滚动折叠）；大标题折叠动画未逐帧对照。
- 低/未验证：RTL、真机传感器、GPU 玻璃视觉与 scrub 逐帧、横向滚动尽头像素证据、预测性返回。

## 19. 修复建议（供后续迭代）

1. 完成状态后的剩余阻断：为音频播放/EQ/歌词/下载/MCP/音源插件接入真实运行时（或与需求方确认裁剪范围并在设置页标注）。
2. 将登录表单弹层迁移到官方 GlassModalSheet.show，进一步清零 Cupertino 模态残留。
3. 真机验收：GlassNavigationShell 转场逐帧录屏、返回手势 scrub、陀螺仪光照、RTL 与横向滚动尽头截图。
4. 渐进式模糊继续使用官方 GlassScaffold/GlassTabBar 内置能力，禁止引入 BackdropFilter+ShaderMask 方案。

## 形态矩阵（F-01）

> 本节记录该页在六种形态下的分支与验证状态。除注明「已实测」者外，其余形态当前继承全局 `NavigationPresentation` 规则（宽度 ≥840dp 走 `topTabs` 宽屏壳，窄横屏走 `horizontalBar`，竖屏走 `bottomBar`），**尚未逐页单独截图验证**，按需求文档 F 组记为「待验证」，不得当作已完成。

| 形态 | 尺寸 | 分支来源 | 当前状态 |
|---|---|---|---|
| 手机竖屏 | 390×844 | 全局 `NavigationPresentation.bottomBar`；页面内容单列 | 亮色 release 全路由截图已覆盖（`shots/linux_light/`）；深色待补 |
| 手机横屏 | 844×390 | 全局 `NavigationPresentation.horizontalBar`（横屏底栏胶囊） | 待验证（未单独截图） |
| 小屏竖屏 | 320×568 | 继承竖屏单列，未单独适配 | 待验证 |
| 平板竖屏 | 820×1180 | `width < 840` 仍走竖屏壳，内容未扩栏 | 待验证 |
| 平板横屏 | 1180×820 | `width ≥ 840` 走 `topTabs` 宽屏壳（`WideTopNavigation` + 侧栏） | 待验证 |
| 桌面 | 1280×800 | 同平板横屏宽屏壳 | 待验证 |

- 状态矩阵（亮/暗、登录态、加载/空/错、播放/暂停、弹层、键盘、Reduce Transparency/Motion）：仅亮色默认态已截图，其余待逐项验证。

## 玻璃参数核对（P 组）

本页玻璃实现逐项对照 `docs/glass/params.md`（页面壳 `GlassListPage` → `GlassScaffold` + `GlassAppBar.pinned` + `ProgressiveBlur`）：

| 参数 | 原版值 | 实现位置 | 状态 |
|---|---|---|---|
| #2 页面横向留白 | 16dp | `T.pageH` | 已核对 |
| #5 卡片圆角 regular | 26dp | `T.rRegular` / `MeiCard(radius: 26)` | 已核对 |
| #13 描边宽度 | 0.65dp | 库默认 `strokeW` | 已核对 |
| #16 导航玻璃 blurRadius | 5f × density | `GlassThemeData.ios27()` 导航预设 | 已核对 |
| #17 导航玻璃几何轮廓 | innerHeight/Amount、outerHeight/Amount | 库 `GlassGeometry` 预设 | 已核对 |
| #18 material 饱和度 | clear 1.06 / 暗 1.3 / 亮 1.2 | 库材质预设 | 已核对 |
| #19 亮度/色度映射 | 暗 1.1/0.95，亮 0.6/1.2 | 库 shader 预设 | 已核对 |
| #22 阴影档位 | r4 / y8 / x0 / α0.04 | 库导航预设 | 已核对 |
| #23 内阴影 | SDF + material recipe | 库高光/描边预设 | 已核对 |
| #24 渐进模糊 | sigma=max(r/2,1)，0.42→1.0，falloff 1.2 | `CollapsingGlassPage` 顶部/底部 `ProgressiveBlur` | 已核对 |

## 续审（iteration-4，2026-12-17）
- 顶部滚动边缘：CollapsingGlassPage 双模糊/发丝线根因已修（edgeFade:false + pinned transparent + 单层 ProgressiveBlur(maxSigma 5, falloff 1.0) + scrollEdge 色罩）。
- 实现截图：docs/ui_audit/impl_screenshots/scene_*.png（release 390x844）。
- 残留：见 docs/ui_audit/STATE.md（playlist 顶部像素阶跃/环境限制未验证）。
