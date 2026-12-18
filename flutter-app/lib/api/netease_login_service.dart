import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../state/settings_store.dart';
import 'netease_client.dart';
import 'plugin/plugin_manifest.dart';
import 'plugin/plugin_runtime.dart';

/// Host bridge to the bundled NetEase source plugin's `login` feature family.
///
/// The plugin already implements the URS mobile login flow
/// (`requestMobileSmsCode`, `loginWithMobileSms`, `loginWithMobilePassword`)
/// in `assets/plugins/netease/index.js`; the Flutter page previously stopped
/// at a placeholder dialog. This service runs those actions and persists the
/// plugin's session storage (including `MUSIC_U` cookies).
class NeteaseLoginService {
  NeteaseLoginService._();
  static final NeteaseLoginService instance = NeteaseLoginService._();

  static const _storageKey = 'account.pluginStorage';
  SourcePlugin? _plugin;

  Future<SourcePlugin> _ensurePlugin() async {
    final existing = _plugin;
    if (existing != null) return existing;
    final manifestJson =
        await rootBundle.loadString('assets/plugins/netease/manifest.json');
    final script =
        await rootBundle.loadString('assets/plugins/netease/index.js');
    final manifest = PluginManifest.parse(manifestJson);
    Map<String, String> storage = {};
    final raw = SettingsStore.I.s(_storageKey, '');
    if (raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          storage = decoded.map((k, v) => MapEntry(k.toString(), v.toString()));
        }
      } catch (_) {}
    }
    final plugin = SourcePlugin(
      manifest: manifest,
      script: script,
      network: HttpPluginNetwork(),
      storage: storage,
    );
    _plugin = plugin;
    return plugin;
  }

  Future<Object?> _invoke(String action, Map<String, dynamic> parameters) async {
    final plugin = await _ensurePlugin();
    try {
      final result = await plugin.invoke('feature.invoke', {
        'feature': 'login',
        'action': action,
        'parameters': parameters,
      });
      SettingsStore.I.set(_storageKey, jsonEncode(plugin.storage));
      _syncSession(plugin.storage);
      if (result is Map && result['hostEffect'] != null) {
        throw StateError('当前运行环境缺少该登录步骤所需的原生安全组件');
      }
      return result;
    } catch (_) {
      // Recreate the engine next time with the last persisted storage.
      _plugin = null;
      rethrow;
    }
  }

  void _syncSession(Map<String, String> storage) {
    final cookie = storage['cookie'] ?? '';
    if (cookie.isEmpty) return;
    SettingsStore.I.set('account.cookie', cookie);
    SettingsStore.I.set('account.loggedIn', true);
  }

  /// Requests an SMS verification code for [phone] / [countryCode].
  Future<void> requestSmsCode(String phone, String countryCode) async {
    await _invoke('requestMobileSmsCode', {
      'phone': phone,
      'countryCode': countryCode,
    });
  }

  /// Completes SMS login. Returns the public profile map (id/nickname/...).
  Future<Map<String, dynamic>> loginWithSms(
    String phone,
    String countryCode,
    String code,
  ) async {
    final result = await _invoke('loginWithMobileSms', {
      'phone': phone,
      'countryCode': countryCode,
      'code': code,
    });
    return _profile(result);
  }

  /// Completes password login. Returns the public profile map.
  Future<Map<String, dynamic>> loginWithPassword(
    String phone,
    String countryCode,
    String password,
  ) async {
    final result = await _invoke('loginWithMobilePassword', {
      'phone': phone,
      'countryCode': countryCode,
      'password': password,
    });
    return _profile(result);
  }

  Map<String, dynamic> _profile(Object? result) {
    if (result is Map) {
      final map = <String, dynamic>{
        for (final entry in result.entries) entry.key.toString(): entry.value,
      };
      final authenticated = map['authenticated'];
      if (authenticated != true) {
        throw StateError('登录未完成：${map['message'] ?? '请检查账号信息'}');
      }
      final id = map['id']?.toString() ?? '';
      if (id.isNotEmpty) {
        SettingsStore.I.set('account.accountId', id);
      }
      final nickname = map['nickname']?.toString() ?? '';
      if (nickname.isNotEmpty) {
        SettingsStore.I.set('account.nickname', nickname);
      }
      final avatar = map['avatarUrl']?.toString() ?? '';
      if (avatar.isNotEmpty) {
        SettingsStore.I.set('account.avatarUrl', avatar);
      }
      SettingsStore.I.set('account.loggedIn', true);
      return map;
    }
    return const <String, dynamic>{};
  }

  /// Persists the verified cookie into the shared client for authenticated
  /// requests in the current process.
  void applySessionTo(NeteaseClient client) {
    final cookie = SettingsStore.I.s('account.cookie', '');
    if (cookie.isNotEmpty) client.cookie = cookie;
  }
}
