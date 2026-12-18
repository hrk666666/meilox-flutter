import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/painting.dart';

// Mirrors MeiloX `AppContext.newImageLoader` (Firefox/137 UA only).
const String _userAgent =
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:137.0) '
    'Gecko/20100101 Firefox/137.0';

final HttpClient _tintClient = HttpClient()
  ..maxConnectionsPerHost = 6
  ..connectionTimeout = const Duration(seconds: 10)
  ..idleTimeout = const Duration(seconds: 15);

final Map<String, Uint8List> _memoryCache = <String, Uint8List>{};

Directory? _coverCacheDir() {
  try {
    final dir = Directory('${Directory.systemTemp.path}/meilox_cover_cache');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    return dir;
  } catch (_) {
    return null;
  }
}

String _cacheName(String url) {
  var hash = 0xcbf29ce484222325;
  for (final c in url.codeUnits) {
    hash ^= c;
    hash = (hash * 0x100000001b3) & 0x7fffffffffffffff;
  }
  return hash.toRadixString(16);
}

Future<Uint8List?> _fetchBytes(String url) async {
  final mem = _memoryCache[url];
  if (mem != null) return mem;
  final dir = _coverCacheDir();
  final file = dir == null ? null : File('${dir.path}/${_cacheName(url)}');
  if (file != null && file.existsSync() && file.lengthSync() > 256) {
    final bytes = file.readAsBytesSync();
    _memoryCache[url] = bytes;
    return bytes;
  }
  try {
    final request = await _tintClient.getUrl(Uri.parse(url));
    request.headers.set('User-Agent', _userAgent);
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      await response.drain<List<int>>(<int>[]);
      return null;
    }
    final bytes = await response.fold<List<int>>(
      <int>[],
      (prev, chunk) => prev..addAll(chunk),
    );
    if (bytes.length < 256) return null;
    final out = Uint8List.fromList(bytes);
    _memoryCache[url] = out;
    try {
      file?.writeAsBytesSync(out, flush: false);
    } catch (_) {}
    return out;
  } catch (_) {
    return null;
  }
}

Future<ui.Image?> _decode(Uint8List bytes) async {
  try {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    return frame.image;
  } catch (_) {
    return null;
  }
}

Future<Color?> coverAverageColor(String url) async {
  try {
    final bytes = await _fetchBytes(url);
    if (bytes == null) return null;
    final image = await _decode(bytes);
    if (image == null) return null;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) return null;
    final px = data.buffer.asUint8List();
    var r = 0, g = 0, b = 0, count = 0;
    for (var i = 0; i + 3 < px.length; i += 16) {
      r += px[i];
      g += px[i + 1];
      b += px[i + 2];
      count++;
    }
    if (count == 0) return null;
    return Color.fromARGB(255, r ~/ count, g ~/ count, b ~/ count);
  } catch (_) {
    return null;
  }
}

/// Four-colour ambient palette derived from the cover, mirroring the upstream
/// `extractVibrantColorsImproved`: a vibrant seed, a dark vibrant base, a
/// light vibrant highlight and a contrasting accent. Never returns a flat grey
/// set — saturation is floored so the fluid backdrop keeps colour.
Future<List<Color>?> coverVibrantPalette(
  String url, {
  bool dark = true,
}) async {
  try {
    final bytes = await _fetchBytes(url);
    if (bytes == null) return null;
    final image = await _decode(bytes);
    if (image == null) return null;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) return null;
    final px = data.buffer.asUint8List();
    final w = image.width;
    final h = image.height;
    if (w == 0 || h == 0) return null;

    // Coarse histogram over 8-level buckets, weighted by chroma.
    final buckets = <int, List<double>>{};
    final stepX = (w / 48).ceil().clamp(1, 16);
    final stepY = (h / 48).ceil().clamp(1, 16);
    var sumR = 0, sumG = 0, sumB = 0, n = 0;
    for (var y = 0; y < h; y += stepY) {
      for (var x = 0; x < w; x += stepX) {
        final i = (y * w + x) * 4;
        if (i + 3 >= px.length) continue;
        final a = px[i + 3];
        if (a < 128) continue;
        final r = px[i], g = px[i + 1], b = px[i + 2];
        sumR += r;
        sumG += g;
        sumB += b;
        n++;
        final color = Color.fromARGB(255, r, g, b);
        final hsl = HSLColor.fromColor(color);
        // Ignore near-white / near-black extremes for the hue buckets.
        if (hsl.lightness < 0.08 || hsl.lightness > 0.94) continue;
        final key = ((r >> 5) << 6) | ((g >> 5) << 3) | (b >> 5);
        final weight = 0.25 + hsl.saturation * hsl.saturation;
        final entry = buckets.putIfAbsent(key, () => <double>[0, 0, 0, 0]);
        entry[0] += r * weight;
        entry[1] += g * weight;
        entry[2] += b * weight;
        entry[3] += weight;
      }
    }
    if (n == 0) return null;
    final dominant = Color.fromARGB(255, sumR ~/ n, sumG ~/ n, sumB ~/ n);
    if (buckets.isEmpty) {
      return _fallback(dominant, dark);
    }

    Color vibrant = dominant;
    double vibrantScore = -1;
    Color darkVibrant = dominant;
    double darkScore = -1;
    Color lightVibrant = dominant;
    double lightScore = -1;
    Color accent = dominant;
    double accentScore = -1;
    for (final e in buckets.entries) {
      final wsum = e.value[3];
      if (wsum <= 0) continue;
      final c = Color.fromARGB(
        255,
        (e.value[0] / wsum).round(),
        (e.value[1] / wsum).round(),
        (e.value[2] / wsum).round(),
      );
      final hsl = HSLColor.fromColor(c);
      final sat = hsl.saturation;
      final lit = hsl.lightness;
      final vivid = sat * (1 - (lit - 0.5).abs() * 1.4) * wsum;
      if (vivid > vibrantScore) {
        vibrantScore = vivid;
        vibrant = c;
      }
      if (lit < 0.42 && sat * (1 - lit) * wsum > darkScore) {
        darkScore = sat * (1 - lit) * wsum;
        darkVibrant = c;
      }
      if (lit > 0.5 && sat * lit * wsum > lightScore) {
        lightScore = sat * lit * wsum;
        lightVibrant = c;
      }
      if (sat > 0.3 && lit > 0.25 && lit < 0.75 && vivid > accentScore) {
        accentScore = vivid;
        accent = c;
      }
    }
    // Force separation between accent and primary when they collapse.
    if (accent == vibrant) {
      final hsl = HSLColor.fromColor(vibrant);
      accent = hsl
          .withHue((hsl.hue + 48) % 360)
          .withLightness((hsl.lightness + 0.08).clamp(0.2, 0.8))
          .toColor();
    }
    return _shape([vibrant, darkVibrant, lightVibrant, accent], dark);
  } catch (_) {
    return null;
  }
}

