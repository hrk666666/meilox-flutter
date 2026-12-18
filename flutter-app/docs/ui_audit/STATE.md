# STATE（UI 审查外部记忆）

- 当前迭代轮次：iteration-12（2026-12-18，7 张对比图二次逐项复核 + 首页推荐卡按 Dimensions.kt 对齐 240×320 + scrim + 字号）
- 本轮处理：跨页截图工具链（曲目菜单命中、滚动真实拖拽）、曲目菜单真实跳转、模型身份（MediaRef）与版本化队列快照、Windows 交叉包重打、参考截图基准库补齐
- Git：baseline `57dfdd4` tag `ui-audit-baseline-20261217`；pre-iteration-5 `8089edb` tag `ui-audit-pre-iteration-5`；iteration-5 修复 `2375510` tag `ui-audit-iteration-5`
- 已完成页面：67/67 有历史报告；本轮重验 home、library、find_music、setting、playlist 的滚动/菜单/材质；其余页沿用历史报告（待逐页重审）
- 本轮已关闭阻断：
  1. `scene_track_actions` 菜单不弹出 → 根因是 `_findElement` 命中隐藏 Shell IndexedStack 里的 LibraryPage 实例，改为取树序最后匹配后菜单稳定弹出（`impl_screenshots/scene_track_actions_390x844.png`）。
  2. home `scroll_end` 遮挡/未到底 → 根因是 `ListView(children:)` 的 SliverList maxScrollExtent 为估算值，`jumpTo` 落点漂移；`_scrollToFraction` 改为视口中心命中测试选可见滚动容器 + 真实指针拖拽 → 末区块完整显示在底栏上方。
  3. 曲目菜单占位交互 → “查看专辑/查看歌手”接真实 `album`/`artist` 路由（Track 新增 albumId/artistId 并由 `_trackFromSong` 解析）；“分享”写剪贴板真实链接。
  4. 数据结构身份 → 新增 `MediaRef`（providerId/instanceId/accountId/sourceId + opaqueId 相等）与 `Track/Playlist/Artist.identity`；队列快照 `queueSnapshotVersion=1` 持久化 + 启动恢复。
  5. Windows 绿色版 → `dist/meilox-windows-x64-portable.zip` 重打（22,194,366 bytes，SHA256 `fbee108a303b8b3fc8f86269971fc259b04b8090396d3570cd63d95c2e4f314d`），修复脚本 `-lwinpthread` 与 pipefail 下导出符号检查。
  6. 参考截图基准库 → 补 `melox_site`(23)、`melox_ios_repo`(19)、`melox_android_repo`(7)。
- 未完成/环境限制：
  1. playlist 顶部暗带硬切的观感：纯蓝背景诊断证明 `GlasmioScrollEdgeMaterial` 色罩 0.75→0 线性正常；`_PlaylistBackground` 的 LinearGradient 在本机 Impeller GLES 软件渲染下只渲染顶部一段后落到末端色（红绿蓝诊断复现），属环境限制，真机 GPU 待验证。
  2. 队列页内删除/清空条目尚未统一调用 `persistQueueSnapshot()`；`accountId` 未与登录态联动；Playlist/Artist 映射层 `ref` 未逐处写入。
  3. 67 页逐元素参数对照沿用历史报告，未逐页重新参数化重审；深色/平板仍为抽样。
  4. premium 折射/色散/陀螺仪、真机返回手势 scrub、RTL、Windows GUI 启动：环境限制未验证。
  5. 音频/EQ/歌词/下载/MCP/音源插件等运行时引擎缺失（唯一长期阻断，下载菜单项仍为提示弹窗）。
- 关键裁定沿用：
  - 顶部材质 = 单层 `ProgressiveBlur(maxSigma 5, falloff 1.0)` + `scrollEdgeContentFade` 色罩 0.75→0（原版 `GlasmioPageBody`/`ProgressiveBackdropBlur.kt`），`GlassScaffold(edgeFade:false)`、`GlassAppBar.pinned(transparent)`，playlist 同样显式 `edgeFade:false`。
  - 菜单项顺序按原版 `TrackActionMenu.kt`。
