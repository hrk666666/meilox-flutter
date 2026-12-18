/// Executes upstream MeiloX `.meisource` plugins with the same wire protocol
/// as `ScriptRuntime.kt`: `sourcePlugin[operation](params, context)` returns a
/// JSON envelope, and a `{request: ...}` envelope is answered by the host and
/// fed back through `__p.onResponse(...)`, up to five hops.
library;

import 'dart:convert';
import 'dart:io' show gzip;
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:quickjs/src/native_js_engine.dart'
    show NativeEngineManager, NativeJsEngine;

import '../netease_crypto.dart';

import 'plugin_manifest.dart';
import 'quickjs_bootstrap.dart';

/// A request frame emitted by the plugin's `sourcePlugin` call.
class PluginRequest {
  PluginRequest(this.json);

  factory PluginRequest.fromJson(Map<String, dynamic> json) =>
      PluginRequest(json);

  final Map<String, dynamic> json;

  String get url => json['url'] as String;
  String get method => (json['method'] as String? ?? 'GET').toUpperCase();
  Map<String, String> get headers =>
      (json['headers'] as Map<String, dynamic>? ?? const <String, dynamic>{})
          .map((k, v) => MapEntry(k, v.toString()));
  String? get body => json['body'] as String?;
  String get bodyEncoding => json['bodyEncoding'] as String? ?? 'utf8';
  String get responseEncoding => json['responseEncoding'] as String? ?? 'utf8';
  bool get errorResponse => json['errorResponse'] == true;
  String? get sdk => json['sdk'] as String?;
  Map<String, String> get sdkConfig =>
      (json['sdkConfig'] as Map<String, dynamic>? ?? const <String, dynamic>{})
          .map((k, v) => MapEntry(k, v.toString()));
}

/// Host bridge that performs plugin network frames.
///
/// The Android app enforces `manifest.permissions.network` and the native SDK
/// codecs here. This port keeps the same frame schema and implements the
/// `netease.transport` codec (api/weapi/eapi) in Dart; other SDKs are refused.
abstract class PluginNetwork {
  Future<Map<String, dynamic>> send(
    PluginRequest request,
    PluginManifest manifest,
  );
}

class HttpPluginNetwork implements PluginNetwork {
  HttpPluginNetwork({http.Client? client, this.maxResponseBytes = 4 * 1024 * 1024})
    : _client = client ?? http.Client();

  final http.Client _client;
  final int maxResponseBytes;

  /// Hosts granted by the manifest. Empty means the plugin declares no
  /// network permission and every request must be rejected.
  static bool _hostAllowed(String url, List<String> grants) {
    final host = Uri.tryParse(url)?.host.toLowerCase() ?? '';
    if (host.isEmpty) return false;
    return grants.any((grant) {
      final g = grant.toLowerCase();
      if (g == host) return true;
      if (g.startsWith('*.')) return host.endsWith(g.substring(2));
      return false;
    });
  }

