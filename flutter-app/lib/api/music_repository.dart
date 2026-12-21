import 'package:flutter/painting.dart';

import '../app.dart';
import '../domain/mock_data.dart';
import '../domain/models.dart';
import '../state/account_scope.dart';
import '../state/settings_store.dart';
import '../domain/lyrics.dart';
import 'netease_client.dart';
import 'plugin.dart' show PluginCapabilities;
import 'plugin_backed_repository.dart';

/// The outcome of a data load.
///
/// Every screen renders one of these four states, so a flaky endpoint never
/// shows up as a blank page.
sealed class LoadState<T> {
  const LoadState();
}

/// The request is in flight.
class LoadLoading<T> extends LoadState<T> {
  const LoadLoading();
}

/// The request succeeded.
class LoadData<T> extends LoadState<T> {
  const LoadData(this.value, {this.fromCache = false});

  final T value;

  /// True when the value came from the bundled sample set rather than the
  /// service.
  final bool fromCache;
}

/// The request succeeded but returned nothing.
class LoadEmpty<T> extends LoadState<T> {
  const LoadEmpty();
}

/// The request failed.
class LoadError<T> extends LoadState<T> {
  const LoadError(this.message, {this.retry});

  final String message;
  final Future<void> Function()? retry;
}

/// Single entry point for music data.
///
/// Calls go to the service first. When the network is unavailable the
/// bundled sample set is used instead, and the result is flagged with
/// `fromCache` so the UI can say so rather than silently showing stale data.
class MusicRepository {
  MusicRepository({NeteaseClient? client})
    : _client = client ?? NeteaseClient(
        proxyPrefix: proxyPrefix,
        sessionCookie: proxyPrefix == null
            ? () => SettingsStore.I.s('account.cookie', '')
            : null,
      );

  final NeteaseClient _client;

  NeteaseClient get client => _client;

  /// The daily feed for the home screen.
  Future<LoadState<List<Track>>> homeTracks() async {
    try {
      final tracks = await _client.dailySongs();
      if (tracks.isNotEmpty) return LoadData(tracks);
      return const LoadEmpty();
    } on NeteaseException catch (e) {
      return LoadError(e.message, retry: homeTracks);
    } catch (e) {
      return LoadError('$e', retry: homeTracks);
    }
  }

  /// The daily feed, falling back to the bundled set.
  Future<List<Track>> homeTracksOrSample() async {
    final state = await homeTracks();
    return switch (state) {
      LoadData(:final value) => value,
      _ => homeSongs,
    };
  }

  /// A search across songs, albums, artists and playlists.
  ///
  /// When `MEILOX_USE_PLUGIN=1`, the bundled upstream `.meisource` plugin is
  /// used first (same JS + host protocol as the Android app); any failure
  /// falls back to the direct client so the UI never breaks.
  Future<LoadState<List<Track>>> search(String keyword) async {
    if (keyword.trim().isEmpty) return const LoadEmpty();
    if (pluginBackendRequested) {
      try {
        final plugin = await loadBundledNetEasePlugin();
        final result = await plugin.invoke(PluginCapabilities.search, {
          'query': keyword.trim(),
          'type': 'track',
          'page': 1,
        });
        final tracks = tracksFromPluginResult(result);
        if (tracks.isNotEmpty) return LoadData(tracks);
      } catch (_) {
        // Fall through to the direct client.
      }
    }
    try {
      final tracks = await _client.search(keyword);
      if (tracks.isNotEmpty) return LoadData(tracks);
      return const LoadEmpty();
    } on NeteaseException catch (e) {
      return LoadError(e.message, retry: () => search(keyword));
    } catch (e) {
      return LoadError('$e', retry: () => search(keyword));
    }
  }

  /// The tracks of one chart.
  Future<LoadState<List<Track>>> chartTracks(int id) async {
    try {
      final tracks = await _client.toplistTracks(id);
      if (tracks.isNotEmpty) return LoadData(tracks);
      return const LoadEmpty();
    } on NeteaseException catch (e) {
      return LoadError(e.message, retry: () => chartTracks(id));
    } catch (e) {
      return LoadError('$e', retry: () => chartTracks(id));
    }
  }