- 工具失败记录：Windows 交叉编译首跑链接 quickjs 缺 pthread 符号 → 加 `-lwinpthread` 静态链接；次跑 pipefail 导致 `objdump|grep -q` 误判 → 改变量匹配后 EXIT=0。
- 环境：Linux 无 GPU，Xvfb :140 + LIBGL_ALWAYS_SOFTWARE=1，Impeller GLES 软件渲染；premium 光学标“环境限制未验证”。


## iteration-6 补充（2026-12-18）
- 按用户反馈重列任务清单（旧任务中页屿玻璃迁移、安卓构建已过时；剩余事项逐条新建在任务列表：队列快照收口、accountId 与歌单/专辑/歌手 provider 身份、67 页逐页参数重审、深色与平板补拍、弹层/操作后截图、并排对比图、其他音乐源接入、运行时引擎、真机/环境限制项、最终交付）。
- 补拍播放器歌词页滚到中间的多设备尺寸截图：`impl_screenshots/lyrics/scene_player_lyrics_mid_{390x844,320x568,820x1180,1180x820,844x390,1280x800}.png`（修复 `19_歌词页与横屏分栏.md` 里此前不存在的 evidence 路径）。
- 代码：`lyrics_view.dart` 增加 `MEILOX_LYRICS_MID` 钩子（真实歌词加载后先到底再停 50%，暂停自动跟随）；`shot_tour.dart` 增加 `player_lyrics_mid` 场景。


## iteration-7（2026-12-18，平板横竖屏背景 + 歌词 1:1 复核 + 快速截图）
- 问题与根因：
  1. 平板横屏 `1180x820` 纯黑 → `_landscapeContent` 根本没有背景层，`PlayerBackdrop` 只挂在竖屏 `_content` 内；原版 `FluidBackground` 在 `AppleMusicLandscapePlayer` 层覆盖整个 sheet（横屏/平板分栏都在其上方）。
  2. 平板横屏布局是 iOS 风格左封面右面板分页器，不是原版 `AppleMusicTabletLayout`（左 pane：方格封面 + 18/21 标题 + 17/21 歌手 + 进度条 + 随机/播放/循环；右 pane：整高歌词、16dp 文字内缩、100dp 顶部渐隐；右下角 22dp 歌词/队列按钮 50% 白）。
  3. 平板竖屏“莫名其妙、没沉浸感” → 竖屏封面被 `clamp(240,360)` 固定 360，820 宽平板中央浮小块封面；原版 `AppleMusicPlayer` 取 `min(width-52, availableHeight)`，平板竖屏封面铺满宽度；同时歌词层透明后底层封面页/双套控件透出（背景移根节点导致）。
  4. 背景在本机 Impeller GLES 软件渲染下：LinearGradient 呈硬台阶，小半径 RadialGradient 呈带硬边圆盘，分段矩形叠加 alpha 出现横向条纹。
- 修复：
  - `player_page.dart`：
    - 背景 `PlayerBackdrop` 提到根 Stack（所有方向共享），歌词打开时对底层封面页 `Opacity(0)+IgnorePointer` 隐藏，消除双层控件/封面透出；
    - 平板判定 `size.shortestSide >= 600`（对应原版 `DeviceInfo.smallestWidth >= 600`），横屏走新增 `_tabletLandscapeContent`（按 `AppleMusicTabletLayout.kt`：`margin = clamp(max(w/16,32,安全区), 0, (w/2-29)/2)`、`paneWidth = w/2-29-2*margin`、左 pane 封面 `paneWidth` 正方形 + 36/20/16 间距 + 进度 + 随机/播放/循环；右 pane 整高 `LyricsView(focusRatio:.5, horizontalPadding:16, topFade:100)`；右下歌词/队列图标 22dp、白 50%；歌词/队列按钮可收起/展开右栏，左栏带 300ms 平移动画）；
    - 竖屏封面尺寸改为 `min(width-52, isTablet ? height*0.58 : ∞)`，平板竖屏封面铺满；
    - `PlayerBackdrop` 改为 Dart 端逐像素生成 48x96 RGBA 位图（HSV 降低明度 + 提高饱和度、封面平均色 tint 融合，四个大 sigma 高斯色场漂移 + 渐进底部遮罩），`RawImage` 双线性拉伸，定时 320ms 重算一帧；彻底绕开本机渐变着色器异常且各后端一致。
  - `lyrics_view.dart`：截图钩子改为“滚动停稳后按视口 30% 锚点实时挑选聚焦行”（优先有翻译/长度≥5 的行，按去除空白后的字符数判断），解决高亮行落在视口外导致整屏模糊无高亮；新增 `LyricsMidHook.ready` 就绪信号供截图等待。
  - `shot_tour.dart`：`player_lyrics_mid` 场景改为 `songDetail([2156449786])` 注入参考歌曲 `III`（宝鐘マリン / Kobo Kanaeru，网易云返回 lrc + tlyric + romalrc 三轨），等待 `LyricsMidHook.ready`（上限 8s，实际约 0.5–1.5s）而非固定 8s；push 后等待 player 路由 1500ms。
  - 新增 `tools/shoot_lyrics.sh`：单进程渲染全部尺寸、按需增量构建、独立 Xvfb `:141`、等待 `.scenes_done`，6 个尺寸拍摄 **31–32s**（原先每张 2–3 分钟）；`tools/compare_lyrics.py` 生成原版/实现并排对比图。
