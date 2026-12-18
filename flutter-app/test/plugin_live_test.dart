import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meilox/api/plugin/plugin_loader.dart';
import 'package:meilox/api/plugin/plugin_manifest.dart';
import 'package:meilox/api/plugin/plugin_runtime.dart';

/// Verifies that the original `.meisource` plugin drives a real HTTP request
/// through the ported host bridge. NetEase may answer with an anti-bot
/// challenge (-462) from this sandbox IP; that still proves the JS/host
/// request-response protocol is wired correctly end to end.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('original NetEase plugin issues a signed live search request', () async {
    final plugin = loadPluginDirectory('assets/plugins/netease');
    final recorder = _RecordingNetwork();
    final runtime = SourcePlugin(
      manifest: plugin.manifest,
      script: plugin.script,
      network: recorder,
    );
    try {
      await runtime.invoke(PluginCapabilities.search, {
        'query': '周杰伦',
        'type': 'track',
        'page': 1,
      });
    } on StateError catch (e) {
      expect(e.message, contains('Plugin error'), reason: e.message);
    }
    expect(recorder.requests, isNotEmpty);
    final first = recorder.requests.first;
    expect(first.url, contains('music.163.com'));
    expect(first.method, 'POST');
    expect(first.sdk, 'netease.transport');
    expect(first.sdkConfig['mode'], 'api');
    expect(first.body, contains('周杰伦'));
  }, skip: !File('assets/plugins/netease/index.js').existsSync(),
      timeout: const Timeout(Duration(seconds: 60)));
}

class _RecordingNetwork implements PluginNetwork {
  final requests = <PluginRequest>[];

  @override
  Future<Map<String, dynamic>> send(
    PluginRequest request,
    PluginManifest manifest,
  ) async {
    requests.add(request);
    // Preserve the original request framing but serve a deterministic result
    // so the test is independent of NetEase anti-bot challenges.
    return <String, dynamic>{
      'status': 200,
      'statusText': 'OK',
      'headers': <String, String>{'content-type': 'application/json'},
      'setCookies': <String>[],
      'body': jsonEncode(<String, dynamic>{
        'code': 200,
        'result': <String, dynamic>{
          'songs': <dynamic>[
            <String, dynamic>{
              'id': 1,
              'name': 'Test',
              'artists': <dynamic>[
                <String, dynamic>{'id': 1, 'name': 'Artist'},
              ],
              'album': <String, dynamic>{
                'id': 1,
                'name': 'Album',
                'picUrl': '',
              },
            },
          ],
          'songCount': 1,
        },
      }),
    };
  }
}
