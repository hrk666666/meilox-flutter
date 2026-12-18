#!/usr/bin/env bash
# 在 Linux 上交叉构建 Windows x64 绿色版（无需 Windows 机器）
# 依赖：mingw-w64、wine64、Flutter SDK（已包含 windows 桌面引擎产物）
# 用法：bash scripts/build_windows_cross.sh
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FLUTTER="${FLUTTER:-/opt/flutter}"
ENGINE="$FLUTTER/bin/cache/artifacts/engine"
WIN_ENGINE="$ENGINE/windows-x64-release"
CROSS="x86_64-w64-mingw32"
export WINEPREFIX="${WINEPREFIX:-/tmp/wineprefix}"
export WINEARCH=win64
export WINEDEBUG=-all

cd "$ROOT"

echo "[1/6] 准备 Windows 引擎产物"
if [ ! -f "$WIN_ENGINE/flutter_windows.dll" ]; then
  "$FLUTTER/bin/flutter" precache --windows
fi
# icudtl.dat 与平台无关，precache 未提供时从 linux 引擎复制
for d in windows-x64 windows-x64-release windows-x64-profile windows-x64-debug; do
  if [ -d "$ENGINE/$d" ] && [ ! -f "$ENGINE/$d/icudtl.dat" ]; then
    cp "$ENGINE/linux-x64/icudtl.dat" "$ENGINE/$d/icudtl.dat"
  fi
done
# 用 wine 包装 Windows 版 gen_snapshot.exe，使 flutter assemble 能在 Linux 上完成 AOT
if [ -f "$WIN_ENGINE/gen_snapshot.exe" ] && [ ! -f "$WIN_ENGINE/gen_snapshot.real.exe" ]; then
  mv "$WIN_ENGINE/gen_snapshot.exe" "$WIN_ENGINE/gen_snapshot.real.exe"
fi
cat > "$WIN_ENGINE/gen_snapshot" <<EOF
#!/bin/sh
WINEPREFIX="$WINEPREFIX" WINEARCH=win64 WINEDEBUG=-all exec wine "$WIN_ENGINE/gen_snapshot.real.exe" "\$@"
EOF
chmod +x "$WIN_ENGINE/gen_snapshot"
cp "$WIN_ENGINE/gen_snapshot" "$WIN_ENGINE/gen_snapshot.exe"

echo "[2/6] AOT 编译 Dart 与打包资源"
mkdir -p "$WINEPREFIX"
rm -rf build/win_cross
env 'PROGRAMFILES(X86)=C:\Program Files (x86)' 'PROGRAMFILES=C:\Program Files' \
  "$FLUTTER/bin/flutter" assemble --output=build/win_cross \
  -dTargetPlatform=windows-x64 -dBuildMode=release -dTargetFile=lib/main.dart \
  -dTreeShakeIcons=true -dDartObfuscation=false \
  release_bundle_windows-x64_assets 2>&1 | tail -5 || true
if [ ! -f build/win_cross/windows/app.so ]; then
  echo "ERROR: app.so 未生成" >&2
  exit 1
fi

echo "[3/6] 交叉编译 runner"
rm -rf build/win_obj build/win_release
mkdir -p build/win_obj build/win_release
BUILD_FLAGS=(-std=c++17 -O2 -municode -DUNICODE -D_UNICODE -DNOMINMAX -DWIN32_LEAN_AND_MEAN \
  -I windows/runner -I windows/flutter/ephemeral \
  -I windows/flutter/ephemeral/cpp_client_wrapper/include \
  -I windows/flutter/ephemeral/cpp_client_wrapper -I windows)
for f in windows/runner/main.cpp windows/runner/flutter_window.cpp windows/runner/utils.cpp \
  windows/runner/win32_window.cpp windows/flutter/generated_plugin_registrant.cc \
  windows/flutter/ephemeral/cpp_client_wrapper/core_implementations.cc \
  windows/flutter/ephemeral/cpp_client_wrapper/flutter_engine.cc \
  windows/flutter/ephemeral/cpp_client_wrapper/flutter_view_controller.cc \
  windows/flutter/ephemeral/cpp_client_wrapper/standard_codec.cc \
  windows/flutter/ephemeral/cpp_client_wrapper/plugin_registrar.cc; do
  "$CROSS-g++" "${BUILD_FLAGS[@]}" -c "$f" -o "build/win_obj/$(basename "$f" .cpp).o" || exit 1
