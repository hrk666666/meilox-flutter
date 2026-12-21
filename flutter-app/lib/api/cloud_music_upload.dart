import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:file_selector/file_selector.dart';
import 'package:http/http.dart' as http;

import 'bundled_netease_source.dart';

/// Sends an audio file selected by the user to the bundled NetEase source.
class CloudMusicUpload {
  static const _extensions = [
    'mp3',
    'flac',
    'm4a',
    'aac',
    'wav',
    'ogg',
    'aiff',
    'ape',
    'wma',
  ];

  static Future<bool> selectAndUpload({
    required void Function(double progress) onProgress,
    required bool Function() isActive,
  }) async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: '音频文件',
          extensions: _extensions,
          mimeTypes: ['audio/*'],
          uniformTypeIdentifiers: ['public.audio'],
        ),
      ],
    );
    if (file == null || !isActive()) return false;

    final extension = file.name.split('.').last.toLowerCase();
    if (!_extensions.contains(extension)) throw StateError('不支持的音频格式');
    final size = await file.length();
    if (size <= 0) throw StateError('音频文件为空');
    final digest = (await md5.bind(file.openRead()).first).toString();
    if (!isActive()) return false;
    const handle = 'selected-audio';
    var sent = false;
    final result = await BundledNeteaseSource.feature(
      'cloud',
      'uploadCloudSong',
      {
        'file': {
          'handle': handle,
          'fileName': file.name,
          'extension': extension,
          'size': size,
          'md5': digest,
        },
      },
      onEffect: (type, parameters) async {
        if (!isActive()) return {'ok': false, 'code': 'CANCELLED'};
        if (type != 'files.upload' ||
            sent ||
            parameters['handle'] != handle ||
            parameters['method'] != 'POST' ||
            parameters['offset'] != 0 ||
            parameters['length'] != size) {
          throw StateError('音源上传请求无效');
        }
        final raw = parameters['url'];
        final url = raw is String ? Uri.tryParse(raw) : null;
        final headers = parameters['headers'];
        if (url == null ||
            url.scheme != 'https' ||
            url.host != 'nosup-jd1.127.net' ||
            url.port != 443 ||
            url.userInfo.isNotEmpty ||
            headers is! Map ||
            headers['x-nos-token'] is! String ||
            headers['Content-MD5'] != digest) {
          throw StateError('音源上传目标无效');
        }

        sent = true;
        final client = http.Client();
        try {
          final response = await _send(
            client,
            url,
            headers['x-nos-token'] as String,
            file,
            digest,
            size,
            isActive,
            onProgress,
          ).timeout(const Duration(minutes: 10));
          return {'ok': true, 'result': response};
        } finally {
          client.close();
        }
      },
    );
    if (result is Map && result['status'] == 'completed') return true;
    if (result is Map && result['status'] == 'cancelled') return false;
    throw StateError('上传未完成');
  }

  static Future<Map<String, dynamic>> _send(
    http.Client client,
    Uri url,
    String token,
    XFile selected,
    String digest,
    int size,
    bool Function() isActive,
    void Function(double) onProgress,
  ) async {
    if (await selected.length() != size) throw StateError('音频文件已更改');
    final request = http.StreamedRequest('POST', url)
      ..contentLength = size
      ..followRedirects = false
      ..headers.addAll({
        'x-nos-token': token,
        'Content-MD5': digest,
        'Content-Type': 'application/octet-stream',
      });
    final start = client.send(request);
    Future<void> write() async {
      var bytes = 0;
      try {
        await request.sink.addStream(
          selected.openRead().map((chunk) {
            if (!isActive()) throw StateError('上传已取消');
            bytes += chunk.length;
            if (bytes > size) throw StateError('音频文件已更改');
            onProgress(bytes / size);
            return chunk;
          }),
        );
        if (bytes != size) throw StateError('音频文件已更改');
      } finally {
        await request.sink.close();
      }
    }

    try {
      final (response, _) = await (start, write()).wait;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw StateError('上传服务返回错误');
      }
      final bytes = <int>[];
      await for (final chunk in response.stream) {
        if (bytes.length + chunk.length > 64 * 1024) throw StateError('上传响应过大');
        bytes.addAll(chunk);
      }
      return {'status': response.statusCode, 'body': utf8.decode(bytes)};
    } catch (_) {
      client.close();
      rethrow;
    }
  }
}
