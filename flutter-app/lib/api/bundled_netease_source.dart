import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import '../state/settings_store.dart';
import 'plugin/plugin_manifest.dart';
import 'plugin/plugin_runtime.dart';

/// Runs the installed NetEase source with the account active at invocation.
class BundledNeteaseSource {
  static Future<Object?> invoke(
    String operation,
    Map<String, dynamic> parameters,
  ) => _withSource((plugin) => plugin.invoke(operation, parameters));

  static Future<T> _withSource<T>(Future<T> Function(SourcePlugin) run) async {
    final cookie = SettingsStore.I.s('account.cookie', '');
    const directory = 'assets/plugins/netease';
    final assets = await Future.wait([
      rootBundle.loadString('$directory/manifest.json'),
      rootBundle.loadString('$directory/index.js'),
    ]);
    final client = http.Client();
    final session = {
      'sessionType': 'Web',
      if (cookie.isNotEmpty) 'cookie': cookie,
    };
    try {
      final plugin = SourcePlugin(
        manifest: PluginManifest.parse(assets[0]),
        script: assets[1],
        network: HttpPluginNetwork(client: client),
        config: Map.of(session),
        storage: Map.of(session),
      );
      return await run(plugin);
    } finally {
      client.close();
    }
  }

  static Future<Object?> feature(
    String feature,
    String action,
    Map<String, dynamic> parameters, {
    Future<Map<String, dynamic>> Function(String, Map<String, dynamic>)?
    onEffect,
  }) {
    final cookie = SettingsStore.I.s('account.cookie', '');
    return _withSource((plugin) async {
      var current = parameters;
      for (var step = 0; step < 8; step++) {
        if (cookie != SettingsStore.I.s('account.cookie', '')) {
          throw StateError('账号已更换');
        }
        final result = await plugin.invoke('feature.invoke', {
          'feature': feature,
          'action': action,
          'parameters': current,
        });
        if (result is! Map) return result;
        if (result['status'] == 'failed') throw StateError('无法完成操作');
        final effect = result['hostEffect'];
        if (effect == null) return result;
        if (effect is! Map || onEffect == null) throw StateError('无法完成操作');
        final type = effect['type'];
        final continuation = result['continuation'];
        final data = effect['parameters'];
        if (type is! String ||
            !plugin.manifest.permissions.effects.contains(type) ||
            continuation is! Map<String, dynamic> ||
            data is! Map<String, dynamic>) {
          throw StateError('音源操作无效');
        }
        if (cookie != SettingsStore.I.s('account.cookie', '')) {
          throw StateError('账号已更换');
        }
        final reply = await onEffect(type, data);
        current = {
          ...parameters,
          '\$continuation': {...continuation, 'effect': reply},
        };
      }
      throw StateError('音源操作超出步骤限制');
    });
  }
}