  /// Mirrors `NeteaseWireCodec.encodeRequest`: converts the plugin's JSON
  /// payload into the signed form body for api/weapi/eapi modes.
  static Uint8List? _encodeNeteaseBody(
    PluginRequest request,
    Uint8List? raw,
  ) {
    if (raw == null) return null;
    final config = request.sdkConfig;
    final mode = config['mode'] ?? 'api';
    final fields = <String, String>{};
    switch (mode) {
      case 'eapi':
        final path = config['signingPath'];
        if (path == null || !path.startsWith('/')) {
          throw StateError('Invalid eapi signingPath');
        }
        final payload = jsonDecode(utf8.decode(raw)) as Map<String, dynamic>;
        fields['params'] = NeteaseCrypto.eapiParams(path, payload);
      case 'weapi':
        final secret = config['weapiKey'];
        if (secret == null || !RegExp(r'^[A-Za-z0-9]{16}$').hasMatch(secret)) {
          throw StateError('Invalid weapi key');
        }
        fields.addAll(NeteaseCrypto.weapiFields(utf8.decode(raw), secret));
      case 'api':
        final payload = jsonDecode(utf8.decode(raw)) as Map<String, dynamic>;
        payload.forEach((key, value) {
          fields[key] = value is String ? value : jsonEncode(value);
        });
      default:
        throw StateError('Unsupported netease.transport mode $mode');
    }
    final extra = config['formFields'];
    if (extra != null && extra.isNotEmpty) {
      final values = jsonDecode(extra) as Map<String, dynamic>;
      values.forEach((key, value) => fields[key] = value.toString());
    }
    return Uint8List.fromList(
      utf8.encode(
        fields.entries
            .map((e) =>
                '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
            .join('&'),
      ),
    );
  }

  /// Mirrors `NeteaseWireCodec.decodeResponseBytes`: eapi bodies may be
  /// AES-encrypted and gzip-compressed.
  Uint8List _decodeNeteaseBody(Uint8List bytes, PluginRequest request) {
    if (request.sdk != 'netease.transport') return bytes;
    final mode = request.sdkConfig['mode'];
    if (mode != 'eapi' || bytes.isEmpty) return bytes;
    // eapi bodies are either plain JSON or AES(gzip(JSON)); the upstream
    // codec only decrypts when the first non-whitespace byte is neither
    // '{' nor '['.
    if (bytes.firstWhere(
      (b) => b > 32,
      orElse: () => 0,
    ) == 0x7b ||
        bytes.firstWhere((b) => b > 32, orElse: () => 0) == 0x5b) {
      return bytes;
    }
    try {
      var decoded = NeteaseCrypto.decryptEApiBytes(bytes);
      if (decoded.length >= 2 &&
          decoded[0] == 0x1f &&
          decoded[1] == 0x8b) {
        decoded = Uint8List.fromList(gzip.decode(decoded));
      }
      return decoded;
    } catch (_) {
      return bytes;
    }
  }

  @override
  Future<Map<String, dynamic>> send(
    PluginRequest request,
    PluginManifest manifest,
  ) async {
    if (request.sdk != null &&
        request.sdk!.isNotEmpty &&
        request.sdk != 'netease.transport') {
      throw UnsupportedError('Native SDK ${request.sdk} is unavailable');
    }
    if (!_hostAllowed(request.url, manifest.permissions.network)) {
      throw StateError('Plugin network host denied: ${request.url}');
    }
    final bodyBytes = request.body == null
        ? null
        : request.bodyEncoding == 'base64'
            ? base64Decode(request.body!)
            : utf8.encode(request.body!);
    final encodedBody = request.sdk == 'netease.transport'
        ? _encodeNeteaseBody(request, bodyBytes)
        : bodyBytes;
    final baseRequest = http.Request(request.method, Uri.parse(request.url))
      ..headers.addAll(request.headers);
    if (encodedBody != null &&
        request.method != 'GET' &&
        request.method != 'HEAD') {
      baseRequest.bodyBytes = encodedBody;
      baseRequest.headers['Content-Type'] =
          'application/x-www-form-urlencoded';
    }
    final response = await _client.send(baseRequest);
    var bytes = await response.stream.toBytes();
    if (bytes.length > maxResponseBytes) {
      throw StateError('Plugin response too large: ${bytes.length} bytes');
    }
    bytes = _decodeNeteaseBody(bytes, request);
    final headers = <String, String>{};
    response.headers.forEach((key, value) => headers[key] = value);
    final result = <String, dynamic>{
      'status': response.statusCode,
      'statusText': response.reasonPhrase ?? '',
      'headers': headers,
      'setCookies': response.headers['set-cookie'] == null
          ? <String>[]
          : response.headers['set-cookie']!.split(','),
    };
    if (request.responseEncoding == 'base64') {
      result['bodyBase64'] = base64Encode(bytes);
    } else {
      result['body'] = utf8.decode(bytes, allowMalformed: true);
    }
    return result;
  }
}

/// One loaded plugin instance. Each [invoke] call gets a fresh JS context,
/// exactly as upstream creates a new QuickJS isolate per operation.
class SourcePlugin {
  SourcePlugin({
    required this.manifest,
    required this.script,
    required this.network,
    Map<String, String>? config,
    Map<String, String>? storage,
  }) : _config = config ?? const <String, String>{},
       _storage = storage ?? const <String, String>{};

