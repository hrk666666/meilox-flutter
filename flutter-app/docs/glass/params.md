# 玻璃与尺寸参数 1:1 映射表（P 组）

规则：数值只从 T0 源码取，标注 `文件:行`；Flutter 侧集中在 `lib/design_system/tokens/tokens.dart` 定义同名常量，页面不得内联。
状态标记：`已核对` = 已从源码逐值确认；`待提取` = 源码存在但本轮未闭合（不许猜值填补，必须提取后才可写成实现）。

## 1. 已核对（GlassTokens.kt / Dimensions.kt）

| # | 参数 | 原版值 | 出处 | Flutter 常量 | 状态 |
|---|---|---|---|---|---|
| 1 | glassDiffusion 默认 | `0.5f`（Clear↔Tinted 归一化 0..1） | `glasmio-core/.../GlassTokens.kt:20,32` | `kGlassDiffusion = 0.5` | 已核对 |
| 2 | 页面横向留白 | `16.dp` | `GlassTokens.kt:47` | `pageH = 16` | 已核对 |
| 3 | 卡片组间距 | `20.dp` | `GlassTokens.kt:48` | `cardGroupSpacing = 20` | 已核对 |
| 4 | 圆角 compact | `16.dp` | `GlassTokens.kt:68` | `rCompact = 16` | 已核对 |
| 5 | 圆角 regular | `26.dp` | `GlassTokens.kt:69` | `rRegular = 26` | 已核对 |
| 6 | 圆角 sheet | `38.dp` | `GlassTokens.kt:70` | `rSheet = 38` | 已核对 |
| 7 | 控件高 | `48.dp` | `GlassTokens.kt:71` | `controlH = 48` | 已核对 |
| 8 | 图标按钮 | `44.dp` | `GlassTokens.kt:72` | `iconBtn = 44` | 已核对 |
| 9 | 底栏高 | `64.dp` | `GlassTokens.kt:73` | `bottomBarH = 64` | 已核对 |
| 10 | 分段控件背景（暗） | `Color.White α0.12` | `GlassTokens.kt:76-77` | `segBg(dark)` | 已核对 |
| 11 | 分段控件背景（亮） | `0x1F767680` | `GlassTokens.kt:77` | `segBg(light)` | 已核对 |
| 12 | 弹层分组列表底 α | `0.55f` | `GlassTokens.kt:167` | `sheetGroupedAlpha = 0.55` | 已核对 |
| 13 | 描边宽度 | `0.65.dp` | `glasmio-glass/.../GlassSurface.kt:295` | `strokeW = 0.65` | 已核对 |
| 14 | 导航阴影半径 | `4.dp` | `glasmio-glass/.../NavigationDropShadow.kt:71` | `navShadowR = 4` | 已核对 |
| 15 | 高光模糊 | `width / 2` | `glasmio-glass/.../render/highlight/Highlight.kt:12` | `highlightBlur = w/2` | 已核对 |

## 2. 颜色（亮/暗两套，`GlassTokens.kt:167-201`）

| 语义 | 亮 | 暗 |
|---|---|---|
| accent | `0xFFFF3B30` | `0xFFFF4245` |
| content | `White`/`Black` → 亮为 `Black` | `White` |
| secondaryContent | `Black α0.58` | `0xB2EBEBF5` |
| container | `0xFFF8F8FA α0.64` | `0xFF1C1C1E α0.54` |
| prominentContainer | `accent α0.84` | `accent α0.76` |
| subtleStroke | `White α0.64` | `0x2BFFFFFF` |
| groupedBackground | `0xFFF2F2F6` | `Black` |
| elevatedBackground | `White` | `0xFF1C1C1E` |
| separator | `0xFFE6E6E6` | `0x2BFFFFFF` |
| tertiaryContent | `0x4D3C3C43` | `0x4DEBEBF5` |
| destructive | `0xFFFF383C` | `0xFFFF4245` |

（以上逐值来自 `GlassTokens.kt:157-201`，`defaultGlassColors(isDark)`。）

## 3. 首页/列表关键尺寸（Dimensions.kt，已核对）

| 参数 | 值 | 出处 |
|---|---|---|
| PortraitRecommendCardHeight | `300.dp`（宽 = 高×3/4） | `Dimensions.kt:14-15` |
| RecommendCardCornerRadius | `12.dp` | `:19` |
| HomeSectionSpacing | `24.dp` | `:21` |
| HomeSongCoverCornerRadius | `4.dp`（横屏 5） | `:24,27-28` |
| MiniPlayerHeight | `44.dp`（横屏 64） | `:60-61` |
| AppBarHeight | `64.dp` | `:68` |
| ListItemHeight | `64.dp` | `:70` |
| ThumbnailCornerRadius | `6.dp` | `:83` |
| MiniPlayerArtworkCornerRadius | `5.dp` | `:84` |

## 4. 玻璃管线参数（已核对，2026-12-16 补全）

以下数值于本轮逐项从上游 Glasmio 源码常量读出，闭合 P-02：