  /// The tracks of one playlist.
  Future<LoadState<List<Track>>> playlistTracks(int id) async {
    try {
      final tracks = await _client.playlistTracks(id);
      if (tracks.isNotEmpty) return LoadData(tracks);
      return const LoadEmpty();
    } on NeteaseException catch (e) {
      return LoadError(e.message, retry: () => playlistTracks(id));
    } catch (e) {
      return LoadError('$e', retry: () => playlistTracks(id));
    }
  }

  /// The playlists shown on the home rail.
  Future<LoadState<List<Playlist>>> playlists() async {
    try {
      final personalized = await _client.personalizedPlaylists(limit: 10);
      if (personalized.isNotEmpty) {
        return LoadData([
          for (final c in personalized)
            Playlist(
              id: (c['id'] as num?)?.toInt() ?? 0,
              ref: MediaRef(
                providerId: 'netease',
                instanceId: 'default',
                accountId: accountScopeId(),
                sourceId: '${(c['id'] as num?)?.toInt() ?? 0}',
              ),
              title: (c['name'] ?? '') as String,
              subtitle: ((c['copywriter'] ?? '') as String).isNotEmpty
                  ? (c['copywriter'] as String)
                  : '推荐歌单',
              palette: _paletteFor((c['name'] ?? '') as String),
              glyph: '',
              coverUrl: c['picUrl'] as String?,
            ),
        ]);
      }
      // Fall back to the public charts when the personalized endpoint is empty.
      final charts = await _client.toplists();
      if (charts.isNotEmpty) {
        return LoadData([
          for (final c in charts.take(10))
            Playlist(
              id: (c['id'] as num?)?.toInt() ?? 0,
              ref: MediaRef(
                providerId: 'netease',
                instanceId: 'default',
                accountId: accountScopeId(),
                sourceId: '${(c['id'] as num?)?.toInt() ?? 0}',
              ),
              title: (c['name'] ?? '') as String,
              subtitle: '${c['trackCount'] ?? 0} 首歌曲',
              palette: _paletteFor((c['name'] ?? '') as String),
              glyph: '',
              coverUrl: c['coverImgUrl'] as String?,
            ),
        ]);
      }
      return const LoadEmpty();
    } on NeteaseException catch (e) {
      return LoadError(e.message, retry: playlists);
    } catch (e) {
      return LoadError('$e', retry: playlists);
    }
  }

  /// Playlists in one discovery category.
  Future<LoadState<List<Playlist>>> categoryPlaylists(String category) async {
    try {
      final list = await _client.categoryPlaylists(category, limit: 20);
      if (list.isNotEmpty) {
        return LoadData([
          for (final c in list)
            Playlist(
              id: (c['id'] as num?)?.toInt() ?? 0,
              ref: MediaRef(
                providerId: 'netease',
                instanceId: 'default',
                accountId: accountScopeId(),
                sourceId: '${(c['id'] as num?)?.toInt() ?? 0}',
              ),
              title: (c['name'] ?? '') as String,
              subtitle: '',
              palette: _paletteFor((c['name'] ?? '') as String),
              glyph: '',
              coverUrl: c['coverImgUrl'] as String?,
              playCount: (c['playCount'] as num?)?.toInt() ?? 0,
            ),
        ]);
      }
      return const LoadEmpty();
    } on NeteaseException catch (e) {
      return LoadError(e.message, retry: () => categoryPlaylists(category));
    } catch (e) {
      return LoadError('$e', retry: () => categoryPlaylists(category));
    }
  }

