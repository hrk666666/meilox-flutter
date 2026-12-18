/// Parsed representation of an upstream MeiloX `.meisource` plugin manifest.
///
/// Field names and validation mirror `PluginManifest.kt` in MeiloX, so a
/// package accepted by the Android app can be installed here unchanged.
library;

import 'dart:convert';

class PluginPermissions {
  const PluginPermissions({
    this.network = const <String>[],
    this.storage = false,
    this.nativeSdks = const <String>{},
    this.effects = const <String>{},
  });

  factory PluginPermissions.fromJson(Map<String, dynamic> json) {
    return PluginPermissions(
      network: (json['network'] as List<dynamic>? ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(growable: false),
      storage: json['storage'] == true,
      nativeSdks: (json['nativeSdks'] as List<dynamic>? ?? const <dynamic>[])
          .map((e) => e.toString())
          .toSet(),
      effects: (json['effects'] as List<dynamic>? ?? const <dynamic>[])
          .map((e) => e.toString())
          .toSet(),
    );
  }

  final List<String> network;
  final bool storage;
  final Set<String> nativeSdks;
  final Set<String> effects;
}

/// The subset of upstream capabilities this runtime can dispatch.
///
/// The constants are the exact wire names used in `manifest.json` and the
/// `sourcePlugin[...]` call in `index.js`.
abstract final class PluginCapabilities {
  static const search = 'catalog.search';
  static const track = 'catalog.track';
  static const tracks = 'catalog.tracks';
  static const playback = 'playback.resolve';
  static const qualities = 'playback.qualities';
  static const lyrics = 'lyrics.get';
  static const feedHome = 'feed.home';
  static const feedDiscover = 'feed.discover';
  static const albumGet = 'album.get';
  static const albumTracks = 'album.tracks';
  static const artistGet = 'artist.get';
  static const artistTracks = 'artist.tracks';
  static const artistAlbums = 'artist.albums';
  static const playlistGet = 'playlist.get';
  static const playlistTracks = 'playlist.tracks';
  static const accountGet = 'account.get';
  static const libraryLikedTracks = 'library.likedTracks';

  static const all = <String>{
    search, track, tracks, playback, qualities, lyrics, feedHome,
    feedDiscover, albumGet, albumTracks, artistGet, artistTracks,
    artistAlbums, playlistGet, playlistTracks, accountGet,
    libraryLikedTracks,
  };
}

class PluginManifest {
  PluginManifest({
    required this.id,
    required this.name,
    required this.author,
    required this.version,
    required this.apiVersion,
    required this.capabilities,
    this.providerId,
    this.entry = 'index.js',
    this.description,
    this.compatibility,
    this.searchTypes = const <String>{'track'},
    this.collectionTypes = const <String>{},
    this.features = const <String, List<String>>{},
    this.featureRoutes = const <String>{},
    this.permissions = const PluginPermissions(),
    this.config = const <Map<String, dynamic>>[],
  });

  factory PluginManifest.parse(String raw) {
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final id = json['id'] as String?;
    final name = json['name'] as String?;
    final version = json['version'] as String?;
    final author = json['author'] as String?;
    final apiVersion = json['apiVersion'];
    final rawCapabilities = json['capabilities'];
    if (id == null || name == null || version == null || author == null ||
        apiVersion is! int || rawCapabilities is! List) {
      throw const FormatException('Invalid .meisource manifest');
    }
    if (apiVersion < 1 || apiVersion > 2) {
      throw FormatException('Unsupported plugin apiVersion $apiVersion');
    }
    final features = <String, List<String>>{};
    (json['features'] as Map<String, dynamic>? ?? const {}).forEach((key, v) {
      features[key] = (v as List<dynamic>? ?? const <dynamic>[])
          .map((e) => e.toString())
          .toList(growable: false);
    });
    return PluginManifest(
      id: id,
      providerId: (json['providerId'] as String?) ?? id,
      name: name,
      author: author,
      version: version,
      apiVersion: apiVersion,
      entry: (json['entry'] as String?) ?? 'index.js',
      capabilities: (rawCapabilities as List<dynamic>)
          .map((e) => e.toString())
          .toSet(),
      description: json['description'] as String?,
      compatibility: json['compatibility'] as String?,
      searchTypes: (json['searchTypes'] as List<dynamic>? ?? const <dynamic>[])
          .map((e) => e.toString())
          .toSet(),
      collectionTypes:
          (json['collectionTypes'] as List<dynamic>? ?? const <dynamic>[])
              .map((e) => e.toString())
              .toSet(),
      features: features,
      featureRoutes:
          (json['featureRoutes'] as List<dynamic>? ?? const <dynamic>[])
              .map((e) => e.toString())
              .toSet(),
      permissions: PluginPermissions.fromJson(
        (json['permissions'] as Map<String, dynamic>?) ?? const {},
      ),
      config: (json['config'] as List<dynamic>? ?? const <dynamic>[])
          .whereType<Map<String, dynamic>>()
          .toList(growable: false),
    );
  }

  final String id;
  final String? providerId;
  final String name;
  final String author;
  final String version;
  final int apiVersion;
  final String entry;
  final Set<String> capabilities;
  final String? description;
  final String? compatibility;
  final Set<String> searchTypes;
  final Set<String> collectionTypes;
  final Map<String, List<String>> features;
  final Set<String> featureRoutes;
  final PluginPermissions permissions;
  final List<Map<String, dynamic>> config;

  bool supports(String operation) => capabilities.contains(operation);

  String get compatibilityFormat => compatibility ?? 'native';

  @override
  String toString() => '$id@$version ($compatibilityFormat)';
}
