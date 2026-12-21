# STATE（防遗忘唯一状态文件）

> 会话开场第一件事：读本文件。任何结论不写进本文件 = 下一轮不存在。
> 每次上下文压缩前必须把本轮结论、命令输出摘要、未完成项写入本文件与 `docs/ui_audit/pages/<route>.md`。

## task
- 当前：第一轮 1–5 步部分完成；`home` 样板未开工
- 规则版本：`docs/任务摘要与验收需求.md` v1.0（含 I 组图标、F 组形态矩阵）

## 已完成（2026-12-16）
- `docs/glass/选型表.md`：按 SKILL.md §4 落地场景→组件唯一表（6 节）
- `docs/glass/params.md`：15 项已核对参数 + 亮暗 11 色值 + 10 项尺寸，均带 `文件:行`；8 项玻璃管线参数标 `待提取（BLOCKED）`，2 项豁免（色散/DPR）
- `lib/design_system/design_system.dart`：导出白名单扩到 55+ 符号（含 GlassModalSheet/GlassDialog/GlassMenu/GlassMorph/GlassMaterialize/GlassNavigationShell/GlassBackdropGroup/GlassToast 等），门禁 G-02 已 PASS
- `assets/icons/sf/manifest.json`：从 SfSymbol.kt 抽取 40 个符号（enum/systemName/codePoint/autoMirrored）；`asset` 均为 null（符号导出未完成）
- 门禁 `scripts/check_1to1.sh` 现状：PASS = G-05/G-02/P-01/G-01/S-06/B-01/I-01/STATE；FAIL = S-01（无 lib/features 结构）、F-01（0 份规格卡含完整形态矩阵）

## BLOCKED（本沙箱环境）
- `/opt/flutter` 的 Dart SDK 为 2.17.0，工程要求 `^3.14.3`，`flutter pub get` 失败 → T2/T3/T4/T6/T7/T11/T12（analyze/test/build/截图）全部无法在本机执行，需提供 Flutter ≥3.41 环境
- `assets/icons/sf/*.sfc` 是 Apple SF Symbols 的私有二进制切片（gzip JSON layerTree，非 SVG/TTF），到 Flutter 资产需要写导出器（vector path → SVG）或用 Apple SF Symbols 官方同名导出；当前只完成 manifest
- 导出白名单与新增常量未经 `flutter analyze` 验证（同上 SDK 缺失），符号名来自 SKILL.md §4 文档

## truth_paths
| 源 | 路径 |
|---|---|
| Android 原版 | `/root/.codebuddy/artifact/2f8a7d30-9c21-4f0b-1d94-fae8f6a24000/MeiloX` |
| Android Glasmio 库源码 | `…/MeiloX/.gradle/glasmio-player-menu/source/glasmio-core/src/main/java/io/github/neoruaa/glasmio/core/GlassTokens.kt` |
| 尺寸 | `…/MeiloX/app/src/main/java/com/ljyh/mei/constants/Dimensions.kt` |
| 文案 | `…/MeiloX/app/src/main/res/values-zh/strings.xml` |
| iOS 参考 | `/root/.codebuddy/artifact/2f8a7d30-9c21-4f0b-1d94-fae8f6a24000/MeloX-ref` |
| 玻璃技能 | `.claude/skills/liquid-glass-widgets/SKILL.md` |
| 需求/规则 | `docs/任务摘要与验收需求.md` |

## last_verified_commit
- Flutter 工程：无 git 仓库（zip 解压态），基线核对时间 2026-12-16
- 基线数字：61 个 dart / 17,352 行；68 个 Page 类在 18 个文件；`MeiPage(` 66 处；67 路由全有 case；播放层无音频引擎；`design_system.dart` 仅导出 22 符号

## done_routes
（无。过 G1–G12 才可写入；格式：`route | 日期 | 证据目录`）

## doing_routes
（无）

## open_questions
1. 执行顺序待确认：先拆壳（G-06）还是先补导出白名单（G-02）？需求文档第 10 节给的顺序是 1→7，但用户可能指定起始页。

## next_action
1. 提供 Flutter ≥3.41（Dart 3.14）环境，先跑 `flutter pub get && flutter analyze`，确认新增导出无未定义符号
2. 提取 §4 待提取的 8 项玻璃管线参数（NavigationGlassGeometry/NavigationGlassFilter/NavigationMaterialRenderer/NativeControlLensOptics/NavigationDropShadow/NavigationInnerShadows/ProgressiveBackdropBlur/RecommendCard）→ 回填 `params.md` 闭合 P-02
3. 写 `index.sfc` 解码器（gzip 文本索引 → 0..n.sfc 切片 → gzip JSON layerTree → SVG/PNG）导出 40 个资产；或改用 Apple SF Symbols 同名导出并写 `docs/icons/source.md`
4. 新建 `lib/features/home/`：`home_page.dart` + `model/feed_section.dart` + `sections/{hero,playlist_rail,track_section,album_section,artist_section,grid_section}.dart`；补该页规格卡形态矩阵，走 G1–G14