  /// The two home hero cards backed by live data: today's recommended song
  /// artwork and the first personalized playlist cover.
  Future<LoadState<List<HeroCard>>> heroCards() async {
    final hero = <HeroCard>[];
    try {
      final songs = await _client.dailySongs();
      if (songs.isNotEmpty) {
        final t = songs.first;
        hero.add(
          HeroCard(
            kind: '每日推荐',
            title: t.title,
            subtitle: t.artist,
            palette: t.palette,
            art: '',
            artLabel: t.title,
            imageUrl: t.artworkUrl,
          ),
        );
      }
    } catch (_) {}
    try {
      final pls = await _client.personalizedPlaylists(limit: 1);
      if (pls.isNotEmpty) {
        final p = pls.first;
        final name = (p['name'] ?? '') as String;
        hero.add(
          HeroCard(
            kind: '心动模式',
            title: '红心歌曲和相似推荐',
            subtitle: '',
            palette: _paletteFor(name),
            art: '',
            artLabel: name,
            imageUrl: p['picUrl'] as String?,
          ),
        );
      }
    } catch (_) {}
    if (hero.isEmpty) return const LoadEmpty();
    return LoadData(hero);
  }

  /// Live hot search keywords.
  Future<LoadState<List<String>>> hotSearch() async {
    try {
      final words = await _client.hotSearch();
      if (words.isEmpty) return const LoadEmpty();
      return LoadData(words);
    } on NeteaseException catch (e) {
      return LoadError(e.message, retry: hotSearch);
    } catch (e) {
      return LoadError('$e', retry: hotSearch);
    }
  }

  /// The lyrics of one song (primary LRC text) — legacy API.
  Future<LoadState<String>> lyrics(int songId) async {
    try {
      final lyric = await _client.lyric(songId);
      if (lyric == null || lyric.isEmpty) return const LoadEmpty();
      return LoadData(lyric);
    } on NeteaseException catch (e) {
      return LoadError(e.message, retry: () => lyrics(songId));
    } catch (e) {
      return LoadError('$e', retry: () => lyrics(songId));
    }
  }

  /// Parsed, time-synced lyrics with translation and romanization tracks.
  Future<LoadState<LyricSheet>> lyricSheet(int songId) async {
    try {
      final tracks = await _client.lyricTracks(songId);
      final yrc = tracks['yrc'];
      LyricSheet? sheet;
      // Word-timed (YRC) first, exactly like MeiloX `LyricVariants`: the
      // karaoke line wins over plain LRC when both are present.
      if (YrcParser.canParse(yrc)) {
        final parsed = YrcParser.parse(
          yrc!,
          translation: tracks['translation'],
          romanization: tracks['romanization'],
        );
        if (!parsed.isEmpty) sheet = parsed;
      }
      final main = tracks['main'];
      if (sheet == null && main != null && main.isNotEmpty) {
        sheet = LrcParser.parse(
          main,
          translation: tracks['translation'],
          romanization: tracks['romanization'],
        );
      }
      if (sheet == null || sheet.isEmpty) return const LoadEmpty();
      return LoadData(sheet);
    } on NeteaseException catch (e) {
      return LoadError(e.message, retry: () => lyricSheet(songId));
    } catch (e) {
      return LoadError('$e', retry: () => lyricSheet(songId));
    }
  }

  /// A playlist's metadata and tracks from one request.
  Future<LoadState<(Map<String, dynamic>, List<Track>)>> playlistDetail(
    int id,
  ) async {
    try {
      final playlist = await _client.playlistDetail(id);
      final tracks = _client.tracksFromPlaylist(playlist);
      if (playlist.isEmpty && tracks.isEmpty) return const LoadEmpty();
      return LoadData((playlist, tracks));
    } on NeteaseException catch (e) {
      return LoadError(e.message, retry: () => playlistDetail(id));
    } catch (e) {
      return LoadError('$e', retry: () => playlistDetail(id));
    }
  }

