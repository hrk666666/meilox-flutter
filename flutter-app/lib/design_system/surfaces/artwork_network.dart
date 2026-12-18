import 'artwork_network_stub.dart'
    if (dart.library.io) 'artwork_network_io.dart' as impl;

import 'package:cupertino_ui/cupertino_ui.dart';

/// Loads a cover image with the browser headers the NetEase CDN requires.
///
/// `Image.network` merges its `headers` with dart:io's default `User-Agent`
/// via `HttpHeaders.add`, and the CDN rejects that combined value with 403.
/// The dart:io implementation sets the header with `set` instead.
Widget artworkNetworkImage(String url, {BoxFit fit = BoxFit.cover}) {
  var normalized =
      url.startsWith('http://') ? 'https://${url.substring(7)}' : url;
  // Coil (upstream) decodes at the requested display size. The NetEase CDN
  // serves a `param=WxH` crop, which keeps list tiles from decoding full
  // 2000px covers; keep any size the caller already asked for.
  if (normalized.contains('music.126.net') &&
      !normalized.contains('param=')) {
    normalized = '$normalized?param=400y400';
  }
  return impl.artworkNetworkImage(normalized, fit: fit);
}