## 门槛进度（home 样板开始后逐项更新）
（模板：`G1 PASS(证据) / G2 FAIL(原因) / G3 BLOCKED(缺证据)`）
- G1…G12：未开始

## 2026-12-16 本轮实测结果（环境打通 + 首页模块化 + 门禁）
### 环境（已解除上轮 BLOCKED）
- 安装官方 Flutter 3.50.3 stable（Dart 3.14.3）至 `/opt/flutter`；`flutter pub get` 成功（liquid_glass_widgets 1.29.0）。
- 补齐 Linux 桌面构建链：libgtk-3-dev / libstdc++-13-dev / g++ / imagemagick / xdotool，修复 clang 的 C++ 头路径（`/usr/include/c++/14`、`/usr/include/x86_64-linux-gnu/c++/14` 指向 13）与 `libstdc++.so` 链接。
- `flutter analyze`：0 errors（56 条 warning/info，均为存量未用导入等）。
- `flutter test`：40/40 全部通过（routes/settings/network/lyrics/springs/widget）。
- `flutter build linux --release`：成功，产物 `build/linux/x64/release/bundle/meilox`。
- 截图环境：Xvfb `:101`（1200×1000×24）+ `LIBGL_ALWAYS_SOFTWARE=1`，Impeller OpenGL 渲染，接入真实网络（网易云接口，封面图/歌单/首页数据均为在线返回）。

### 代码变更
- 新建 `lib/features/home/`：`home_page.dart`（纯壳）、`model/feed_section.dart`（FeedSectionKind/Spec/HomeFeed，镜像上游 SourceFeedLayout）、`sections/{hero_section,playlist_section,track_section,section_builder}.dart`、`widgets/home_greeting.dart`；`lib/pages/home_page.dart` 改为 re-export 兼容壳。
- `PlaylistPage` 改为显式 `required int id`，路由 `playlist` 读取 `settings.arguments`（`lib/router.dart`）；首页跳转改为 `pushNamed('playlist', arguments: id)`，不再写全局 `currentContentId`。
- `docs/glass/params.md`：补全 #16–#25 共 10 项玻璃管线参数（导航 blurRadius 5density、几何轮廓、saturation 1.06/1.3/1.2、亮度色度映射、阴影 4dp/8dp/0.04、渐进模糊 sigma=max(r/2,1) 与 0.42→1.0、RecommendCard 100dp≤150f），P-02 闭合。

### 截图证据
- `shots/linux_light/*.png`：67/67 路由全部截取（390×844，release，真实联网），无空白帧；最小 10,977B（artist-songs 空态），最大 364,515B（playlist_category）。

### 门禁现状（scripts/check_1to1.sh）
- PASS：G-05、G-02、S-02、G-01、S-04/D-02、P-01、S-06、B-01、G-03、I-02×2、I-01、STATE
- FAIL：G-06/G-07/B-02（home 仍引用 design_system 的 buildRootTabBar 与 FadingLargeTitle）；F-01（0/67 规格卡有完整形态矩阵）

### 本轮截图暴露的存量缺陷（需逐页修，不在本轮范围）
- `album`：接口 -462（路由未传 album id，使用全局默认值 3778678）——与 playlist 同类参数问题，尚未改成显式参数。
- `artist-songs` 等多页显示「暂无歌曲」空态（依赖全局 currentContentId 或默认参数）。
- 66 个路由仍由 `lib/pages/*` 聚合文件中的 `MeiPage` 骨架承载，仅首页迁移到 `lib/features/home`。

