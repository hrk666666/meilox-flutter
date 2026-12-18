# iteration-14：Windows 实机音频 / 播放器手势与逐元素 / 宽屏侧栏

日期：2026-12-18

## 1. Windows 音频链路（已实测）

原实现假设 Windows 下 mpv 的 stdin 与 `--term-status-msg` 可用；本机用 `third_party/mpv/mpv.exe` (v0.42) 实测两者在重定向 stdin/stdout 时均为空，`loadfile` 不执行。另外 `dart:io` 的 `File` 无法打开 `\\.\pipe\...`（errno 53）。

修复 `lib/playback/audio_engine.dart`：
- Windows 分支改用 Win32 FFI：`CreateFileW` 连接 mpv `--input-ipc-server=\\.\pipe\meilox-mpv-*`、`WriteFile` 发 JSON 命令、`PeekNamedPipe + ReadFile` 8ms 轮询（不阻塞 UI isolate）。
- `observe_property` 推送 `time-pos / pause / duration`，`end-file` 继续驱动队列；`--ao` 不强制，默认走系统输出（`MEILOX_MPV_AO` 可覆盖）。
- 找不到 mpv 时沿 exe 目录向上查 `third_party\mpv\mpv.exe`（开发/构建态直接可用），另支持 `MEILOX_MPV`。

验证：`MEILOX_AUDIO_SMOKE=1 MEILOX_MPV=... flutter test test/audio_engine_windows_test.dart` 通过（真实歌曲 `1973665667` 流）：加载 4s 后 `pos=1910ms / dur=295940ms`，暂停后 700→1500ms 位置保持 `1980ms`，seek 20s 后 `20851ms`。

## 2. Windows 构建链

- 补编 `assets/native/windows-x64/quickjs.dll`（项目 `third_party/quickjs`，NDK clang-cl 编译，导出 188 个 `JS_*`/`js_*` 符号），并加入 `pubspec.yaml` assets；插件运行测试恢复通过。
- 本机 VS 2022 缺 Visual Studio Installer 的 CMake 组件，Flutter 校验失败；无管理员权限，改用 `.box-agent-scratch/` 中的虚拟 VS 工具链（目录联接真实 MSVC + 便携 CMake/Ninja + `PROGRAMFILES(X86)` 进程级覆盖）完成标准 `flutter build windows --release --no-pub`，产物 `build/windows/x64/runner/Release/meilox.exe`。
- 同时关闭了无用的 `enable-linux-desktop`（否则 Windows 下也会尝试给 `linux/` 建符号链接而报 symlink 错）。

## 3. 播放器返回手势与转场

- 新增 `lib/design_system/navigation/player_route.dart`：`opaque:false` 的底部滑入/滑出路由，保留下层页面，系统返回和返回键与下拉同一方向。
- `player_page.dart`：整页 `Transform.translate` 跟手下拉（横竖屏均可用），松手回弹（240ms easeOutCubic）；超过 18% 高度或速度 >550 时用 190ms 动画滑出后 `removeRoute`，避免“下拉却横向退场”。
- `PopScope` + `_closeDetailIfOpen()`：歌词/平板右栏打开时系统返回先回封面，再返回才收起播放器（对应原版 `AppleMusicPlayer` BackHandler）。
- 新增 `test/player_gesture_test.dart`：拖拽时 `PlayerBackdrop` 实际位移 >150，松手后 `PlayerPage` 移除，通过。

## 4. 播放器逐元素/参数

