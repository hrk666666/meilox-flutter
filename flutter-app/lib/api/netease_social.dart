import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import '../state/settings_store.dart';
import 'plugin/plugin_manifest.dart';
import 'plugin/plugin_runtime.dart';

/// Use the bundled source's social contract, including its cursor handling.
/// Each invocation gets a session snapshot so a late reply cannot overwrite
/// a newer account's stored preferences.
class NeteaseSocial {
  static Future<Object?> invoke(
    String action,
    Map<String, dynamic> parameters,
  ) async {
    final prefs = SettingsStore.I;
    final cookie = prefs.s('account.cookie', '');
    final manifest = await rootBundle.loadString(
      'assets/plugins/netease/manifest.json',
    );
    final script = await rootBundle.loadString(
      'assets/plugins/netease/index.js',
    );
    final client = http.Client();
    try {
      final plugin = SourcePlugin(
        manifest: PluginManifest.parse(manifest),
        script: script,
        network: HttpPluginNetwork(client: client),
        config: {'sessionType': 'Web', if (cookie.isNotEmpty) 'cookie': cookie},
        storage: {
          'sessionType': 'Web',
          if (cookie.isNotEmpty) 'cookie': cookie,
        },
      );
      final result = await plugin.invoke('feature.invoke', {
        'feature': 'social',
        'action': action,
        'parameters': parameters,
      });
      if (result is Map &&
          (result['hostEffect'] != null || result['status'] == 'failed')) {
        throw StateError('无法完成操作');
      }
      return result;
    } finally {
      client.close();
    }
  }
}