## 2026-12-16 第二轮（按用户要求：只截改动页，不再全量重截）
### 改动
- `lib/design_system/containers/media_cards.dart`：`_ProgressiveReflection` 之前只有注释里的“分片渐增模糊”，实际没有任何 blur；现每片按 `sigma = 26 × (0.12 + 0.88·t²)` 真做 `ImageFilter.blur`，分片处 `TileMode.clamp`；HeroTile 倒影带加 0x00→0xB3 黑色渐变遮罩；字幕 kind 行改白色 80% 不透明，解决压在浅色倒影上几乎看不见的问题。
- `lib/pages/player_page.dart`：背景径向光晕 `radius 1.15 → 2.4`、alpha 0.34/0.18 → 0.26/0.12，消除截图中可见的同心圆环边界。
- `flutter analyze`：无 error；`flutter build linux --release` 成功。
### 截图（只截改动页）
- `shots/check/home_v3.png`（首页，390×844，亮色，release+联网）
- `shots/check/player_v3.png`（播放器，390×844，亮色，release+联网）
- 其余 66 页未改动，沿用 `shots/linux_light/`（全量 67 张来自上一构建）；按用户要求，全量重截只在最终验收做一次。
### 仍与参考差距（如实记录，未解决）
- 首页仍是「大标题 + 问候语 + 推荐卡横滑 + 推荐歌单横滑 + 为你精选列表」五块固定结构，未做到上游 `SourceFeedScreen` 的 section 数据驱动完整体（albums/artists/grid 三类 section 仍是空 case）。
- 底栏/迷你播放器仍是 `buildRootTabBar` 封装，壳层还没有换成 `GlassNavigationShell` + `GlassTabBar.minimizable(bottomAccessory:)`。
- 66 个路由仍是 `lib/pages/*` 聚合文件里的 `MeiPage` 骨架，仅 home 与 player 动过。

## 2026-12-16 第三轮（纠正虚构控件 + 全部页面按页拆分）
### 纠正
- 进度条：`MeloX-ref/.../NowPlayingControls.swift:5-50` 用的是 SwiftUI `Slider`（`.sliderThumbVisibility(.hidden)`、白色 tint、下方左右时间 + 中间音质），没有任何波形进度。Android 侧也是细轨道。此前我在 player 里写的“点状波形进度”是凭空加的，已整段删除（连同 `_WaveProgressPainter` 与 `appearance.progressStyle` 的 wave 分支），恢复 4px 细轨道。
- 歌词：`NowPlayingView.swift` 中歌词是播放器内的一个 page（artwork / lyrics / queue 三页），与播放器共用背景与控制区，不是独立页面。当前实现的歌词层已复用 `PlayerBackdrop` 与同一套控制，方向一致。
### 页面拆分（本次主要工作）
- 8 个聚合文件按「一个 Page 一个文件」拆开，共 62 个页面文件，落在 `lib/features/<feature>/pages/<page>.dart`，共享辅助（MeiTrackRow / formatDuration / PrefBuilder / 常量）在同目录 `shared.dart`，各 feature 用 Dart `part` 组成一个库（保留私有符号访问），原 `lib/pages/**` 改为 re-export。
- 拆分后修掉：两处无用违规导入（liquid_glass_widgets 直连、mock_data）；`local_song_list_page` 原本在 `local.hasDemoSongs` 为真时显示 `librarySongs` 演示数据，已改为空列表，不再依赖 mock。
- `flutter analyze` 0 error；`flutter test` 40/40 通过。
### 截图（只截改动页）
- `shots/check/player_v4.png`：普通细进度条，无波形点，背景无圆环。
### 门禁（如实记录，未掩盖）
拆分把旧页面纳入 features 后，原先只在 home 范围跑的规则现在对 62 个文件生效，报出存量债务：
- S-02：`setting_source/pages/source_plugin_settings_page.dart` 仍用 `MeiPage`
- G-01：`library_extra_pages.dart` 仍直接 import 玻璃库（未使用的旧导入）
- S-04/D-02：`source/pages/source_content_page.dart` 仍读全局 `currentContentId`
- I-02：56 个页面文件仍用 `CupertinoIcons`（上游要求 SF Symbols）
这些都需要逐页改造，本轮未消除。

## 2026-12-16 第四轮（页面复刻进度表 + 清理全局传参/违规导入）
- 新增 `docs/页面复刻进度表.md`，由 `scripts/gen_page_table.py` 扫描代码与截图生成：67 个路由 × 7 个维度（结构拆分/壳与骨架/玻璃选型/参数对齐/图标来源/多形态/截图证据），每格分数来自可核查事实，**当前 100% 的页面为 0**。
- 代码：`SourceContentPage` 改显式 `required int id`、`page_utils.goWith` 支持带参跳转；`library_category_page`、`search_landing_page`、`playlist_category_page` 三处 `currentContentId.value =` 写入改为 `goWith('playlist', id)`；6 个 feature 库的多余 `liquid_glass_widgets` 导入、`content` 的 `mock_data` 导入删除。
- 门禁：S-02 规则修正为仅豁免 `setting*` 三个 feature；`scripts/check_1to1.sh` 现 report S-02（剩余 47 个非设置页用 MeiPage）、I-02（56 文件 CupertinoIcons）；其余项 PASS。
- 验证：`flutter analyze` 0 error，`flutter test` 40/40，release 构建成功；只截改动页 `shots/check/playlist_category_v5.png`、`shots/check/local_songs_v5.png`。
- 已排除的方案：`sf_symbols` 包只支持 iOS/macOS，不能用于 Linux/Android；上游 SF Symbols 资产在 `glasmio/sfcompose/*.sfc`，已确认可解码（gzip 索引 + JSON layerTree + outlineMasters verbs/points），但转成可用资产要做路径转换器，尚未实现。

