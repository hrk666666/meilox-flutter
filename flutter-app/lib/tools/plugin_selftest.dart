// Release-mode self check for the bundled QuickJS runtime.
//
// Triggered by MEILOX_PLUGIN_SELFTEST=1. Loads the shipped `libquickjs.so`
// through the app's own Flutter asset bundle (no LD_PRELOAD), executes the
// original NetEase `.meisource` script, and verifies that it emits a signed
// search request frame through the portable host bridge.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../api/plugin/plugin_loader.dart';
import '../api/plugin/plugin_manifest.dart';
import '../api/plugin/plugin_runtime.dart';
import '../api/plugin/quickjs_bootstrap.dart';

Future<void> runPluginSelfTest() async {
  final ok = await QuickJsBootstrap.ensureLoaded();
  final result = <String, Object?>{
    'quickjs_loaded': ok,
    'quickjs_error': QuickJsBootstrap.lastError,
  };
  if (ok) {
    try {
      final manifestRaw = await rootBundle.loadString(
        'assets/plugins/netease/manifest.json',
      );
      final script = await rootBundle.loadString(
        'assets/plugins/netease/index.js',
      );
      final manifest = PluginManifest.parse(manifestRaw);
      final recorder = _RecordingNetwork();
      final plugin = SourcePlugin(
        manifest: manifest,
        script: script,
        network: recorder,
      );
      Object? searchResult;
      try {
        searchResult = await plugin.invoke(PluginCapabilities.search, {
          'query': '周杰伦',
          'type': 'track',
          'page': 1,
        });
      } catch (e) {
        result['invoke_error'] = e.toString();
      }
      result['requests'] = recorder.requests.length;
      if (recorder.requests.isNotEmpty) {
        final first = recorder.requests.first;
        result['method'] = first.method;
        result['url'] = first.url;
        result['sdk'] = first.sdk;
        result['sdk_mode'] = first.sdkConfig['mode'];
        result['body_0'] = first.body == null
            ? null
            : String.fromCharCodes(
                utf8.encode(first.body!).take(60).toList(),
              );
      }
      result['has_result'] = searchResult != null;
    } catch (e, st) {
      result['error'] = '$e\n$st';
    }
  }
  stdout.writeln('PLUGIN_SELFTEST ${jsonEncode(result)}');
  final outFile = Platform.environment['MEILOX_PLUGIN_SELFTEST_OUT'];
  if (outFile != null && outFile.isNotEmpty) {
    try {
      await File(outFile).writeAsString(jsonEncode(result));
    } catch (_) {
      // Best-effort: stdout may be detached in GUI subsystem builds.
    }
  }
  // Release process exits immediately after printing the result.
  exit(0);
}

class _RecordingNetwork implements PluginNetwork {
  final requests = <PluginRequest>[];

  @override
  Future<Map<String, dynamic>> send(
    PluginRequest request,
    PluginManifest manifest,
  ) async {
    requests.add(request);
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
              'ar': <dynamic>[
                <String, dynamic>{'id': 1, 'name': 'Artist'},
              ],
              'al': <String, dynamic>{
                'id': 1,
                'name': 'Album',
                'picUrl': '',
              },
              'dt': 1000,
            },
          ],
          'songCount': 1,
        },
      }),
    };
  }
}
