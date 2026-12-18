/// Loads upstream `.meisource` packages (zip with `manifest.json` + JS entry).
library;

import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';

import 'plugin_manifest.dart';

class LoadedPlugin {
  const LoadedPlugin({required this.manifest, required this.script});

  final PluginManifest manifest;
  final String script;
}

/// Installs a plugin from a `.meisource` archive into [directory].
///
/// The archive layout, ID validation and entry filename match
/// `ScriptPluginManager.kt`: exactly `manifest.json`, `index.js` and license
/// files, with no duplicate or nested paths.
Future<LoadedPlugin> installMeisource(
  String path,
  String directory,
) async {
  final bytes = File(path).readAsBytesSync();
  final archive = ZipDecoder().decodeBytes(bytes, verify: true);
  final files = <String, List<int>>{};
  for (final entry in archive.files) {
    final name = entry.name;
    if (entry.isFile) {
      if (name.contains('/') || name.contains('\\') || name == '..') {
        throw const FormatException('Plugin contains a nested path');
      }
      if (files.containsKey(name)) {
        throw const FormatException('Duplicate plugin entry');
      }
      files[name] = entry.content as List<int>;
    }
  }
  final manifestBytes = files['manifest.json'];
  if (manifestBytes == null) {
    throw const FormatException('Plugin missing manifest.json');
  }
  final manifest = PluginManifest.parse(utf8.decode(manifestBytes));
  if (files[manifest.entry] == null) {
    throw FormatException('Plugin missing ${manifest.entry}');
  }
  final target = Directory(directory);
  if (!target.existsSync()) target.createSync(recursive: true);
  for (final MapEntry(key: name, value: content) in files.entries) {
    File('${target.path}/$name').writeAsBytesSync(content);
  }
  return LoadedPlugin(
    manifest: manifest,
    script: utf8.decode(files[manifest.entry]!),
  );
}

/// Loads an already unpacked plugin directory.
LoadedPlugin loadPluginDirectory(String directory) {
  final manifest =
      PluginManifest.parse(File('$directory/manifest.json').readAsStringSync());
  return LoadedPlugin(
    manifest: manifest,
    script: File('$directory/${manifest.entry}').readAsStringSync(),
  );
}