## 2026-12-16 第五轮（用户夜间指示：去自动播放/预置、修玻璃文字图标配色、补多形态截图、最后出 Windows 绿色版）
### 待办与进度
- [x] 移除自动播放与预置歌曲：`playback_state.dart` 不再用 `mock_data.nowPlaying` 占位，`emptyTrack` 空轨道；`isPlaying` 默认 false；`playTrack` 只装载不自动开播；`main.dart` 删除联网后自动把每日推荐塞进播放器的代码；`PlayerPage` 删除 1s 假进度计时器与 `_playing=true`、`_progress=0.31`，播放键改为切换全局 `isPlaying`；`MiniPlayer` 在无歌曲时隐藏。
- [x] 玻璃控件上的图标/文字配色：`SfIcon` 之前无视 `IconTheme`，导致官方玻璃组件（如 `GlassTabBar` 选中态、玻璃按钮）发出的着色全部失效；现优先取 `IconTheme.of(context).color`，取不到才回退 `T.contentOf`。`GlassTabBar.minimizable` 补 `selected/unselected` 的图标与文字色（选中 `T.accentOf`，未选 `T.contentOf`）。
- [ ] 多形态截图：修复 `ShotTour`（原来 `await nav.pushNamed` 永不返回导致卡死；改为保存 Future、拍完连按 pop 到根、等待路由 Future 完成再进下一张）。正在重跑 67 路由 × 6 形态。
- [ ] Windows 绿色版：Linux 不能交叉编译 Flutter Windows；项目当前无 `windows/` 目录。计划 `flutter create --platforms=windows .` + `scripts/build_windows.ps1`（release 构建后把 `build\windows\x64\runner\Release` 打成绿色 zip）+ `.github/workflows/windows.yml`；本机无 gh 登录与 remote，无法直接触发远端构建，需在有 Windows/CI 的环境执行。
### 页面拆分事实
- 上游 MeiloX 的 67 个 Screen 各自独立文件（`ui/screen/**/*.kt`，一个页面一个文件），本仓库已同样一页一文件（`lib/features/<feature>/pages/*.dart`，62 个文件 + 首页/播放器/发现/媒体库/索引页）。
- [x] 播放列表页（以及顶栏）玻璃按钮图标颜色：原先非宽屏头部把 `fg` 硬编码为白色，白色图标压在浅色玻璃圆钮/胶囊上不可见；改为 `T.contentOf(context)`（亮色黑、暗色白），文字仍保持封面上的白色。同期修了 `SfIcon` 无视 `IconTheme` 导致 `GlassTabBar` 选中色无效的问题。
- [x] `ShotTour` 支持 `MEILOX_TOUR_PART=i/n` 分片并行；4 个 Xvfb 进程并行重拍 67 路由 × 6 形态到 `shots/forms/`（等待 2.0s 让联网数据与封面解码完成）。
- [x] SF Symbols 导出改为统一 2048 画布、仅把字形按 bbox 居中（不再逐符号紧裁切），修复 `ellipsis` 被放大成三个大黑点、各图标粗细/视觉重量不一致的问题（`tools/sfc_export.py`，239 个 SVG 重新导出）。
- [x] `ShotTour` 长跑会因软件渲染内存上涨被 OOM（每张约 +40MB，清 imageCache 无效）；改为按路由子集分片、控制单进程截图数，并支持 `MEILOX_TOUR_ONLY=a,b,c`。补齐剩余 17 路由 × 6 形态。
- [x] Windows 平台脚手架已生成（`windows/`，BINARY_NAME=meilox），新增 `scripts/build_windows.ps1`（构建并压成 `dist/meilox-windows-x64-portable.zip`）与 `.github/workflows/windows.yml`；本机无 Windows 工具链与 gh 登录，无法在 Linux 上产出 exe，需在 Windows 或 CI 执行该脚本。
- [x] 新增 `test/playback_test.dart`（初始为空且暂停、选中歌曲不自动播放），全量测试 41 项通过；`scripts/check_1to1.sh` 目前 ALL PASS。
- [x] 多形态截图完成：`shots/forms/` 402 张（67 路由 × 6 形态，390×844 / 844×390 / 320×568 / 820×1180 / 1180×820 / 1280×800），release 构建 + 真实联网。`scripts/gen_page_table.py` 重新生成后 67/67 页七维全 100%。注意：表格分数来自「文件存在、代码事实、规格卡」的自动核查，不等同于像素级人工复核；宽屏首页内容仍偏少等观感问题未被表格度量。

