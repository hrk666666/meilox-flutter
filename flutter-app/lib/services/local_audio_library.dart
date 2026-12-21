import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';

import '../domain/models.dart';
import '../state/settings_store.dart';

class LocalAudioLibrary {
  static const _entryKey = 'library.local.audioEntries';
  static const _directoryKey = 'library.local.audioDirectory';
  static const _channel = MethodChannel('com.meilox.meilox/local_audio');
  static const _extensions = {
    'mp3',
    'flac',
    'm4a',
    'aac',
    'wav',
    'ogg',
    'opus',
    'aiff',
    'ape',
    'wma',
  };

  static List<Track> get tracks {
    try {
      final data = jsonDecode(SettingsStore.I.s(_entryKey, '[]'));
      return (data as List).whereType<Map>().map(_parse).nonNulls.toList();
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  static Future<bool> scan({bool chooseFolder = true}) async {
    final List<Map> entries;
    if (Platform.isAndroid) {
      final result = await _channel.invokeListMethod<Map>('scan');
      if (result == null) return false;
      entries = result;
    } else {
      final preferences = SettingsStore.I;
      final saved = preferences.s(_directoryKey, '');
      final directory = chooseFolder || saved.isEmpty
          ? await getDirectoryPath(
              initialDirectory: saved.isEmpty ? null : saved,
            )
          : saved;
      if (directory == null) return false;
      entries = await _scanDirectory(Directory(directory));
      preferences.set(_directoryKey, directory);
    }
    SettingsStore.I.set(_entryKey, jsonEncode(entries));
    return true;
  }

  static Future<List<Map<String, Object?>>> _scanDirectory(
    Directory directory,
  ) async {
    final result = <Map<String, Object?>>[];
    await for (final item in directory.list(
      recursive: true,
      followLinks: false,
    )) {
      if (item is! File) continue;
      final leaf = item.uri.pathSegments.last;
      final dot = leaf.lastIndexOf('.');
      if (dot < 1 ||
          !_extensions.contains(leaf.substring(dot + 1).toLowerCase())) {
        continue;
      }
      result.add({
        'title': leaf.substring(0, dot),
        'uri': item.absolute.uri.toString(),
      });
    }
    result.sort(
      (a, b) => a['title'].toString().toLowerCase().compareTo(
        b['title'].toString().toLowerCase(),
      ),
    );
    return result;
  }

  static Track? _parse(Map row) {
    final raw = row['uri'];
    if (raw is! String || raw.isEmpty) return null;
    final uri = Uri.tryParse(raw);
    if (uri == null || !const {'file', 'content'}.contains(uri.scheme)) {
      return null;
    }
    final key = sha256.convert(utf8.encode(raw)).toString();
    final id = int.parse(key.substring(0, 12), radix: 16);
    return Track(
      id: id == 0 ? 1 : id,
      title: row['title']?.toString() ?? '',
      artist: row['artist']?.toString() ?? '',
      album: row['album']?.toString() ?? '',
      duration: Duration(milliseconds: (row['duration'] as num?)?.toInt() ?? 0),
      palette: const Palette(Color(0xFF657486), Color(0xFF9CAFCA)),
      glyph: '',
      localUri: raw,
      ref: MediaRef(providerId: 'local', sourceId: key),
    );
  }
}