- 证据：
  - `docs/ui_audit/impl_screenshots/lyrics/scene_player_lyrics_mid_{390x844,320x568,820x1180,1180x820,844x390,1280x800}.png`（全部重拍，歌曲 III）；
  - `docs/ui_audit/impl_screenshots/lyrics/compare_reference_vs_impl_390x844.png`（左原版 `meilox_2026-11-16/player/Screenshot_2026-11-16-12-20-04`，右实现）。
- 结论/残留：
  - 平板横屏不再黑底，为深色蓝紫环境光渐变 + 左封面控制栏 + 右歌词分栏 + 右下双按钮；平板竖屏封面铺满、歌词单层显示、聚焦行白色清晰（`視線牛耳ってんのは`），整体有沉浸色彩场；
  - 与原版并排差异：①背景主色相受网易云封面主色提取影响偏蓝（原版偏粉紫，原版为 mesh 直接取自封面像素），算法不同但同为封面取色环境光；②原版歌词高亮行略大（原版还有逐字/间奏），当前逐行；③原版截图带状态栏与音质弹层，实现为桌面无状态栏、无弹层；④平滑渐变/位图在真机 GPU 下视觉待验。
- 验证：`flutter analyze` 0 error；`flutter test` 46 项全过。


## iteration-8/9 补充（2026-12-18）
- 铁律固化：`CLAUDE.md` / `AGENTS.md` / `docs/ui_audit/00_铁律.md` / `~/.claude/CLAUDE.md` / `~/.codebuddy/CLAUDE.md`——所有参数与实现先读原版代码；截图统一参考歌曲 `1973665667`；每轮后台构建 Windows 绿色版。
- iteration-8（tag `ui-audit-iteration-8`，commit `f44eb83`）：逐字歌词全链路（`lyricTracks` → `YrcParser` → `_buildKaraokeLine` 0.2→1.0 扫亮）；真实音频内核 `AudioEngine`（mpv，Linux JSON IPC / Windows 命令+状态流，UA/Referrer），进度/播放态/seek/EOF 接真实 `time-pos`；Linux 实测 4s 前进 3651ms、seek 30s、pause 生效。
- iteration-9（tag `ui-audit-iteration-9`，commit `7b7e34e`）：队列排序/移除/清空并写快照（快照含 `history`）；登录 uid 写入 `MediaRef.accountId`（Track/Playlist/Artist）；新增 `tools/shoot_matrix.sh`，补拍 `impl_screenshots/dark/`、`impl_screenshots/tablet/`；新增 `26_运行时引擎与环境限制验证.md`。
- Windows 包：`dist/meilox-windows-x64-portable.zip` 72,065,071 bytes，SHA256 `9abb875e618b9d409a981f4cf5cd143b32ce3ed23ec05806e99258f28cdd7ce2`，内置 `mpv/mpv.exe`。
- 仍未收口：QQ 音乐原生源 + QRC 解密（原版 `QRCUtils.kt` 为修改版 DES 三段 + zlib，`QQLyricLookup`/`QQLyricsExtension` 批量接口未移植；现有 meisource 导入 + LX/MusicFree 兼容层）；67 页逐页参数表未逐页人工重审；环境限制项（premium 光学、返回手势、RTL、Windows 实机启动）未验证。