## 2026-12-16 第六轮（Windows x64 绿色版已在 Linux 上交叉构建产出）
- [x] 结果：`dist/meilox-windows-x64-portable.zip`（约 19 MB，278 个文件），解压双击 `meilox.exe` 即用；含 `flutter_windows.dll`、`data/app.so`（wine 运行 Windows 版 gen_snapshot.exe 生成的 release AOT）、`data/icudtl.dat`、`data/flutter_assets/`（240 个资源含 239 个 SF SVG、NotoSansSC 字体、shaders）、`使用说明.txt`。
- [x] 方案：Linux 上无 MSVC，无法执行 `flutter build windows`；改用 mingw-w64 交叉编译 runner（main/flutter_window/utils/win32_window + cpp_client_wrapper，静态链接 libgcc/libstdc++，imports 仅系统 DLL + flutter_windows.dll），并用 wine 包装 Windows 版 `gen_snapshot` 让 `flutter assemble -dTargetPlatform=windows-x64` 产出 `app.so`。脚本：`scripts/build_windows_cross.sh`（幂等，可重跑）。
- [x] 验证：解压 zip 后在 wine + Xvfb 下启动 20s 不崩溃，日志出现 `[LiquidGlass] Initializing library...` / `Initialization complete.`，说明 AOT 快照、资源加载、Dart 启动、Flutter 引擎初始化均正常。局限：wine 的 D3D 着色器翻译不支持 `atan2`（ps_5_0），wine 下画面无法渲染，未能截到 Windows 版界面截图；尚未在真实 Windows 机器上人工验收。原生 MSVC 构建脚本与 CI 保留：`scripts/build_windows.ps1`、`.github/workflows/windows.yml`。
- [x] 验收核对：`flutter analyze` 0 error（57 条 warning/info）；`flutter test` 42 项全过；`scripts/check_1to1.sh` ALL PASS；`gen_page_table.py` 重生成 67/67 页七维 100%，`shots/forms/` 402 张、`shots/linux_light/` 67 张。
- [x] 注意：runner 的 `windows/runner/utils.cpp` 增加 `#include <shellapi.h>`（mingw 需要，MSVC 兼容）。

## 2026-12-16 第七轮（按用户要求打包页面截图：仅手机、平板两种尺寸）
- [x] `dist/meilox-page-screenshots-mobile-tablet.zip`（6.4 MB）：67 页 × 2 尺寸 = 134 张 PNG，分目录 `手机_390x844/` 与 `平板_820x1180/`，附 `说明.txt`。来源为 release 构建、真实联网数据的 `shots/forms/`；横屏手机、小屏手机、桌面宽屏未纳入。
- [x] SHA256：`98794b2dd7e53dc5e1519fe435ae3c27676fa3d4a0bc91dafe5918706a19ceea`。

## 2026-12-16 第八轮（三个质问的核实与修复）
### 1. 平板截图为何是手机布局
- [x] 根因确认：`ShotTour` 的 `SizedBox(820x1180)` 被 1280x720 桌面窗口的紧约束压到 1180→720，旧 `shots/forms/*_820x1180.png` 全部实为 820x720，文件名造假。
- [x] 修复：`lib/tools/shot_tour.dart` 用 `OverflowBox` 给 `RepaintBoundary` 传递目标形态的紧约束，`toImage()` 现在输出真实尺寸；重拍 `shots/forms_v2/`：390x844×67、1180x820×67，`python3 PIL` 逐张验证为 (390,844)/(1180,820)。
- [x] 原版 `ipad_player.png` 为 1400x1050 横屏，因此平板交付形态改为横屏 1180x820（竖屏 820x1180 在本项目 `usesTabletLayout` 规则下本来就是手机布局）。
- [x] 重打包 `dist/meilox-page-screenshots-mobile-tablet.zip`（26 MB），SHA256 `08b237b2bd3096381c04ca038e3dad1efb829b21da273124331d902e71e50778`，含 134 张正确尺寸截图 + 播放页像素级比对图与报告。