List<Color> _fallback(Color seed, bool dark) {
  final hsl = HSLColor.fromColor(seed);
  final baseHue = hsl.saturation < 0.12 ? 262.0 : hsl.hue;
  final s = dark ? 0.55 : 0.6;
  return [
    HSLColor.fromAHSL(1, baseHue, s, dark ? 0.42 : 0.72).toColor(),
    HSLColor.fromAHSL(1, (baseHue + 20) % 360, s, dark ? 0.24 : 0.55).toColor(),
    HSLColor.fromAHSL(
      1,
      (baseHue - 25) % 360,
      s * 0.85,
      dark ? 0.62 : 0.82,
    ).toColor(),
    HSLColor.fromAHSL(1, (baseHue + 65) % 360, s, dark ? 0.35 : 0.65).toColor(),
  ];
}

List<Color> _shape(List<Color> raw, bool dark) {
  // Port of upstream `extractVibrantColorsImproved` colour treatment:
  // grey colours are forced saturated, then c1/c2/c3 get 1.3x saturation,
  // c3 is lightened 10% and c4 is c1 with its hue shifted 40 degrees.
  HSLColor forceHueIfGray(HSLColor h) {
    if (h.saturation < 0.05) {
      return h.withHue(240).withSaturation(0.5);
    }
    return h;
  }

  HSLColor boostSat(HSLColor h, double m) {
    final l = h.lightness < 0.2 ? 0.2 : h.lightness;
    final s = (h.saturation * m).clamp(0.2, 1.0);
    return h.withSaturation(s).withLightness(l);
  }

  HSLColor lighten(HSLColor h, double f) =>
      h.withLightness((h.lightness + (1 - h.lightness) * f).clamp(0.0, 1.0));

  HSLColor darken(HSLColor h, double f) =>
      h.withLightness((h.lightness * (1 - f)).clamp(0.0, 1.0));

  HSLColor darkenSafe(HSLColor h, double f) =>
      h.withLightness((h.lightness * (1 - f)).clamp(0.0, 1.0));

  var c1 = HSLColor.fromColor(raw[0]);
  var c2 = HSLColor.fromColor(raw[1]);
  var c3 = HSLColor.fromColor(raw[2]);

  if (c1.saturation < 0.15) c1 = forceHueIfGray(boostSat(c1, 3.0));
  if (c2.saturation < 0.15) c2 = forceHueIfGray(boostSat(c2, 2.0));
  // If the extracted "dark vibrant" is not actually darker, derive it from c1
  // the way upstream falls back to c1.darken(0.4).
  if (c2.lightness >= c1.lightness) c2 = darkenSafe(c1, 0.4);
  if (c3.lightness <= c1.lightness) c3 = lighten(c1, 0.3);

  c1 = boostSat(c1, 1.3);
  c2 = boostSat(c2, 1.3);
  c3 = lighten(boostSat(c3, 1.3), 0.1);
  final c4 = lighten(c1.withHue((c1.hue + 40) % 360), 0.1);
  // keep `dark` referenced for callers that key palettes by appearance
  if (!dark && c2.lightness > 0.6) c2 = darken(c2, 0.2);
  return [c1.toColor(), c2.toColor(), c3.toColor(), c4.toColor()];
}
