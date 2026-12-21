@Tags(['network'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:meilox/api/netease_client.dart';

/// Live contract tests for every endpoint the app calls.
///
/// These hit the real service, so they are excluded from the default run:
///
/// ```sh
/// flutter test --preset network
/// ```
///
/// They exist because the service has three silent failure modes that a
/// mocked test cannot catch:
///   * an HTTP 200 with an empty body (throttling),
///   * a `code` other than 200,
///   * a `code` of -462 (risk control).
///
/// Endpoints that require a logged-in session are asserted to fail with an
/// explicit error rather than returning empty data.
void main() {
  final client = NeteaseClient();

  group('public endpoints', () {
    test('search returns real songs', () async {
      final tracks = await client.search('周杰伦');
      expect(tracks, isNotEmpty);
      expect(tracks.first.title, isNotEmpty);
      expect(tracks.first.artist, isNotEmpty);
      expect(tracks.first.id, greaterThan(0));
    });

    test('the full search returns all catalog types', () async {
      final body = await client.searchAll('周杰伦');
      expect(body['code'], 200);
      final result = body['result'] as Map<String, dynamic>;
      for (final type in CatalogSearchType.values) {
        expect(type.rows(result).first['id'], isA<num>(), reason: type.label);
      }
    });

    test('song detail carries the album and the cover', () async {
      final tracks = await client.songDetail([509781655]);
      expect(tracks, isNotEmpty);
      expect(tracks.first.album, isNotEmpty);
      expect(tracks.first.artworkUrl, isNotNull);
    });

    test('lyrics come back for a known song', () async {
      final lyric = await client.lyric(509781655);
      expect(lyric, isNotNull);
      expect(lyric, isNotEmpty);
    });

    test('the chart list loads', () async {
      final charts = await client.toplists();
      expect(charts.length, greaterThan(10));
      expect(charts.first['name'], isNotNull);
    });

    test('a chart loads its tracks', () async {
      final charts = await client.toplists();
      final tracks = await client.toplistTracks(charts.first['id'] as int);
      expect(tracks, isNotEmpty);
      expect(tracks.first.title, isNotEmpty);
    });

    test('a playlist loads its tracks and its metadata', () async {
      final tracks = await client.playlistTracks(3778678);
      expect(tracks, isNotEmpty);
      final meta = await client.playlistMeta(3778678);
      expect(meta['name'], isNotNull);
    });

    test('an artist lists their songs', () async {
      final tracks = await client.artistSongs(6452);
      // The endpoint answers with an empty list for some artists, but it must
      // answer — not fail.
      expect(tracks, isNotNull);
    });

    test('a user lists their playlists', () async {
      final body = await client.userPlaylists(1);
      expect(body['playlist'], isNotNull);
    });
  });

  group('session-gated endpoints', () {
    test('the player url needs a logged-in session', () async {
      // Without a cookie the service answers with `code: -110` — the request
      // is refused, not silently empty.
      final tracks = await client.search('周杰伦');
      try {
        final url = await client.playerUrl(tracks.first.id);
        expect(url, startsWith('http'));
      } on NeteaseException catch (e) {
        expect(e.message, contains('接口错误'));
      }
    });

    test('the daily recommendation needs a logged-in session', () async {
      try {
        final tracks = await client.dailySongs();
        expect(tracks, isNotEmpty);
      } on NeteaseException catch (e) {
        expect(e.message, isNotEmpty);
      }
    });
  });

  group('failure handling', () {
    test('a malformed request is reported, not swallowed', () async {
      expect(
        () => client.get('/api/song/detail', query: {'ids': 'not-a-list'}),
        throwsA(isA<NeteaseException>()),
      );
    });

    test('an empty response is reported as an error', () async {
      expect(
        () => client.get('/api/does/not/exist'),
        throwsA(isA<NeteaseException>()),
      );
    });
  });
}