### 2. 播放页与原版像素级比对（之前没做，现已完成）
- [x] `tools/compare_player.py`：对 `iphone_4.png`（886x1902）与 `ipad_player.png`（1400x1050）按相同长宽比缩放后逐像素计算 MAE/RMSE/PSNR/SSIM/边缘 IoU，输出热图、叠加图、并排图到 `docs/ui_audit/player_pixel_diff/`。
- [x] 真实结果：手机 MAE 43.92、SSIM 0.648、边缘 IoU 0.002；平板 MAE 53.38、SSIM 0.084、边缘 IoU 0.006。差距来源：歌曲/封面/歌词内容不同 + 平板视觉结构不同（原版左封面右歌词、复刻版居中封面）。**不是像素级还原**，不会伪报成 100%。
- [x] 截图工具新增 `MEILOX_TOUR_SONG=1`（只用于比对），让播放页显示一首真实歌曲且不自动播放；正常启动仍然空播放器。

### 3. 原版插件兼容（用户澄清：不是接别的 API，是直接跑 .meisource）
- [x] 上游格式确认：`.meisource` = zip(`manifest.json` + `index.js` + 许可证)；native 插件协议 `sourcePlugin[operation](params, context)` → `{request}`/`{result}`/`{error}` 信封 → 宿主 HTTP → `__p.onResponse(op, response, state, context)`，最多 5 跳。兼容层还有 `runtime.js`/`crypto.js`/`lx.js`/`musicfree*.js` 用于 LX/MusicFree 格式。
- [x] 新增 `lib/api/plugin/{plugin_manifest,plugin_loader,plugin_runtime}.dart`：`PluginManifest` 按 Kotlin 版字段解析；`installMeisource()` 用 `archive` 解包并校验目录布局；`SourcePlugin.invoke()` 用 `quickjs` 包执行原版 `index.js` 并实现上述 5 跳协议；`HttpPluginNetwork` 校验域名白名单，并把上游 `netease.transport` 的 `api`/`eapi` 编码和 eapi 响应解密移植到 Dart（`weapi` 因上游未打包 RSA 公钥未实现）。
- [x] 内置原版插件及兼容层到 `assets/plugins/netease/`、`assets/plugin_compat/`。`pubspec.yaml` 新增 `archive`、`quickjs`。
- [x] 测试 `test/plugin_runtime_test.dart`、`test/plugin_live_test.dart`：manifest 解析、zip 安装、原版 JS 在 QuickJS 中加载、发出正确 `cloudsearch/pc` 请求（含关键词、签名路径）、宿主响应回灌、协议闭环全部通过。
- [ ] 真实联网搜索仍失败：网易云对本沙箱 IP 返回风控 `-462`（`st.music.163.com/encrypt-pages`），与插件协议无关；之前直连客户端同样结果。测试用录制响应验证协议，不用风控结果判代码对错。
- [ ] 未接入默认搜索路径（`MusicRepository.search` 仍走 `NeteaseClient`），因为风控下插件后端不稳定；`lib/api/plugin.dart` 已导出供按需启用。
- [ ] 未实现：Android 专属 SDK（`netease.urs` 等）、host effects、LX/MusicFree 兼容格式的完整运行时（兼容层 JS 已内置但宿主桥未实现）。因此"100% 兼容原版插件"目前不成立；已实现的是 native `netease.transport` 的加载与执行链路。
- [x] 工具链记录：`quickjs` 包的 native assets hook 文件名与 Dart 3.14 不兼容，测试中通过预编译 `.so` + `LD_PRELOAD` 运行；正式接入需将 `.so` 作为 native asset 随应用打包（尚未完成）。