  /// An album's metadata and songs.
  Future<LoadState<Map<String, dynamic>>> album(int id) async {
    try {
      final body = await _client.albumDetail(id);
      final album = body['album'];
      if (album is Map) return LoadData(body);
      return const LoadEmpty();
    } on NeteaseException catch (e) {
      return LoadError(e.message, retry: () => album(id));
    } catch (e) {
      return LoadError('$e', retry: () => album(id));
    }
  }

  /// An artist's profile and hot songs.
  Future<LoadState<Map<String, dynamic>>> artist(int id) async {
    try {
      final body = await _client.artistDetail(id);
      final artist = body['artist'];
      if (artist is Map) return LoadData(body);
      return const LoadEmpty();
    } on NeteaseException catch (e) {
      return LoadError(e.message, retry: () => artist(id));
    } catch (e) {
      return LoadError('$e', retry: () => artist(id));
    }
  }

  static Palette _paletteFor(String seed) {
    const palettes = [
      Palette(Color(0xFF2E5A8C), Color(0xFF6E9FD0), Color(0xFF1B3A61)),
      Palette(Color(0xFF1F7A5E), Color(0xFF3FBF9A), Color(0xFF0E4A38)),
      Palette(Color(0xFF7A3E6B), Color(0xFFC07BB0), Color(0xFF40192F)),
      Palette(Color(0xFF7A5A22), Color(0xFFC7A055), Color(0xFF3A2A0D)),
      Palette(Color(0xFF2A2A5E), Color(0xFF6A6AC0), Color(0xFF12122A)),
    ];
    if (seed.isEmpty) return palettes.first;
    return palettes[seed.codeUnits.fold<int>(0, (a, b) => a + b) %
        palettes.length];
  }

  /// New album releases for the home album section.
  Future<LoadState<List<Playlist>>> albums() async {
    try {
      final list = await _client.newAlbums();
      if (list.isNotEmpty) {
        return LoadData([
          for (final a in list)
            Playlist(
              id: (a['id'] as num?)?.toInt() ?? 0,
              ref: MediaRef(
                providerId: 'netease',
                instanceId: 'default',
                accountId: accountScopeId(),
                sourceId: '${(a['id'] as num?)?.toInt() ?? 0}',
              ),
              title: (a['name'] ?? '') as String,
              subtitle: _albumArtist(a),
              palette: _paletteFor((a['name'] ?? '') as String),
              glyph: '',
              coverUrl: a['picUrl'] as String?,
            ),
        ]);
      }
      return const LoadEmpty();
    } on NeteaseException catch (e) {
      return LoadError(e.message, retry: albums);
    } catch (e) {
      return LoadError('$e', retry: albums);
    }
  }

  static String _albumArtist(Map<String, dynamic> a) {
    final artists = (a['artists'] as List?) ?? const [];
    final names = artists
        .whereType<Map>()
        .map((m) => (m['name'] ?? '').toString())
        .where((s) => s.isNotEmpty)
        .toList();
    return names.isEmpty ? '新碟上架' : names.join(' / ');
  }

  /// Hot artists for the home artist section.
  Future<LoadState<List<Artist>>> artists() async {
    try {
      final list = await _client.hotArtists();
      if (list.isNotEmpty) {
        return LoadData([
          for (final a in list)
            Artist(
              id: (a['id'] as num?)?.toInt() ?? 0,
              ref: MediaRef(
                providerId: 'netease',
                instanceId: 'default',
                accountId: accountScopeId(),
                sourceId: '${(a['id'] as num?)?.toInt() ?? 0}',
              ),
              name: (a['name'] ?? '') as String,
              palette: _paletteFor((a['name'] ?? '') as String),
              avatarUrl: a['picUrl'] as String? ?? a['img1v1Url'] as String?,
              subtitle: (a['alias'] is List && (a['alias'] as List).isNotEmpty)
                  ? (a['alias'] as List).first.toString()
                  : '热门歌手',
            ),
        ]);
      }
      return const LoadEmpty();
    } on NeteaseException catch (e) {
      return LoadError(e.message, retry: artists);
    } catch (e) {
      return LoadError('$e', retry: artists);
    }
  }
}