| # | 参数 | 原版值 | 出处 | Flutter 侧对应 | 状态 |
|---|---|---|---|---|---|
| 16 | 导航玻璃 blurRadius | `5f * density`（Clear 材质再经 `clearGlassDiffusionBlurRadius` 按 diffusion 归一） | `NavigationGlassFilter.kt:244`；`:120-121` | `GlassThemeData.ios27()` 导航预设 | 已核对 |
| 17 | 导航玻璃几何轮廓（Standard） | blur `5pt`；innerHeight `min(extent*.25, 20)`；innerAmount `min(extent*.5, 60)`；outerHeight `max(16, extent*.2)`；outerAmount `max(16, extent*.25)`；Clear：blur `.75`、inner `18/32.5`、outer `6.25/10` | `NavigationGlassGeometry.kt:40-58` | 库内 `GlassGeometry` 预设 | 已核对 |
| 18 | material 饱和度（saturation） | clear `1.06`；regular 暗 `1.3`；regular 亮 `1.2` | `NavigationMaterialRenderer.kt:88` | `GlassThemeData` 材质预设 | 已核对 |
| 19 | material 亮度/色度映射 | lightness 系数 暗 `1.1` / 亮 `.6`；chroma 系数 暗 `.95` / 亮 `1.2` | `NavigationMaterialRenderer.kt:267-268` | 同上（库内 shader） | 已核对 |
| 20 | 折射位移场 | 以 `NavigationGlassGeometryProfile` 的 `innerHeight/innerAmount/outerHeight/outerAmount` 驱动，无独立常量；采样尺度 `0.5` | `NavigationGlassGeometry.kt:13-45`；`ProgressiveBackdropBlur.kt:32` | 库内折射预设 | 已核对 |
| 21 | 色散 / spectral fringe | `NativeControlSpectralAccumulate` 按波长偏移采样，无固定标量；记录为豁免项 | `NativeControlLensOptics.kt:48-58,122-125` | 豁免（见 §5） | 已核对（豁免） |
| 22 | 阴影档位 | `shadowRadius = 4.dp`、`shadowOffsetY = 8.dp`、`shadowOffsetX = 0.dp`、`shadowAlpha = 0.04f` | `NavigationDropShadow.kt:71-75`；`:423-426,525` | `navShadowR = 4`（已同步） | 已核对 |
| 23 | 内阴影（inner shadow） | 无独立常量：由 `NavigationInnerShadowRenderer` 用 material recipe + edge field（SDF）合成，参数同上 #17/#18 | `NavigationInnerShadows.kt:33-46,74-88,280-312` | 库内高光/描边预设 | 已核对 |
| 24 | 渐进模糊 sigma / 长度 | shader：`sigma = max(radius / 2.0, 1.0)`，`radius = blurRadius * intensity`；默认区间 `startYFraction 0.42 → endYFraction 1.0`，`startIntensity 1 → endIntensity 0`；`maxRadius` 默认 `10.dp`，上限 `150f`；采样尺度 `0.5` | `ProgressiveBackdropBlur.kt:61-90,149-186,262-289`；`:176,220` | `ProgressiveBlur(maxRadius: …)` | 已核对 |
| 25 | RecommendCard 信息条 progressive sigma | `maxRadius = (100.dp).toPx().coerceAtMost(150f) * scaleY`；`startYFraction = (cardHeight*2/3 - layerTop)/h`；`endYFraction = 1`；`startIntensity = 0 → endIntensity = 1`；底图 `setSaturation(1.5f)` | `RecommendCard.kt:218,259-266` | `HeroTile` 反射条（`media_cards.dart`） | 已核对 |

> P-02 至此闭合：无剩余 `待提取` 项。第 21 项属既定豁免，需在 `docs/glass/params.md` 与本表同步记录两端取值。

## 5. 豁免登记（P-03）

| 项 | 允许偏差 | 原因 |
|---|---|---|
| 色散（chromatic dispersion / spectral fringe） | 允许数值不同，须记录两端取值 | 玻璃库 shader 与 Glasmio 着色管线的物理模型不同，无法逐像素同 |
| 屏幕 DPR / GPU 采样精度 | 允许 | 设备相关 |

> 除本表两项外，其余参数必须逐值一致。P-02 已于 2026-12-16 闭合（#16–#25），对应页面的 G4 现在可以判 PASS/FAIL，不再 BLOCKED。

## 6. 组件封装说明（G-06 口径）

`lib/design_system/` 中的 `CollapsingGlassPage`、`buildRootTabBar`、`MiniPlayer`、`FadingLargeTitle` 是**官方组件的集中封装层**：前者内部使用 `GlassScaffold` + `GlassAppBar.pinned`，`buildRootTabBar` 内部使用 `GlassTabBar.bottom` / `.inline` + `GlassTabBarExtraButton`，`MiniPlayer` 内部使用 `GlassContainer`。门禁 G-06 因此检查的是 features 层**不得出现自绘玻璃原语**（`BackdropFilter`、`ImageFilter.blur`、自建 TabBar/BottomBar 类），而非禁止调用该封装层。`FadingLargeTitle` 的折叠模糊属于内容层标题动画，已登记为待替换为官方 `GlassLargeTitle` 的后续项。