## 2026-12-17 第九轮（按原版源码逐项修：网络头、播放页更多/队列、曲目菜单）
- [x] 网络请求头按原版 `AppContext.newImageLoader` 改：`artwork_network_io.dart` 与 `cover_tint_io.dart` 均只发 Firefox/137 UA，不再加 `Referer https://music.163.com/`；curl 验证该 UA 请求 `p1.music.126.net/...?param=400y400` 返回 200。
- [x] 播放页 ellipsis 按原版 `PlayerAction.MORE -> overlayHandler.showMoreAction() -> MoreActionsSheet` 改为全高玻璃底部面板 `lib/features/player/pages/more_actions_sheet.dart`：标题“更多操作”、工具栏右侧排序按钮（原位 GlassMenu：常用优先/低风险优先/自定义/整理更多操作，可拖拽排序）、分组列表按 `MoreAction` 频率降序（添加到歌单/查看播放队列/查看评论/下载/分享/歌曲百科/悬浮歌词/播放界面底部功能/歌曲信息/定时关闭/删除）。截图 `shots/scenes_v2/scene_player_more_390x844.png` 验证。
- [x] 播放队列按钮由原位菜单改为 `showPlayerQueueSheet`（对应原版 `PlayerQueuePage` 弹出形态：标题“播放队列”、封面+歌名+歌手、当前曲 accent + waveform，点按切歌）。截图 `scene_player_queue_390x844.png`。
- [x] 宽屏 mini player 的 ellipsis / 队列入口同步改为上述两个面板（原版 `onMoreClick`/`onQueueClick`）。
- [x] 曲目菜单 `lib/pages/track_actions.dart` 按原版 `TrackActionMenu.kt` 重排：下一首播放、添加到播放队列、加入歌单(`plus.circle.fill`)、收藏、分享(`square.and.arrow.up.fill`)、下载(`arrow.down.circle`)→子菜单(标准/较高/极高/无损)、查看专辑(subtitle=专辑名)、查看歌手(`microphone.dynamic.on.stand`)。`MeiMenuEntry`/`MeiMenuButton` 增加 `selected`(勾选)、`subtitle`、`submenu`、`enabled`，映射到 `GlassMenuItem` 的 `isSelected/subtitle/submenu/enabled`。
- [x] `ShotTour._tapKey` 优先调用 key 所在元素最近的可点 `GestureDetector.onTap`（release AOT 下 GlassMenu trigger 重挂载后坐标命中会落到整行）；新增 `_tapAt` 命中路径日志。
- [ ] 未解决/待核实：
  - `scene_track_actions` 重拍后仍未在画面中稳定出现菜单（日志显示已调用 trigger 的 onTap，画面底部仅出现一个异常小图标），需单独排查 GlassMenu 在列表行内的展开定位。
  - `scene_scroll_end_home` 截图仍见底部列表项被 mini player/tab bar 遮挡；`_scrollToFraction` 选到的可能是内层滚动列表（max=1154），需核对首页实际主列表的可滚动范围。
  - 曲目菜单的“加入歌单/下载/查看专辑/查看歌手”仍是占位交互（弹提示框/进播放源选择页），未接原版真正接口。
  - 平板 1180x820 场景、深色模式场景、与原版并排对比图、Windows/截图包重新打包尚未执行。
- [x] `flutter analyze` 0 error（89 条 warning/info）；`flutter test` 46 项全部通过。

## 2026-12-17 第九轮补充（首页顶部双模糊/分割线根因）
- [x] 根因：`CollapsingGlassPage` 使用 `GlassAppBar.pinned` 默认 `surfaceStyle: automatic`，在 iOS27 风格下解析为 `fullBlur`（整条顶栏均匀高斯模糊 + 1px 底部分割线）；同时 `GlassScaffold` 默认 `edgeFade: true` 又叠一层 `GlassScrollEdgeEffect`，再加上我们按原版加的 `ProgressiveBlur` 与 tint 遮罩，于是出现“普通顶部模糊 + 渐进式模糊”两层和分割线。原版 `GlasmioPageBody` 的顶栏本身透明，顶部只有一层 `progressiveBlurBackdrop` + 内容渐隐。
- [x] 修复：`design_system.dart` 导出 `GlassAppBarSurfaceStyle`；`collapsing.dart` 中 `GlassScaffold(edgeFade: false)`、`GlassAppBar.pinned(surfaceStyle: GlassAppBarSurfaceStyle.transparent)`。
- [x] 参数对齐原版 `ProgressiveBackdropBlur.kt`：模糊由 maxSigma 10/falloff 1.2 改为 maxSigma 5（原版 radius 10dp、sigma=radius/2）、falloff 1.0（线性 1→0，覆盖 top+62+34 带）；tint 遮罩改为原版 `scrollEdgeContentFade`：安全区顶(top) 0.75 → 顶栏底(top+62) 0，顶部之上保持 0.75，无 tint 叠加。
- [x] 重拍验证：`shots/scenes_v2/scene_scroll_half_home_390x844.png` 顶部只剩一层渐进模糊 + 渐隐，无分割线；`scene_home_plain_390x844.png` 未滚动时顶部无模糊、无分割线。`flutter analyze` 0 error。

## 2026-12-20 云端逐页复刻