done
cat > build/win_release/cross.rc <<'EOF'
#include <winresrc.h>
IDI_APP_ICON ICON "windows/runner/resources/app_icon.ico"
CREATEPROCESS_MANIFEST_RESOURCE_ID RT_MANIFEST "windows/runner/runner.exe.manifest"
EOF
"$CROSS-windres" -O coff -F pe-x86-64 build/win_release/cross.rc -o build/win_release/runner.res || exit 1

echo "[3b/6] 静态链接 QuickJS 并导出 JS_* 符号（@Native 从 exe 模块解析）"
mkdir -p build/win_qjs
for f in quickjs.c libregexp.c libunicode.c cutils.c libbf.c; do
  "$CROSS-gcc" -O2 -D_GNU_SOURCE -D__USE_MINGW_ANSI_STDIO -DCONFIG_VERSION='"2024-01-13"' \
    -I third_party/quickjs -c "third_party/quickjs/$f" -o "build/win_qjs/${f%.c}.o" || exit 1
done
# --export-all-symbols：QuickJS 的 JS_*/js_* 全部进 exe 导出表，@Native 通过
# GetProcAddress(GetModuleHandle(NULL), ...) 解析。
"$CROSS-g++" -municode -mwindows -Wl,--export-all-symbols -o build/win_release/meilox.exe \
  build/win_obj/*.o build/win_qjs/*.o build/win_release/runner.res \
  -Lwindows/flutter/ephemeral -l:flutter_windows.dll.lib \
  -ldwmapi -lole32 -loleaut32 -luuid -lshlwapi -lcomctl32 -luxtheme -lwindowscodecs \
  -lgdi32 -luser32 -lshell32 -ladvapi32 -lwinmm -lws2_32 \
  -Wl,-Bstatic -lwinpthread -Wl,-Bdynamic \
  -static-libgcc -static-libstdc++ -Wl,-s || exit 1
EXPORTS="$("$CROSS-objdump" -p build/win_release/meilox.exe)"
case "$EXPORTS" in
  *JS_NewRuntime*) ;;
  *) echo "ERROR: meilox.exe 未导出 JS_NewRuntime" >&2; exit 1 ;;
esac

echo "[4/6] 组装绿色版目录"
if [ ! -d build/linux/x64/release/bundle/data/flutter_assets ]; then
  "$FLUTTER/bin/flutter" build linux --release
fi
rm -rf build/windows_portable
mkdir -p build/windows_portable/data
cp build/win_release/meilox.exe build/windows_portable/
cp "$WIN_ENGINE/flutter_windows.dll" build/windows_portable/
cp "$WIN_ENGINE/icudtl.dat" build/windows_portable/data/
cp build/win_cross/windows/app.so build/windows_portable/data/app.so
cp scripts/windows_portable_readme.txt build/windows_portable/使用说明.txt
cp -r build/linux/x64/release/bundle/data/flutter_assets build/windows_portable/data/flutter_assets
# 内置 mpv 作为真实音频播放内核（对应原版 media3/ExoPlayer 职责）
mkdir -p build/windows_portable/mpv
cp third_party/mpv/mpv.exe third_party/mpv/mpv.com third_party/mpv/d3dcompiler_43.dll build/windows_portable/mpv/

echo "[5/6] 校验产物"
IMPORTS="$("$CROSS-objdump" -p build/windows_portable/meilox.exe | grep -i 'DLL Name')"
case "$IMPORTS" in
  *flutter_windows.dll*) ;;
  *) echo "ERROR: exe 未链接 flutter_windows.dll" >&2; exit 1 ;;
esac
for f in meilox.exe flutter_windows.dll data/app.so data/icudtl.dat data/flutter_assets/AssetManifest.bin mpv/mpv.exe mpv/d3dcompiler_43.dll; do
  [ -s "build/windows_portable/$f" ] || { echo "ERROR: 缺少 $f" >&2; exit 1; }
done

echo "[6/6] 打包 zip"
mkdir -p dist
rm -f dist/meilox-windows-x64-portable.zip
(cd build/windows_portable && zip -qr -9 "$ROOT/dist/meilox-windows-x64-portable.zip" .)
ls -la dist/meilox-windows-x64-portable.zip
echo "DONE: dist/meilox-windows-x64-portable.zip"
