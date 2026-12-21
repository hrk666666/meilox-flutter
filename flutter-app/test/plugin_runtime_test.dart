import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meilox/api/plugin/plugin_loader.dart';
import 'package:meilox/api/plugin/plugin_manifest.dart';
import 'package:meilox/api/plugin/plugin_runtime.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('parses the bundled upstream NetEase plugin manifest', () {
    final plugin = loadPluginDirectory('assets/plugins/netease');
    expect(plugin.manifest.id, 'org.meilox.source.netease');
    expect(plugin.manifest.apiVersion, 2);
    expect(plugin.manifest.supports(PluginCapabilities.search), isTrue);
    expect(plugin.manifest.supports(PluginCapabilities.playback), isTrue);
  }, skip: !File('assets/plugins/netease/manifest.json').existsSync());

  test('installs a .meisource archive with the upstream layout', () async {
    final dir = Directory.systemTemp.createTempSync('meilox_plug_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final archivePath = '${dir.path}/netease.meisource';
    // Rebuild the same archive from the unpacked upstream plugin.
    final pack = Process.runSync('python3', [
      '-c',
      'import zipfile,sys;z=zipfile.ZipFile(sys.argv[2],"w");'
          '[z.write(sys.argv[1]+"/"+n,n) for n in '
          '["manifest.json","index.js","LICENSE","NOTICE"]];z.close()',
      'assets/plugins/netease',
      archivePath,
    ]);
    expect(pack.exitCode, 0, reason: pack.stderr.toString());
    final installed = await installMeisource(
      archivePath,
      '${dir.path}/installed',
    );
    expect(installed.manifest.name, contains('网易云'));
    expect(installed.script.length, greaterThan(100000));
  }, skip: !File('assets/plugins/netease/index.js').existsSync());

  test(
    'dispatches the mobile login feature to the URS endpoint',
    () async {
      final plugin = loadPluginDirectory('assets/plugins/netease');
      final calls = <PluginRequest>[];
      final runtime = SourcePlugin(
        manifest: plugin.manifest,
        script: plugin.script,
        network: _RecordingNetwork(calls),
      );
      try {
        await runtime.invoke('feature.invoke', {
          'feature': 'login',
          'action': 'requestMobileSmsCode',
          'parameters': {'phone': '13800138000', 'countryCode': '86'},
        });
      } catch (_) {
        // The recording network returns no real URS payload; only the request
        // dispatch is asserted here.
      }
      expect(calls, isNotEmpty);
      expect(calls.first.url, contains('sdk.reg.163.com'));
    },
    skip: !File('assets/plugins/netease/index.js').existsSync(),
    timeout: const Timeout(Duration(seconds: 30)),
  );

  test(
    'runs sourcePlugin catalog.search through the host request protocol',
    () async {
      final plugin = loadPluginDirectory('assets/plugins/netease');
      final calls = <PluginRequest>[];
      final network = _RecordingNetwork(calls);
      final runtime = SourcePlugin(
        manifest: plugin.manifest,
        script: plugin.script,
        network: network,
      );
      final result = await runtime.invoke(PluginCapabilities.search, {
        'keyword': '周杰伦',
        'page': 1,
        'type': 'track',
      });
      expect(calls, isNotEmpty, reason: 'plugin must issue a network request');
      expect(calls.first.url, contains('music.163.com'));
      expect(result, isNotNull);
    },
    skip: !File('assets/plugins/netease/index.js').existsSync(),
    timeout: const Timeout(Duration(seconds: 40)),
  );
  test('keeps two plugin runtimes alive across overlapping requests', () async {
    final plugin = loadPluginDirectory('assets/plugins/netease');
    final calls = <PluginRequest>[];
    final bothWaiting = Completer<void>();
    var pending = 0;
    final network = _RecordingNetwork(
      calls,
      onRequest: () async {
        if (++pending == 2) bothWaiting.complete();
        await bothWaiting.future;
      },
    );
    final results = await Future.wait([
      for (final query in ['周杰伦', '邓紫棋'])
        SourcePlugin(
          manifest: plugin.manifest,
          script: plugin.script,
          network: network,
        ).invoke(PluginCapabilities.search, {'query': query, 'type': 'track'}),
    ]);
    expect(calls.length, 2);
    expect(results, everyElement(isNotNull));
  });
}

class _RecordingNetwork implements PluginNetwork {
  _RecordingNetwork(this.calls, {this.onRequest});
  final Future<void> Function()? onRequest;
  final List<PluginRequest> calls;

  @override
  Future<Map<String, dynamic>> send(
    PluginRequest request,
    PluginManifest manifest,
  ) async {
    calls.add(request);
    await onRequest?.call();
    // Keep the test offline: return the smallest well-formed envelope so the
    // JS wrapper can complete. Real network behaviour is covered by the
    // release-binary smoke test.
    return <String, dynamic>{
      'status': 200,
      'statusText': 'OK',
      'headers': <String, String>{'content-type': 'application/json'},
      'setCookies': <String>[],
      'body': jsonEncode(<String, dynamic>{
        'code': 200,
        'result': <String, dynamic>{'songs': <dynamic>[]},
      }),
    };
  }
}
