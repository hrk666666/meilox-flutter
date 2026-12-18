import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

// Mirrors MeiloX `AppContext.newImageLoader`: the only injected header is
// this Firefox/137 User-Agent (no Referer).
const String _userAgent =
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:137.0) '
    'Gecko/20100101 Firefox/137.0';

final HttpClient _sharedClient = HttpClient()
  ..maxConnectionsPerHost = 6
  ..connectionTimeout = const Duration(seconds: 10)
  ..idleTimeout = const Duration(seconds: 15);

class _AuthNetworkImage extends ImageProvider<_AuthNetworkImage> {
  const _AuthNetworkImage(this.url);

  final String url;

  @override
  Future<_AuthNetworkImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<_AuthNetworkImage>(this);

  @override
  ImageStreamCompleter loadImage(
    _AuthNetworkImage key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(
      codec: _loadAsync(key, decode),
      scale: 1.0,
      debugLabel: key.url,
    );
  }

  Future<ui.Codec> _loadAsync(
    _AuthNetworkImage key,
    ImageDecoderCallback decode,
  ) async {
    final cached = _readCached(key.url);
    if (cached != null) {
      try {
        final buffer = await ui.ImmutableBuffer.fromUint8List(cached);
        return decode(buffer);
      } catch (_) {}
    }
    try {
      final request = await _sharedClient.getUrl(Uri.base.resolve(key.url));
      // `set` replaces dart:io's default UA; `add` would combine both.
      request.headers.set('User-Agent', _userAgent);
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<List<int>>(<int>[]);
        throw NetworkImageLoadException(
          statusCode: response.statusCode,
          uri: Uri.parse(key.url),
        );
      }
      final bytes = await consolidateHttpClientResponseBytes(response);
      _writeCached(key.url, bytes);
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      return decode(buffer);
    } catch (_) {
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is _AuthNetworkImage && other.url == url;

  @override
  int get hashCode => url.hashCode;
}

Directory? _coverDir() {
  try {
    final dir = Directory('${Directory.systemTemp.path}/meilox_cover_cache');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  } catch (_) {
    return null;
  }
}

String _coverName(String url) {
  var hash = 0xcbf29ce484222325;
  for (final c in url.codeUnits) {
    hash ^= c;
    hash = (hash * 0x100000001b3) & 0x7fffffffffffffff;
  }
  return hash.toRadixString(16);
}

Uint8List? _readCached(String url) {
  final dir = _coverDir();
  if (dir == null) return null;
  try {
    final f = File('${dir.path}/${_coverName(url)}');
    if (!f.existsSync() || f.lengthSync() < 256) return null;
    return f.readAsBytesSync();
  } catch (_) {
    return null;
  }
}

void _writeCached(String url, List<int> bytes) {
  final dir = _coverDir();
  if (dir == null) return;
  try {
    File('${dir.path}/${_coverName(url)}')
        .writeAsBytesSync(bytes, flush: false);
  } catch (_) {}
}

Widget artworkNetworkImage(String url, {BoxFit fit = BoxFit.cover}) {
  return Image(
    image: _AuthNetworkImage(url),
    fit: fit,
    errorBuilder: (_, _, _) => const SizedBox.shrink(),
  );
}