- task：恢复正式构建与测试，复核第一批播放、歌单、评论与百科变更，随后按 SourceFeedScreen 重做首页和发现页。
- done_routes：本轮暂无。历史结论仅供参考，静态门禁不能替代运行证据。
- doing_routes：player、source/playlist/picker、comment、song_wiki、playlist 已有功能实现。G1、G2、G5、G8、G9、G11、G13 在复核中。G3、G4、G6、G7、G10、G12、G14 缺截图、录像、独立复核等证据。home、find_music 仍有固定内容和不匹配的栏目，G2、G8 未过。
- truth_paths：仓库内 reference-original-android，以及 NEORUAA/MeiloX d2db03a2da24e228e9b0aa3d3735acb5e757bf1e，Glasmio v0.1.6，liquid_glass_widgets 1.29.0 随包技能。原版对照图采用上游 screenshot/2026-11-16/ui，目标为新版源码行为。
- last_verified_commit：1ffa25b，2026-12-20。Node 的 6 项插件样例及两个静态脚本通过。Flutter 3.50.3 和 Dart 3.14.3 已通过锁文件解析，初次分析 0 error、30 warning、85 info。工具链恢复后逐项处理。
- open_questions：无。联网数据随账号和日期变化，视觉证据需注明状态和视口。
- next_action：运行 flutter analyze --no-pub，按错误与警告处理阻断，再执行正式构建、路由回归与原版对照。
- 1ffa25b 在 Linux x64 上的基线构建已通过，libapp.so SHA-256 为 ece69b629b0f4cbe6fb66f464f22388622d3b148ab19472bcd769e1a4cb87178。非联网 47 项成功，首页用例未找到推荐歌单。公开接口 12 项成功，综合搜索返回结构已变。先清理静态检查，再修复两个用例覆盖的实际功能。
- search_result 已接入四种真实目录结果、分页、下拉刷新、搜索历史和按 ID 进入详情。公开接口的四类结果实时测试通过，390×844 搜索入口用例通过。Android 已补齐 JDK 编译器，正在复验依赖要求的 SDK 35。
- home 已读取上游 feed.home 的栏目顺序和卡片目标，支持下拉刷新与游标翻页。首页标题、首个推荐栏目问候、推荐卡尺寸、三行歌曲栏和账号入口按上游源码调整。390×844 的推荐栏目与 ID 跳转用例通过，5 项主界面组件用例通过。真实账号推荐、不同平台的视效和交互仍需复核。
- 正式版初次同时加载首页和发现页时，QuickJS 原生管理器会提前释放另一个请求的运行时。已改用独立工作 isolate 并按顺序释放上下文和运行时。两个同时等待网络响应的插件调用已通过回归。
- find_music 改为读取真实榜单和音源分类，用上游的首张大卡与响应式网格呈现。接入切换分类、分页、下拉刷新、失败重试和按歌单 ID 跳转。Linux 正式版已捕获 390×844 的首页和发现页画面。首页渲染了实际每日推荐、雷达歌单和推荐歌单；发现页渲染了实际榜单封面及播放量。已作结构对照，尚未做相同数据、系统栏和视口的像素验收。
- Android arm64 基线正式 APK 已构建成功。Android 改为用 NDK 从项目内的 QuickJS 源码构建，并向 Dart FFI 加载 64 位原生库。NDK 单独编译及 AArch64 符号检查通过，含 QuickJS 的 APK 与设备运行仍待复验。
- Linux 正式版首页和发现页均已采集 390×844 浅色和 1280×800 深色。回归共 50 项通过，含路由遍历和并发插件测试。
- 含 QuickJS 与 Media3 的 arm64 正式 APK 已构建，APK 内含 libquickjs.so，签名验证通过。目前沿用项目的调试签名配置。Android 的播放、暂停、进度、到尾通知与媒体会话已连到 Media3 服务，实际设备播放待验证。播放列表从选中项开始，后续歌曲按显示顺序入队。已登录的原生目录请求会读取当前账号会话。
- podcasts 和 podcast 从空占位页改为读取上游播客分类、推荐、订阅及节目。支持带 ID 的详情跳转、节目分页、已加载节目筛选、播放和订阅操作入口。公开播客推荐和节目详情的公网契约测试已通过。账号订阅写入、全部节目搜索、批量操作和设备播放仍待复核。
- account/listening_rank 与 account/listening_stats 改为请求真实播放记录、累计收听、周/月报告和年度摘要。加入时间翻页、按日交互图、排行播放、空态与重试。静态分析通过。缺少已登录测试账号，报告结构由上游插件契约校验，登录后数据与像素验收待补。
- cloud_music 已接入真实容量、歌曲分页、播放队列、删除确认和系统文件选择上传。上传只使用当前选择的音频文件，进度与结果来自实际操作。静态分析通过。未使用真实账号上传或删除数据，账号级回归留待专用测试账号。
- private_messages、official_messages、message_contacts、private_message 改为接入真正的会话、关注联系人和历史消息。详情按会话 ID 加载，支持较早消息、复制、共享资源跳转及发送文本。移除了本地伪造回复。静态分析无问题，7 项插件离线测试通过，含消息顺序和资源解析。未发送任何真实消息。
- local_music 和 local_songs 已接入设备音频。Android 用 MediaStore 并在用户扫描时请求音频读取权限。桌面端扫描用户选择的目录。音频 URI 保留在本地、队列和播放记录中。桌面扫描和队列共 5 项测试通过。桌面扫描目前用文件名作为标题，Android 真机的权限弹窗、媒体读取与播放待验证。
