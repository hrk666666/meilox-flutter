/// Adapters that translate upstream `.meisource` results into the app's
/// domain models. Used by [MusicRepository] when the plugin backend is
/// enabled via `MEILOX_USE_PLUGIN=1`.
library;

import 'dart:io';

import 'package:flutter/painting.dart';

import '../domain/models.dart';
import 'plugin.dart';

/// Loads the bundled upstream NetEase `.meisource` plugin from its unpacked
/// asset directory. Throws when the assets are unavailable.
Future<SourcePlugin> loadBundledNetEasePlugin({
  PluginNetwork? network,
  String directory = 'assets/plugins/netease',
}) async {
  final loaded = loadPluginDirectory(directory);
  return SourcePlugin(
    manifest: loaded.manifest,
    script: loaded.script,
    network: network ?? HttpPluginNetwork(),
  );
}

/// True when the plugin backend was requested at build/run time.
bool get pluginBackendRequested =>
    Platform.environment['MEILOX_USE_PLUGIN'] == '1';

/// Converts a plugin `catalog.search` result into domain [Track]s.
///
/// The upstream plugin normalizes NetEase JSON into:
/// `{items:[{type:'track', track:{trackId,title,artists:[{name}],album:{title},
/// durationMs,artworkUrl}}]}` or a bare `{tracks:[...]}` depending on apiVersion.
List<Track> tracksFromPluginResult(Object? result) {
  if (result == null) return const [];
  final root = result is Map<String, dynamic> ? result : <String, dynamic>{};
  final candidates = <dynamic>[
    ..._asList(root['items']),
    ..._asList(root['tracks']),
    ..._asList(root['songs']),
    ..._asList(root['result'] is Map ? (root['result'] as Map)['songs'] : null),
  ];
  final tracks = <Track>[];
  for (final candidate in candidates) {
    final item = candidate is Map ? candidate : const <dynamic, dynamic>{};
    final detail = (item['track'] is Map ? item['track'] : item) as Map;
    if (detail['title'] == null && detail['name'] == null) continue;
    final id = _intOf(detail['trackId'] ?? detail['id']);
    final title = (detail['title'] ?? detail['name'] ?? '').toString();
    final artists = (detail['artists'] as List? ?? const [])
        .whereType<Map>()
        .map((a) => (a['name'] ?? '').toString())
        .where((s) => s.isNotEmpty)
        .join(' / ');
    final albumMap = detail['album'] is Map ? detail['album'] as Map : const {};
    final album = (albumMap['title'] ?? albumMap['name'] ?? '').toString();
    final art = (detail['artworkUrl'] ??
            detail['picUrl'] ??
            albumMap['artworkUrl'] ??
            '')
        .toString();
    final duration = _intOf(detail['durationMs'] ?? detail['dt']);
    tracks.add(Track(
      id: id,
      title: title,
      artist: artists,
      album: album,
      palette: const Palette(
        Color(0xFF2E5A8C),
        Color(0xFF6E9FD0),
        Color(0xFF1B3A61),
      ),
      glyph: '',
      artworkUrl: art.isEmpty ? null : art,
      duration: Duration(milliseconds: duration),
      ref: MediaRef(
        providerId: 'plugin',
        instanceId: 'local',
        accountId: '',
        sourceId: '$id',
      ),
    ));
  }
  return tracks;
}

List<dynamic> _asList(Object? value) =>
    value is List ? List<dynamic>.from(value) : const <dynamic>[];

int _intOf(Object? value) =>
    value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;
