import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../state/settings_store.dart';
import 'plugin/plugin_manifest.dart';
import 'plugin/plugin_runtime.dart';

/// A plugin write operation that could not be completed, with a message that
/// names the real cause instead of a generic failure.
class NeteaseCollectionException implements Exception {
  const NeteaseCollectionException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Host bridge for the bundled NetEase plugin's playlist write capabilities
/// (`collection.save`, `playlist.update`, `playlist.delete`,
/// `playlist.reorderTracks`).
///
/// These are the same capability calls the original app routes through its
/// source layer (`SourceContentScreen.kt` -> `toggleCollection`,
/// `navigateSourcePlaylistEditor`, `viewModel.deletePlaylist`, `saveOrder`).
/// The plugin answers either with a result or with a `hostEffect` the host
/// must run; when this host cannot run one, the operation is reported as
/// unavailable rather than faked.
class NeteaseCollectionService {
  NeteaseCollectionService._();
  static final NeteaseCollectionService instance = NeteaseCollectionService._();

  static const _storageKey = 'account.pluginStorage';
  SourcePlugin? _plugin;
  String? _session;

  Future<SourcePlugin> _ensurePlugin() async {
    final existing = _plugin;
    final session = SettingsStore.I.s('account.cookie', '');
    if (existing != null && _session == session) return existing;
    final manifestJson = await rootBundle.loadString(
      'assets/plugins/netease/manifest.json',
    );
    final script = await rootBundle.loadString(
      'assets/plugins/netease/index.js',
    );
    final manifest = PluginManifest.parse(manifestJson);
    final storage = <String, String>{};
    final raw = SettingsStore.I.s(_storageKey, '');
    if (raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          storage.addAll(
            decoded.map((k, v) => MapEntry(k.toString(), v.toString())),
          );
        }
      } catch (_) {}
    }
    // The plugin authenticates from `storage.cookie` / `config.cookie`; a
    // cookie pasted on the web-login page must reach it as well.
    final cookie = SettingsStore.I.s('account.cookie', '');
    if (cookie.isNotEmpty) {
      storage['cookie'] = cookie;
      storage.putIfAbsent('sessionType', () => 'Web');
    }
    final plugin = SourcePlugin(
      manifest: manifest,
      script: script,
      network: HttpPluginNetwork(),
      config: <String, String>{
        if (cookie.isNotEmpty) 'cookie': cookie,
        'sessionType': storage['sessionType'] ?? 'Web',
      },
      storage: storage,
    );
    _session = cookie;
    _plugin = plugin;
    return plugin;
  }

  Future<Object?> _invoke(String operation, Map<String, dynamic> params) async {
    final plugin = await _ensurePlugin();
    try {
      final result = await plugin.invoke(operation, params);
      SettingsStore.I.set(_storageKey, jsonEncode(plugin.storage));
      if (result is Map && result['hostEffect'] != null) {
        final effect = result['hostEffect'];
        final type = effect is Map ? '${effect['type']}' : 'hostEffect';
        throw NeteaseCollectionException('该操作需要原版原生组件（$type），当前 Windows 端未实现。');
      }
      return result;
    } on NeteaseCollectionException {
      _plugin = null;
      rethrow;
    } on UnsupportedError catch (e) {
      _plugin = null;
      throw NeteaseCollectionException(_describe('$e'));
    } on StateError catch (e) {
      _plugin = null;
      throw NeteaseCollectionException(_describe(e.message));
    } catch (e) {
      _plugin = null;
      throw NeteaseCollectionException(_describe('$e'));
    }
  }

  static String _describe(String raw) {
    if (raw.contains('AUTH_REQUIRED')) {
      return '需要先登录网易云账号（当前会话没有有效的 MUSIC_U）。';
    }
    if (raw.contains('Plugin error: UNAVAILABLE')) {
      return '只能操作自己创建的歌单。';
    }
    if (raw.contains('Plugin error: UNSUPPORTED')) {
      return '音源不支持该操作。';
    }
    if (raw.contains('Plugin error: INVALID_RESPONSE')) {
      return '服务端拒绝了该请求（参数或歌单状态已变化）。';
    }
    if (raw.contains('weapi')) {
      return '该接口需要 weapi 签名密钥，未随包提供。';
    }
    if (raw.contains('QuickJS native library unavailable')) {
      return '插件运行时不可用：$raw';
    }
    if (raw.contains('Plugin network host denied')) {
      return '音源请求被拒绝：目标主机不在插件授权列表内。';
    }
    return raw;
  }

  Future<({Map<String, String> playlists, String? cursor})> createdPlaylists({
    String? cursor,
  }) async {
    final page = await _invoke('library.createdPlaylists', {
      'limit': 50,
      if (cursor != null) 'cursor': cursor,
    });
    if (page is! Map || page['items'] is! List) {
      throw const NeteaseCollectionException('无法读取歌单列表。');
    }
    final playlists = <String, String>{};
    for (final item in (page['items'] as List).whereType<Map>()) {
      final playlist = item['playlist'];
      if (playlist is Map &&
          playlist['editableActions'] is List &&
          (playlist['editableActions'] as List).contains('addTracks') &&
          playlist['playlistId'] != null &&
          playlist['title'] is String) {
        playlists['${playlist['playlistId']}'] = playlist['title'] as String;
      }
    }
    final next = page['nextCursor']?.toString();
    return (
      playlists: playlists,
      cursor: page['hasMore'] == true && next != cursor ? next : null,
    );
  }

  Future<void> addTrack(String playlistId, int trackId) async {
    final result = await _invoke('playlist.addTracks', {
      'playlistId': playlistId,
      'trackIds': ['$trackId'],
    });
    if (result != true) throw const NeteaseCollectionException('未能确认歌曲已加入歌单。');
  }

  /// Subscribes to / unsubscribes from a playlist.
  Future<void> setPlaylistSaved(int playlistId, bool saved) async {
    await _invoke('collection.save', <String, dynamic>{
      'saved': saved,
      'type': 'playlist',
      'id': '$playlistId',
    });
  }

  /// Creates a playlist. `privacy` mirrors the plugin's boolean contract.
  Future<void> createPlaylist({
    required String title,
    String? description,
    bool privacy = false,
  }) async {
    await _invoke('playlist.create', <String, dynamic>{
      'title': title,
      if (description != null && description.isNotEmpty)
        'description': description,
      'privacy': privacy,
    });
  }

  /// Renames and/or re-describes a playlist the account owns.
  Future<void> updatePlaylist({
    required int playlistId,
    String? title,
    String? description,
  }) async {
    await _invoke('playlist.update', <String, dynamic>{
      'playlistId': '$playlistId',
      if (title != null) 'title': title,
      if (description != null) 'description': description,
    });
  }

  /// Deletes a playlist the account owns.
  Future<void> deletePlaylist(int playlistId) async {
    await _invoke('playlist.delete', <String, dynamic>{
      'playlistId': '$playlistId',
    });
  }

  /// Saves a new track order. The plugin requires the full track id list of
  /// the playlist, exactly as the original's `saveOrder` does.
  Future<void> reorderTracks({
    required int playlistId,
    required List<int> trackIds,
  }) async {
    await _invoke('playlist.reorderTracks', <String, dynamic>{
      'playlistId': '$playlistId',
      'trackIds': trackIds.map((e) => '$e').toList(),
    });
  }
}
