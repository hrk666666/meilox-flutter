import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';

Pointer<Char> _cs(String s) {
  final bytes = s.codeUnits;
  final p = calloc<Char>(bytes.length + 1);
  for (var i = 0; i < bytes.length; i++) {
    p[i] = bytes[i];
  }
  p[bytes.length] = 0;
  return p;
}

void main() {
  const p = '/root/.pub-cache/hosted/pub.dev/quickjs-1.0.1/src/libquickjs.so';
  if (!File(p).existsSync()) throw 'no so';
  final dl = DynamicLibrary.process();
  final dlopen = dl.lookupFunction<
      Pointer<Void> Function(Pointer<Char>, Int32),
      Pointer<Void> Function(Pointer<Char>, int)>('dlopen');
  final cp = _cs(p);
  final h = dlopen(cp, 0x100 | 0x2); // RTLD_GLOBAL | RTLD_NOW
  calloc.free(cp);
  print('handle=$h');
  final dlsym = dl.lookupFunction<
      Pointer<Void> Function(Pointer<Void>, Pointer<Char>),
      Pointer<Void> Function(Pointer<Void>, Pointer<Char>)>('dlsym');
  final sym = _cs('JS_NewRuntime');
  print('JS_NewRuntime_in_lib=${dlsym(h, sym)}');
  calloc.free(sym);
  try {
    final procSym = dl.lookup<NativeFunction<Void Function()>>('JS_FreeRuntime');
    print('process_lookup_JS_FreeRuntime=$procSym');
  } catch (e) {
    print('process_lookup_failed=$e');
  }
}
