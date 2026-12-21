part of '../library_extra_pages.dart';

final _s = SettingsStore.I;
const _podcastPalette = Palette(
  Color(0xFF637383),
  Color(0xFF94A4B6),
  Color(0xFF384B5D),
);

Future<Object?> _podcastFeature(
  String action,
  Map<String, dynamic> parameters,
) => BundledNeteaseSource.feature('podcasts', action, parameters);

List<Map<String, dynamic>> _podcastRows(Object? data) =>
    data is List ? data.whereType<Map<String, dynamic>>().toList() : [];

String? _podcastHost(Map<String, dynamic> podcast) {
  final host = podcast['host'];
  return host is Map ? host['nickname']?.toString() : null;
}

String _episodeCount(Object? count) => '$count 期节目';

Widget _podcastArtwork(Map<String, dynamic> podcast, {double radius = 10}) =>
    Artwork(
      palette: _podcastPalette,
      glyph: '',
      imageUrl: podcast['picUrl'] as String?,
      radius: radius,
    );