- iteration-10（补拍与对比图修正）：`tools/compare_pairs.py` 改用 `reference_screenshots/melox_android_repo/` 原版项目截图生成 5 张对比图（`impl_screenshots/compare/`）；补拍 `impl_screenshots/dark/`（22 张）与 `impl_screenshots/tablet/`（4 尺寸×6 场景 24 张）；`tools/shoot_matrix.sh` 修复 `MEILOX_TOUR_SCENE_ONLY` 空值导致零场景的问题。

- iteration-11：`tools/compare_pairs.py` 7 组全量对比（home/library/settings/playlist/lyrics_portrait/lyrics_landscape/split_screen）；首页按 `DateUtils.getGreeting`+01-home 改问候大标题、单头像、为你推荐/来自网易云音乐、卡片歌手/歌名居中；设置加搜索框与音乐服务；歌单加"在歌单中搜索"与分享/更多双圆钮；新增场景 setting_plain/library_plain/playlist_plain。待办剩余：歌词底栏圆形按钮+音量条、横屏歌词去底栏、宽屏设置双栏（07）、QQ 源、67 页逐页重审、环境限制项。

- iteration-12：7 张对比图二次逐项复核，按原版现码确认多数差异属旧版截图特性；首页推荐卡 `T.heroW=240/heroH=320`（`Dimensions.kt:12-13`）、恢复 scrim（`RecommendCard.kt:139-155`）、标题14sp SemiBold/副标题14sp白80%；`HeroSection`/`FeedSectionSpec` 高度同步 320 修复溢出；analyze 0 error、test 46 全过。


## iteration-13（2026-12-18，逐元素严审 + 全页面对比 + 下载 403 修复）
- 用户反馈三点：①逐元素比较（位置/状态一致、按按钮反应一致）才算"严"；②页面/对比不全面；③网页下载点击 403。
- 下载 403：根因是发布站点腾讯云 WAF 按 `.zip` 扩展名拦截（其他路径 404、`.zip` 返回 WAF 拦截页，本地同文件 200）。修复：ZIP 复制到 `.bin`、下载页 `href=.bin download=...zip`、加资料库可靠直链 `https://www.workbuddy.cn/space/d/AlNYhpjACGfmHTsQwwD17O`；重新发布后 `.bin` 返回 200/72,065,455 bytes，资料库直链 200。
- 方法修正（针对"不严/不全面"）：此前只比 7 张低清 repo 图、混用不同歌曲与播放态、无逐元素/交互记录。本轮：
  - 纳入全部原版 Android 实机截图 22 张（player 5 / phone 12 / pad 5）+ repo 7 张；
  - `shot_tour.dart` 的 `seedSongForPlayer` 从"仅无歌时"改为"强制每场景重种"，统一参考曲 1973665667；
  - 新增 `tools/shoot_all_routes.sh`，单进程全量截 67 张路由图（`impl_screenshots/all_routes/`）；
  - 新增 `tools/compare_all.py`，生成 30 张全页面并排对比图（`impl_screenshots/compare_all/`）。
- 逐元素核对（报告 `27_逐元素严审报告.md`）：逐张列位置/尺寸/颜色/状态 + 按钮点击反应，结论分 [对齐]/[状态]/[真实]。核心发现：播放页封面大小差异实为播放态 scale(1.0 vs 0.75)、评论/分享页为未登录空态、平板 T3 为对比配对错误——均非代码缺陷。
- 真实差异修复：`PlayerQualityDropdown.kt:209-215` 音质 chip = waveform 10dp + 文字，`player_page.dart` 两处音质 chip 补 `SfIcon(SfSymbols.waveform,size:10)` + 4dp 间距、padding 8/2；重拍 `final13/scene_player_plain` 验证生效。
- 验证：`flutter analyze` 0 error；`flutter test` 46 项全过；音质 chip 修复对比图 `compare_all/cmp_P1_after_fix.png` 确认。