  final PluginManifest manifest;
  final String script;
  final PluginNetwork network;
  final Map<String, String> _config;
  final Map<String, String> _storage;
  final String _pluginId = 'plugin:${DateTime.now().microsecondsSinceEpoch}';

  /// The final storage snapshot produced by the last invocation.
  Map<String, String> get storage => _storageSnapshot;
  Map<String, String> _storageSnapshot = const <String, String>{};

  static String _json(Object? value) => jsonEncode(value ?? null);

  String _contextJson() {
    final random = Random.secure();
    final entropy = Uint8List(256);
    for (var i = 0; i < entropy.length; i++) {
      entropy[i] = random.nextInt(256);
    }
    return _json(<String, dynamic>{
      'account': <String, dynamic>{},
      'apiVersion': manifest.apiVersion,
      'config': _config,
      'storage': manifest.permissions.storage ? _storage : <String, String>{},
      'secureRandomBase64': base64Encode(entropy),
      'device': <String, dynamic>{
        'installationId': _pluginId,
        'resolution': '1280x800',
        'osVersion': '14',
        'model': 'MeiloX-Flutter',
        'brand': 'MeiloX',
      },
    });
  }

  /// Invoke a capability with JSON-serialisable [params] and return the
  /// plugin's decoded result.
  Future<Object?> invoke(String operation, Object? params) async {
    if (!manifest.supports(operation)) {
      throw StateError('${manifest.id} does not declare $operation');
    }
    if (!await QuickJsBootstrap.ensureLoaded()) {
      throw StateError(
        'QuickJS native library unavailable: ${QuickJsBootstrap.lastError}',
      );
    }
    // quickjs keeps a process-wide manager; reusing one avoids leaking
    // contexts across invocations.
    final manager = NativeEngineManager();
    final engine = NativeJsEngine(name: manifest.id);
    try {
      final loaded = engine.eval('$script\n;\'loaded\';');
      if (loaded.isError) throw StateError('JS load failed: ${loaded.stderr}');
      Object? response;
      Object? state = null;
      for (var hop = 0; hop < 5; hop++) {
        final invocation = '(function(){'
            '"use strict";'
            'const __p = typeof sourcePlugin !== "undefined" '
            '? sourcePlugin : globalThis.sourcePlugin;'
            'if (!__p) throw new Error("Missing sourcePlugin");'
            'const __r = ${hop == 0
                ? '__p[${_json(operation)}](${_json(params)},${_contextJson()})'
                : '__p.onResponse(${_json(operation)},${_json(response)},'
                    '${_json(state)},${_contextJson()})'} ;'
            'return JSON.stringify(__r === undefined ? null : __r);'
            '})()';
        final evaluated = engine.eval(invocation);
        if (evaluated.isError) {
          throw StateError('JS $operation failed: ${evaluated.stderr}');
        }
        final decoded = jsonDecode(evaluated.value);
        final envelope = decoded is Map<String, dynamic> ? decoded : null;
        if (envelope == null) return decoded;
        if (envelope.containsKey('error')) {
          throw StateError('Plugin error: ${envelope['error']}');
        }
        final updated = envelope['storage'] as Map<String, dynamic>?;
        if (updated != null && manifest.permissions.storage) {
          _storageSnapshot = updated.map((k, v) => MapEntry(k, v.toString()));
        }
        final frame = envelope['request'] as Map<String, dynamic>?;
        if (frame == null) {
          return envelope.containsKey('result') ? envelope['result'] : envelope;
        }
        state = envelope['state'];
        final pluginRequest = PluginRequest(frame);
        response = await network.send(pluginRequest, manifest);
        if (const bool.fromEnvironment('MEILOX_PLUGIN_DEBUG')) {
          final body = (response as Map<String, dynamic>?)?['body'];
          final preview = body is String
              ? body.substring(0, body.length.clamp(0, 500))
              : body.toString();
          // ignore: avoid_print
          print('PLUGIN hop=$hop ${pluginRequest.method} ${pluginRequest.url} '
              'sdk=${pluginRequest.sdk} cfg=${pluginRequest.sdkConfig} '
              'reqbody=${pluginRequest.body} body=$preview');
        }
      }
      throw StateError('Plugin request limit exceeded for $operation');
    } finally {
      engine.dispose();
      manager.dispose();
    }
  }
}
