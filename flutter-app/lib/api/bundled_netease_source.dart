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
  ) async {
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
      return await plugin.invoke(operation, parameters);
    } finally {
      client.close();
    }
  }

  static Future<Object?> feature(
    String feature,
    String action,
    Map<String, dynamic> parameters,
  ) async {
    final result = await invoke('feature.invoke', {
      'feature': feature,
      'action': action,
      'parameters': parameters,
    });
    if (result is Map &&
        (result['hostEffect'] != null || result['status'] == 'failed')) {
      throw StateError('无法完成操作');
    }
    return result;
  }
}
