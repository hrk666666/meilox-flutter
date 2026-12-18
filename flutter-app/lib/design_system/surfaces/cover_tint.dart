import 'package:cupertino_ui/cupertino_ui.dart';

import 'cover_tint_stub.dart'
    if (dart.library.io) 'cover_tint_io.dart' as impl;

Future<Color?> coverAverageColor(String url) => impl.coverAverageColor(url);

/// Four-colour vibrant palette extracted from the cover for the player
/// ambient backdrop (mirrors upstream `extractVibrantColorsImproved`).
Future<List<Color>?> coverVibrantPalette(String url, {bool dark = true}) =>
    impl.coverVibrantPalette(url, dark: dark);
