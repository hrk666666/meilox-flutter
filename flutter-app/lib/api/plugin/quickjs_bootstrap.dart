import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

/// Loads the bundled QuickJS native library into the process so that the
/// `@Native` symbols used by `package:quickjs` resolve without an external
/// `LD_PRELOAD` / `DYLD_INSERT_LIBRARIES`.
///
/// The library is shipped as a normal Flutter asset (see `assets/native/`),
/// extracted to the system temp directory, then opened with
/// `RTLD_GLOBAL | RTLD_NOW`. On POSIX `dlopen` with `RTLD_GLOBAL` publishes
/// the symbols process-wide, which is exactly where `@Native` resolution
/// looks. Windows uses `LoadLibraryEx` and relies on the launcher linking
/// QuickJS statically (see `scripts/build_windows_cross.sh`); a bundled DLL
/// is a fallback for developer builds.
class QuickJsBootstrap {
  QuickJsBootstrap._();

  static bool _loaded = false;
  static Future<bool>? _loading;
  static String? _lastError;

  static bool get isLoaded => _loaded;
  static String? get lastError => _lastError;

  /// Ensures the native library is present. Safe to call repeatedly.
  /// Returns `true` when symbols are available.
  static Future<bool> ensureLoaded() {
    if (_loaded) return Future.value(true);
    return _loading ??= _load().whenComplete(() => _loading = null);
  }

  static Future<bool> _load() async {
    if (_loaded) return true;
    // Symbols may already be present: statically linked into the runner
    // (Windows builds) or preloaded by the host process.
    try {
      if (DynamicLibrary.process().providesSymbol('JS_NewRuntime')) {
        _loaded = true;
        return true;
      }
    } catch (_) {
      // Fall through to dynamic loading.
    }
    if (Platform.isAndroid) {
      if (sizeOf<IntPtr>() != 8) {
        _lastError = 'QuickJS requires a 64-bit Android process';
        return false;
      }
      try {
        // Search the APK's native libraries and publish to @Native.
        _loaded = _publishPosixSymbols('libquickjs.so');
      } catch (_) {
        _loaded = false;
      }
      if (!_loaded) _lastError = 'Unable to load the Android QuickJS library';
      return _loaded;
    }
    if (Platform.isIOS) {
      _lastError = 'QuickJS native library not bundled for iOS';
      return false;
    }

    final asset = _assetPath;
    if (asset == null) {
      _lastError = 'No QuickJS asset for ${Platform.operatingSystem}-$_arch';
      return false;
    }

    try {
      Uint8List bytes;
      try {
        final data = await rootBundle.load(asset);
        bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } catch (_) {
        // Test / developer environments do not bundle Flutter assets. Fall
        // back to the checked-in copy under the repository root.
        final src = File(asset);
        if (!src.existsSync()) rethrow;
        bytes = await src.readAsBytes();
      }
      final name = p.basename(asset);
      final dir = await Directory.systemTemp.createTemp('meilox_quickjs_');
      final libPath = p.join(dir.path, name);
      await File(libPath).writeAsBytes(bytes, flush: true);

      final proc = DynamicLibrary.process();
      if (Platform.isWindows) {
        final load = proc
            .lookupFunction<
              Pointer<Void> Function(Pointer<Char>),
              Pointer<Void> Function(Pointer<Char>)
            >('LoadLibraryA');
        final handle = load(_cString(libPath));
        _loaded = handle.address != 0;
      } else {
        _loaded = _publishPosixSymbols(libPath);
      }
      if (!_loaded) {
        _lastError = 'dlopen/LoadLibrary failed for $libPath';
      }
    } catch (e) {
      _lastError = e.toString();
      _loaded = false;
    }
    return _loaded;
  }

  static bool _publishPosixSymbols(String library) {
    final dlopen = DynamicLibrary.process()
        .lookupFunction<
          Pointer<Void> Function(Pointer<Char>, Int32),
          Pointer<Void> Function(Pointer<Char>, int)
        >('dlopen');
    final name = _cString(library);
    try {
      final global = Platform.isMacOS ? 0x8 : 0x100;
      return dlopen(name, global | 0x2).address != 0;
    } finally {
      calloc.free(name);
    }
  }

  static String get _arch {
    final a =
        Platform.environment['PROCESSOR_ARCHITECTURE']?.toLowerCase() ?? '';
    if (a.contains('arm') || a.contains('aarch')) return 'arm64';
    return 'x64';
  }

  static String? get _assetPath {
    if (Platform.isLinux) return 'assets/native/linux-x64/libquickjs.so';
    if (Platform.isMacOS) return 'assets/native/macos-$_arch/libquickjs.dylib';
    if (Platform.isWindows) return 'assets/native/windows-$_arch/quickjs.dll';
    return null;
  }

  static Pointer<Char> _cString(String s) {
    final units = utf8.encode(s);
    final ptr = calloc<Char>(units.length + 1);
    for (var i = 0; i < units.length; i++) {
      ptr[i] = units[i];
    }
    ptr[units.length] = 0;
    return ptr;
  }
}
