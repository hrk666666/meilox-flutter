# MeiloX · Flutter 客户端（1:1 复刻）

MeiloX（Android 原版，包名 `com.neoruaa.meilox`）的 Flutter 一比一复刻：
所有页面、元素的位置 / 尺寸 / 颜色 / 状态、按钮点击反应都以原版为准。

原版 Android 仓库：<https://github.com/NEORUAA/MeiloX>（GPL-3.0）。

| 目录 | 内容 |
|---|---|
| `flutter-app/` | Flutter 客户端（路由与原版 `Screen.kt` 一一对应） |
| `reference-original-android/` | 原版 Android 源码，作为唯一对齐依据 |
| `flutter-app/docs/ui_audit/` | 逐页对齐审计、差异清单、实现截图 |

登录（二维码握手、Cookie 校验）与 eapi / weapi 请求加密参考了
[MeloX](https://github.com/youshen2/MeloX) 的实现。

## 构建

需要 Flutter 3.50.3（与 `pubspec.lock` 一致）。

```bash
cd flutter-app
flutter pub get
flutter analyze
flutter test
flutter build windows --release   # 或 linux / web
```

Windows 端音频由 mpv 内核真实解码输出，运行时需要 `mpv.exe`（见下）。

## 仓库未包含的内容

| 路径 | 原因 | 怎么补 |
|---|---|---|
| `flutter-app/third_party/mpv/` | 第三方二进制（约 124 MB） | 下载 mpv Windows 发行版，解压到该目录 |
| `flutter-app/docs/ui_audit/reference_screenshots/` | 第三方参考截图 | 需要时自行获取 |
| `flutter-app/build/`、`windows/flutter/ephemeral/`、`.dart_tool/` | 构建产物与工具缓存 | 重新构建生成 |

## 第三方组件

- `liquid_glass_widgets`（MIT）— 全部玻璃组件
- `third_party/quickjs/` — 音源插件运行时，许可证见该目录 `LICENSE`
- mpv — 音频播放内核（仓库未附带二进制）
- 其余 Dart 依赖的许可证以各自 pub 包为准

## 许可

本项目按 **GNU General Public License v3.0** 发布，见 [LICENSE](LICENSE)。
原版 MeiloX 与参考实现 MeloX 同为 GPL-3.0。
