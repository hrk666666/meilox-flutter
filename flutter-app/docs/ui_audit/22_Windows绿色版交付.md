# 22 Windows 绿色版交付

## 最新版（iteration-12，2026-12-18 02:26）

- 产物：`dist/meilox-windows-x64-portable.zip`（git 忽略，本地交付）
- 大小：72,065,455 bytes（约 68.7 MiB，含随包 mpv 播放内核）
- SHA256：`8f925a36614c3161a1c9e1c096c3cf3562a647092c16427369d44f78658d3bbe`
- 构建方式：`bash scripts/build_windows_cross.sh`（Linux 上 mingw-w64 + wine 交叉构建）
- 包含：`meilox.exe`、`flutter_windows.dll`、`data/app.so`、`data/icudtl.dat`、`data/flutter_assets/`、`mpv/mpv.exe`、`mpv/mpv.com`、`mpv/d3dcompiler_43.dll`、`使用说明.txt`
- 包内 mpv 来源：`shinchiro/mpv-winbuild-cmake` 的 `mpv-x86_64-20261210-git-afd386480c.7z`（解压到 `third_party/mpv/`），脚本自动拷入 `mpv/`，`AudioEngine._findMpv` Windows 分支按 `exe同目录/mpv.exe`、`exe同目录/mpv\mpv.exe` 查找。
- 本轮代码：逐字歌词（网易云 yrc）、真实音频播放内核（mpv，Linux JSON IPC / Windows 命名管道+stdin+term-status-msg）、队列删除/清空/排序快照、账号 uid 写入 MediaRef.accountId。
- 校验：`unzip -l` 含上述全部文件；Linux 侧 `flutter analyze` 0 error、`flutter test` 46 项通过；Linux 侧 mpv 实测真实播放/seek/pause 生效。
- 未验证：无 Windows/GPU 环境，未在 Windows 实机启动 GUI 与验证 WASAPI 出声，标注为环境限制。

## 历史记录（iteration-5，2026-12-18 00:02）

- 大小：22,194,366 bytes；SHA256 `fbee108a303b8b3fc8f86269971fc259b04b8090396d3570cd63d95c2e4f314d`
- 修复：链接附加 `-Wl,-Bstatic -lwinpthread -Wl,-Bdynamic` 解决 QuickJS pthread 符号；导出符号检查改 `case` 匹配避免 pipefail 下 SIGPIPE 误判。