- 进度条抽成 `_PlayerProgressSlider`：静止 7dp/轨道 0.6/文字 0.45，按住或拖动弹簧（damping 0.6, stiffness 200）到 12dp/1.05×/0.8/0.62；封面页、歌词页、平板共用。
- 传输键 `_TransportButton`：改为原版 `PlayerControls.kt` 的白色 10% 圆形水洗（40ms 进 / 300ms 出），去除错误缩放和常驻圆盘；极短点击保持 40ms。
- 底栏 `_PlayerIconButton`：48dp 命中区，未选中按下 alpha 0.6；歌词页选中项 36dp 白圆 + SVG 路径解析后的 `BlendMode.clear` 图标挖空（`quote.bubble.fill`）。
- 封面尺寸按原版 `AppleMusicPlayer.kt`：`min(width-52, height-300-topSafe-16)`（矮屏 220）；暂停态 0.75 缩放改为绕中心（原版 `appleMusicArtworkFrame`），平板/横屏同步 0.75；修复此前 820 竖屏封面绕左上角缩小、左边贴边的偏差。
- 播放模式：修正 `cyclePlayMode` 注释为 `repeat -> shuffle -> repeat.1 -> repeat`；持久化 `player.playMode`；EOF 在 repeat.one 下重播当前曲，不跳下一首。

## 5. 宽屏/平板导航与性能

- `wide_top_navigation.dart`：顶部改为一个连续 `GlassContainer` 胶囊（sidebarbutton + 选中标签胶囊 + 标签 + 搜索），不再显示为三个分离玻璃控件；选中态用内容色胶囊+加粗，不再误用 accent 色。
- `wide_sidebar.dart`：新增 `WideSidebarDrawer`：遮罩 0→20% 淡入 + 侧栏左侧滑入（300ms easeOutCubic）/滑出（240ms）；收起完成后返回 `SizedBox.shrink()`，不再常驻离屏 GlassContainer（降低 GPU 占用并消除返回时闪烁）；补 `MediaQuery.padding` 安全区；`WideAwareRoute` 加 `PopScope`，侧栏打开时系统返回先收侧栏。
- 测试：`test/widget_test.dart` 宽广屏断言更新为单个 `GlassContainer` 胶囊 + sidebar 图标；新增侧栏滑入动画测试。

## 6. 点歌自动播放与假弹窗

- `playTrack(track, {autoplay})`：列表/歌单/专辑“播放全部”/每日推荐/本地歌曲/音源页/队列点歌全部传 `autoplay:true`，点击即通过 mpv 起播；自动化种子仍默认暂停。
- 账号登录：新增 `lib/api/netease_login_service.dart`，通过内置网易云插件 `feature.invoke` 调用 `requestMobileSmsCode / loginWithMobileSms / loginWithMobilePassword`，保存插件会话存储与 cookie，启动时把 cookie 注入 `MusicRepository().client`；`account_login_page.dart` 移除“此构建暂未开放登录”假弹窗，接真实发送验证码倒计时、提交与错误展示；`account_web_login_page.dart` 保存 cookie 同时更新客户端；账号主页显示真实昵称。
- 歌单页：分享真实写入剪贴板（`https://music.163.com/#/playlist?id=`）；下载跳转 `download_manage`；未登录收藏跳登录；专辑歌手文字可点击并带 `artistId` 进入歌手页。
- 真机插件分发测试：`test/plugin_runtime_test.dart` 新增 `login.requestMobileSmsCode` 路由至 URS 的断言。

## 7. 已知缺口（未在本轮关闭）

- 登录插件遇到需要宿主 native effect（`hostEffect`，如 URS 分段 continuation / `netease.securityHeaders`）时会显示明确错误，不伪造成功；完整原生安全组件仍需宿主实现。
- 67 页中仍有大量页面为静态/简化数据（如评论、歌曲百科、听歌统计、播客详情、部分账号安全页），不是本轮全部 1:1 完成。
- 首页/其他页面在宽屏高帧率下的卡顿需在真机 GPU 上继续 profile；本轮先移除了侧栏收起态常驻玻璃层。
- QQ 音乐原生源/QRC 解密、67 页逐页参数重审仍为待办。

## 8. 验证证据

- 构建：`build/windows/x64/runner/Release/meilox.exe`（`flutter build windows --release --no-pub` 成功）
- 截图：`docs/ui_audit/impl_screenshots/win_test/`（首轮 5 尺寸）与 `win_check/`（重拍）
- 测试：`test/audio_engine_windows_test.dart` smoke 通过；`player_gesture_test.dart` 通过；`flutter analyze` 0 error。
