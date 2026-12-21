import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:flutter/painting.dart';

import 'package:http/http.dart' as http;

import '../domain/models.dart';
import '../state/account_scope.dart';
import 'netease_crypto.dart';

enum CatalogSearchType {
  song(1, '歌曲', 'songs', 'songCount', 'track'),
  album(10, '专辑', 'albums', 'albumCount', 'album'),
  artist(100, '歌手', 'artists', 'artistCount', 'artist'),
  playlist(1000, '歌单', 'playlists', 'playlistCount', 'playlist');

  const CatalogSearchType(
    this.code,
    this.label,
    this.key,
    this.countKey,
    this.route,
  );

  final int code;
  final String label;
  final String key;
  final String countKey;
  final String route;

  List<Map<String, dynamic>> rows(Map<String, dynamic> result) {
    final values = result[key];
    return values is List
        ? values.whereType<Map<String, dynamic>>().toList()
        : [];
  }
}

/// NetEase Cloud Music API client.
///
/// The request envelope follows MeloX's `NeteaseDirectClient`:
/// eapi encryption, an `interface.music.163.com` base, and a synthetic
/// device identity in the header block.
class NeteaseClient {
  NeteaseClient({
    http.Client? httpClient,
    this._cookie,
    this._proxyPrefix,
    this.sessionCookie,
  }) : _http = httpClient ?? http.Client();

  final http.Client _http;
  String? _cookie;
  final String Function()? sessionCookie;

  /// The same-origin proxy prefix, when the app runs in a browser.
  ///
  /// The service sends no `Access-Control-Allow-Origin` header, so a browser
  /// cannot call it directly. The prefix points at the pass-through proxy in
  /// `tools/proxy.py`; native builds leave it null and call the service
  /// directly.
  final String? _proxyPrefix;

  /// The base URL for a web path.
  String _webBase(String path) {
    final prefix = _proxyPrefix;
    if (prefix == null) return 'https://music.163.com$path';
    return '$prefix$path';
  }

  /// The base URL for an encrypted path.
  String _eapiBase(String path) {
    final prefix = _proxyPrefix;
    if (prefix == null) {
      return 'https://interface.music.163.com'
          '${path.replaceFirst('/api/', '/eapi/')}';
    }
    return '$prefix${path.replaceFirst('/api/', '/eapi/')}';
  }

  String get cookie => _cookie ?? sessionCookie?.call() ?? '';
  set cookie(String value) => _cookie = value;
  bool get isLoggedIn => cookie.contains('MUSIC_U');

  /// The browser identity MeloX sends.
  ///
  /// The web endpoints answer with an empty body when these cookies are
  /// missing, so forwarding only `MUSIC_U` is not enough.
  static final String _userAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';

  static final String _deviceId = _randomHex(32);
  static final String _wnmcid =
      '${_randomLower(6)}.${DateTime.now().millisecondsSinceEpoch}.01.0';

  /// The pc client profile MeloX uses for the web endpoints.
  static const String _appVersion = '3.1.17.204416';
  static const String _osVersion =
      'Microsoft-Windows-10-Professional-build-19045-64bit';

  Map<String, String> _headers({bool authenticated = false}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final header = <String, String>{
      'os': authenticated ? 'iPhone OS' : 'pc',
      'appver': authenticated ? '9.0.90' : _appVersion,
      'osver': authenticated ? '16.2' : _osVersion,
      'buildver': '$now',
      'channel': authenticated ? 'distribution' : 'netease',
      'requestId': '${now}_0000',
      '__csrf': '',
      'deviceId': _deviceId,
      if (authenticated) 'versioncode': '140',
      if (authenticated) 'mobilename': '',
      if (authenticated) 'resolution': '1920x1080',
    };
    return header;
  }

  /// Performs an eapi call and returns the decoded response body.
  Future<Map<String, dynamic>> eapi(
    String uri, {
    Map<String, dynamic> data = const {},
    bool authenticated = false,
  }) async {
    final payload = <String, dynamic>{
      ...data,
      'header': _headers(authenticated: authenticated),
    };
    final params = NeteaseCrypto.eapiParams(uri, payload);
    return _withRetry(() async {
      try {
        final response = await _http
            .post(
              Uri.parse(_eapiBase(uri)),
              body: {'params': params},
              headers: {
                ..._commonHeaders(),
                'Content-Type': 'application/x-www-form-urlencoded',
                'Cookie': _cookieHeader(uri),
              },
            )
            .timeout(const Duration(seconds: 3));
        return _decode(response, uri);
      } on TimeoutException {
        throw NeteaseException('空响应 timeout for $uri');
      }
    }, uri);
  }

  /// Retries a request that came back empty.
  ///
  /// The service answers HTTP 200 with an empty body when it is throttling
  /// the caller. MeloX handles this the same way — three attempts with a
  /// back-off of 180ms times the attempt number
  /// (`NeteaseDirectClient.retryEmptyResponse`).
  Future<Map<String, dynamic>> _withRetry(
    Future<Map<String, dynamic>> Function() send,
    String what,
  ) async {
    const attempts = 5;
    for (var attempt = 0; attempt < attempts; attempt++) {
      try {
        return await send();
      } on NeteaseException catch (e) {
        final rateLimited = e.message.contains('-462');
        final retryable =
            e.message.startsWith('空响应') ||
            rateLimited ||
            e.message.contains('HTTP 5');
        if (!retryable || attempt + 1 >= attempts) rethrow;
        await Future<void>.delayed(
          Duration(
            milliseconds: rateLimited
                ? 300 * (attempt + 1)
                : 200 * (attempt + 1),
          ),
        );
      }
    }
    throw NeteaseException('空响应 for $what');
  }

  Map<String, String> _commonHeaders() => {
    'User-Agent': _userAgent,
    'Referer': 'https://music.163.com/',
    'Accept': 'application/json, text/plain, */*',
    'Accept-Language': 'zh-CN,zh;q=0.9',
  };

  /// MeloX's `processedWeapiCookieHeader`.
  ///
  /// The web endpoints return an HTTP 200 with an empty body when some of
  /// these browser/device cookies are missing, so the full set is always
  /// sent. A logged-in session's own cookies win over the synthetic ones.
  String _cookieHeader(String uri) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final values = <String, String>{
      '__remember_me': 'true',
      'ntes_kaola_ad': '1',
      '_ntes_nuid': _deviceId,
      '_ntes_nnid': '$_deviceId,$now',
      'WNMCID': _wnmcid,
      'WEVNSM': '1.0.0',
      'osver': _osVersion,
      'deviceId': _deviceId,
      'os': 'pc',
      'channel': 'netease',
      'appver': _appVersion,
    };
    if (!uri.contains('login')) {
      values['NMTID'] = _randomHex(16);
    }
    for (final part in cookie.split(';')) {
      final kv = part.split('=');
      if (kv.length == 2 && kv.first.trim().isNotEmpty) {
        values[kv.first.trim()] = kv[1].trim();
      }
    }
    final keys = values.keys.toList()..sort();
    return keys.map((k) => '$k=${Uri.encodeComponent(values[k]!)}').join('; ');
  }

  /// A GET call against the web endpoints.
  ///
  /// These need no encryption and no device cookie, and they are what the
  /// browser client itself calls.
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic> query = const {},
    bool omitReferer = false,
  }) async {
    final uri = Uri.parse(_webBase(path))
        .replace(queryParameters: query.map((k, v) => MapEntry(k, '$v')));
    final key = uri.toString();
    try {
      final body = await _withRetry(() async {
        try {
          final headers = {..._commonHeaders(), 'Cookie': _cookieHeader(path)};
          // The album / artist endpoints answer -462 when a Referer is
          // present (checked with curl: same UA without Referer returns 200).
          if (omitReferer) headers.remove('Referer');
          final response = await _http
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 3));
          return _decode(response, path);
        } on TimeoutException {
          throw NeteaseException('空响应 timeout for $path');
        }
      }, path);
      _writeCache(key, body);
      return body;
    } on NeteaseException {
      // Keep the last verified response on disk so a throttled (-462) or
      // offline launch can still show the real data it fetched earlier.
      final cached = _readCache(key);
      if (cached != null) return cached;
      rethrow;
    }
  }

  static Directory? _cacheDir() {
    if (kIsWeb) return null;
    try {
      final dir = Directory('${Directory.systemTemp.path}/meilox_api_cache');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      return dir;
    } catch (_) {
      return null;
    }
  }

  static String _cacheKey(String value) {
    // FNV-1a 64-bit style hash to keep filenames short and stable.
    var hash = 0xcbf29ce484222325;
    for (final code in value.codeUnits) {
      hash ^= code;
      hash = (hash * 0x100000001b3) & 0x7fffffffffffffff;
    }
    return hash.toRadixString(16);
  }

  /// Only remove a verified entry for this song, never the entire API cache.
  static Future<bool> removeLyricCache(int songId) async {
    final dir = _cacheDir();
    if (dir == null || songId <= 0) return false;
    final key = 'lyric-v1:$songId';
    final file = File('${dir.path}/${_cacheKey(key)}.json');
    if (!await file.exists()) return false;
    final data = jsonDecode(await file.readAsString());
    if (data is! Map || data['key'] != key) return false;
    await file.delete();
    return true;
  }

  static void _writeCache(String key, Map<String, dynamic> body) {
    final dir = _cacheDir();
    if (dir == null) return;
    try {
      final file = File('${dir.path}/${_cacheKey(key)}.json');
      file.writeAsStringSync(jsonEncode({'key': key, 'body': body}));
    } catch (_) {}
  }

  static Map<String, dynamic>? _readCache(String key) {
    final dir = _cacheDir();
    if (dir == null) return null;
    try {
      final file = File('${dir.path}/${_cacheKey(key)}.json');
      if (!file.existsSync()) return null;
      final data = jsonDecode(file.readAsStringSync());
      if (data is Map && data['key'] == key && data['body'] is Map) {
        return (data['body'] as Map).cast<String, dynamic>();
      }
    } catch (_) {}
    return null;
  }

  /// Decodes a response, turning the service's failure modes into errors.
  ///
  /// An empty body with HTTP 200 is the service's way of rejecting a request
  /// without an error code, and a `code` other than 200 means the endpoint
  /// refused the call.
  Map<String, dynamic> _decode(http.Response response, String what) {
    if (response.statusCode != 200) {
      throw NeteaseException('HTTP ${response.statusCode} for $what');
    }
    if (response.bodyBytes.isEmpty) {
      throw NeteaseException('空响应 for $what');
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw NeteaseException('unexpected payload for $what');
    }
    final code = decoded['code'];
    if (code is int && code != 200 && code != 0) {
      throw NeteaseException('接口错误 $code for $what');
    }
    return decoded;
  }

  // ---- endpoints -------------------------------------------------------

  Future<List<Track>> search(String keyword, {int limit = 30}) async {
    final result = await searchCatalog(
      keyword,
      CatalogSearchType.song,
      limit: limit,
    );
    return tracksFromSearch(result);
  }

  Future<Map<String, dynamic>> searchCatalog(
    String keyword,
    CatalogSearchType type, {
    int limit = 30,
    int offset = 0,
  }) async {
    final body = await get(
      '/api/cloudsearch/pc',
      query: {
        's': keyword,
        'type': type.code,
        'limit': limit,
        'offset': offset,
        'total': true,
      },
    );
    final result = body['result'];
    if (result == null) return const {};
    if (result is! Map<String, dynamic>) {
      throw NeteaseException('搜索返回的数据格式无效');
    }
    return result;
  }

  List<Track> tracksFromSearch(Map<String, dynamic> result) =>
      CatalogSearchType.song.rows(result).map(_trackFromSong).toList();

  Future<Map<String, dynamic>> searchAll(String keyword) async {
    final results = await Future.wait([
      for (final type in CatalogSearchType.values) searchCatalog(keyword, type),
    ]);
    return {
      'code': 200,
      'result': {for (final result in results) ...result},
    };
  }

  /// Song metadata for the given ids.
  Future<List<Track>> songDetail(List<int> ids) async {
    final body = await get(
      '/api/song/detail',
      query: {'ids': '[${ids.join(',')}]', 'cp': false},
    );
    final songs = (body['songs'] as List?) ?? const [];
    return songs
        .whereType<Map>()
        .map((m) => _trackFromSong(m.cast<String, dynamic>()))
        .toList();
  }

  /// The charts.
  ///
  /// `/api/toplist` returns the chart list, but each chart's tracks come
  /// from a second `/api/v3/playlist/detail` request keyed by the chart id.
  Future<List<Map<String, dynamic>>> toplists() async {
    final body = await get('/api/toplist', query: {});
    final list = (body['list'] as List?) ?? const [];
    return list.whereType<Map>().map((m) => m.cast<String, dynamic>()).toList();
  }

  /// The tracks of one chart.
  Future<List<Track>> toplistTracks(int id, {int limit = 50}) async {
    return playlistTracks(id, limit: limit);
  }

  /// The playlist's metadata together with its tracks, in one request.
  Future<Map<String, dynamic>> playlistDetail(int id, {int limit = 200}) async {
    final body = await get(
      '/api/v3/playlist/detail',
      query: {'id': id, 'n': limit, 's': 0},
    );
    return (body['playlist'] as Map?)?.cast<String, dynamic>() ?? const {};
  }

  /// Parses the tracks embedded in a playlist object.
  List<Track> tracksFromPlaylist(Map<String, dynamic> playlist) {
    final tracks = (playlist['tracks'] as List?) ?? const [];
    return tracks
        .whereType<Map>()
        .map((m) => _trackFromSong(m.cast<String, dynamic>()))
        .toList();
  }

  /// The playlist's metadata — cover, description, track count.
  Future<Map<String, dynamic>> playlistMeta(int id) async {
    final body = await get(
      '/api/v3/playlist/detail',
      query: {'id': id, 'n': 1, 's': 0},
    );
    return (body['playlist'] as Map?)?.cast<String, dynamic>() ?? const {};
  }

  /// A playlist's tracks.
  Future<List<Track>> playlistTracks(int id, {int limit = 50}) async {
    final body = await get(
      '/api/v3/playlist/detail',
      query: {'id': id, 'n': limit, 's': 0},
    );
    final playlist =
        (body['playlist'] as Map?)?.cast<String, dynamic>() ?? const {};
    final tracks = (playlist['tracks'] as List?) ?? const [];
    return tracks
        .whereType<Map>()
        .map((m) => _trackFromSong(m.cast<String, dynamic>()))
        .toList();
  }

  /// An artist's songs.
  Future<List<Track>> artistSongs(int id, {int limit = 50}) async {
    final body = await get(
      '/api/artist/songs',
      query: {'id': id, 'limit': limit, 'offset': 0},
      omitReferer: true,
    );
    final songs = (body['songs'] as List?) ?? const [];
    if (songs.isNotEmpty) {
      return songs
          .whereType<Map>()
          .map((m) => _trackFromSong(m.cast<String, dynamic>()))
          .toList();
    }
    // `/api/artist/songs` returns an empty set for some artists; the artist
    // profile endpoint still carries `hotSongs`, so fall back to it.
    final detail = await artistDetail(id);
    final hot = (detail['hotSongs'] as List?) ?? const [];
    return hot
        .whereType<Map>()
        .map((m) => _trackFromSong(m.cast<String, dynamic>()))
        .toList();
  }

  /// A user's playlists.
  Future<Map<String, dynamic>> userPlaylists(int uid) async {
    return get(
      '/api/user/playlist',
      query: {'uid': uid, 'limit': 50, 'offset': 0},
    );
  }

  /// The daily recommendation list.
  Future<List<Track>> dailySongs() async {
    final body = await get(
      '/api/v3/discovery/recommend/songs',
      query: {'limit': 30},
    );
    final data = (body['data'] as Map?)?.cast<String, dynamic>() ?? const {};
    final songs = (data['dailySongs'] as List?) ?? const [];
    return songs
        .whereType<Map>()
        .map((m) => _trackFromSong(m.cast<String, dynamic>()))
        .toList();
  }

  /// Personalized playlists used for the home "推荐歌单" rail.
  Future<List<Map<String, dynamic>>> personalizedPlaylists({
    int limit = 10,
  }) async {
    final body = await get(
      '/api/personalized/playlist',
      query: {'limit': limit},
    );
    final list = (body['result'] as List?) ?? const [];
    return list.whereType<Map>().map((m) => m.cast<String, dynamic>()).toList();
  }

  /// Playlists in a discovery category (华语, 流行, ...).
  Future<List<Map<String, dynamic>>> categoryPlaylists(
    String category, {
    int limit = 20,
  }) async {
    final body = await get(
      '/api/playlist/list',
      query: {'cat': category, 'limit': limit, 'offset': 0},
    );
    final list = (body['playlists'] as List?) ?? const [];
    return list.whereType<Map>().map((m) => m.cast<String, dynamic>()).toList();
  }

  /// Hot search keywords.
  Future<List<String>> hotSearch() async {
    final body = await get('/api/search/hot', query: {'type': 1111});
    final result =
        (body['result'] as Map?)?.cast<String, dynamic>() ?? const {};
    final hots = (result['hots'] as List?) ?? const [];
    return hots
        .whereType<Map>()
        .map((m) => (m['first'] ?? '').toString())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  /// The latest albums shown on the home album rail.
  Future<List<Map<String, dynamic>>> newAlbums({int limit = 12}) async {
    final body = await get(
      '/api/album/new',
      query: {'limit': limit},
      omitReferer: true,
    );
    return ((body['albums'] as List?) ?? const [])
        .whereType<Map>()
        .map((m) => m.cast<String, dynamic>())
        .toList();
  }

  /// The hot artist list backing the home artist rail.
  Future<List<Map<String, dynamic>>> hotArtists({int limit = 12}) async {
    final body = await get(
      '/api/artist/list',
      query: {'type': 1, 'limit': limit},
      omitReferer: true,
    );
    return ((body['artists'] as List?) ?? const [])
        .whereType<Map>()
        .map((m) => m.cast<String, dynamic>())
        .toList();
  }

  /// An album's metadata and its songs.
  Future<Map<String, dynamic>> albumDetail(int id) async {
    return get('/api/v1/album/$id', query: {'ext': true}, omitReferer: true);
  }

  /// An artist's profile and hot songs.
  Future<Map<String, dynamic>> artistDetail(int id) async {
    return get('/api/artist/$id', query: {}, omitReferer: true);
  }

  Future<String?> playerUrl(int songId, {int br = 128000}) async {
    // Web endpoint first (no login required for free tracks); the outer
    // redirect is the same fallback the mobile web player uses.
    try {
      final body = await get(
        '/api/song/enhance/player/url',
        query: {'ids': '[$songId]', 'br': br},
      );
      final data = (body['data'] as List?) ?? const [];
      if (data.isNotEmpty) {
        final first = (data.first as Map).cast<String, dynamic>();
        final url = first['url'];
        if (url is String && url.isNotEmpty) return url;
      }
    } catch (_) {}
    // Outer redirect: libmpv/http follows it and gets the real mp3 file.
    return 'https://music.163.com/song/media/outer/url?id=$songId.mp3';
  }

  /// NetEase word-timed lyrics (`yrc`) with translation and romanization.
  ///
  /// Mirrors MeiloX `LyricRepository.getLyricV1` + `NeteaseCloudLyricClient`:
  /// `POST interface.music.163.com/api/song/lyric/v1` with `yv=1 ytv=1 yrv=1`
  /// returns `yrc` (line + syllable timings), `ytlrc`/`tlyric` and
  /// `yromalrc`/`romalrc`. Plain `lrc` stays as the fallback when a track has
  /// no word timing.
  Future<Map<String, String?>> lyricTracks(int songId) async {
    String? pick(Map<String, dynamic> body, String key) {
      final map = (body[key] as Map?)?.cast<String, dynamic>();
      final text = map?['lyric'];
      return text is String && text.trim().isNotEmpty ? text : null;
    }

    final uri = Uri.parse('https://interface.music.163.com/api/song/lyric/v1');
    final key = 'lyric-v1:$songId';
    Map<String, dynamic> body;
    try {
      body = await _withRetry(() async {
        try {
          final response = await _http
              .post(
                uri,
                body: {
                  'id': '$songId',
                  'cp': 'false',
                  'tv': '0',
                  'lv': '0',
                  'rv': '0',
                  'kv': '0',
                  'yv': '1',
                  'ytv': '1',
                  'yrv': '1',
                },
                headers: {
                  ..._commonHeaders(),
                  'Content-Type': 'application/x-www-form-urlencoded',
                  'Cookie': _cookieHeader('/api/song/lyric/v1'),
                },
              )
              .timeout(const Duration(seconds: 5));
          return _decode(response, '/api/song/lyric/v1');
        } on TimeoutException {
          throw NeteaseException('空响应 timeout for lyric');
        }
      }, 'lyric');
      _writeCache(key, body);
    } on NeteaseException {
      final cached = _readCache(key);
      if (cached == null) rethrow;
      body = cached;
    }

    return {
      'main': pick(body, 'lrc'),
      'yrc': pick(body, 'yrc'),
      'translation': pick(body, 'ytlrc') ?? pick(body, 'tlyric'),
      'romanization': pick(body, 'yromalrc') ?? pick(body, 'romalrc'),
    };
  }

  /// Resolves the signed-in NetEase uid (used as `MediaRef.accountId`).
  ///
  /// `/api/nuser/account/get` returns `account.id` / `profile.userId` when
  /// the cookie is valid; an empty string means anonymous.
  Future<String> fetchAccountId() async {
    if (!isLoggedIn) return '';
    try {
      final body = await get('/api/nuser/account/get', query: {});
      final account = (body['account'] as Map?)?.cast<String, dynamic>();
      final profile = (body['profile'] as Map?)?.cast<String, dynamic>();
      final uid =
          (account?['id'] as num?)?.toInt() ??
          (profile?['userId'] as num?)?.toInt() ??
          0;
      return uid > 0 ? '$uid' : '';
    } catch (_) {
      return '';
    }
  }

  /// Primary LRC text only — kept for the existing repository API.
  Future<String?> lyric(int songId) async {
    final tracks = await lyricTracks(songId);
    return tracks['main'];
  }

  /// Converts a raw song object into a [Track].
  ///
  /// The web endpoints use `artists` / `album` / `duration`, while the
  /// encrypted ones use `ar` / `al` / `dt`. Both shapes are accepted so one
  /// mapper serves every channel.
  Track _trackFromSong(Map<String, dynamic> song) {
    final artistList = (song['ar'] ?? song['artists']) as List? ?? const [];
    final artistMaps = artistList.whereType<Map>().toList();
    final artists = artistMaps
        .map((m) => (m['name'] ?? '').toString())
        .join(' / ');
    final artistId = artistMaps.isEmpty
        ? 0
        : (artistMaps.first['id'] as num?)?.toInt() ?? 0;
    final albumMap = ((song['al'] ?? song['album']) as Map?)
        ?.cast<String, dynamic>();
    final album = (albumMap?['name'] ?? '') as String;
    final albumId = (albumMap?['id'] as num?)?.toInt() ?? 0;
    final title = (song['name'] ?? '').toString();
    final picUrl = (albumMap?['picUrl'] ?? '') as String;
    final id = (song['id'] as num?)?.toInt() ?? 0;
    final durationMs = (song['dt'] ?? song['duration'] ?? 0) as num? ?? 0;
    return Track(
      id: id,
      title: title,
      artist: artists,
      album: album,
      albumId: albumId,
      artistId: artistId,
      palette: _paletteFor(title),
      glyph: '',
      artworkUrl: picUrl.isEmpty ? null : picUrl,
      duration: Duration(milliseconds: durationMs.toInt()),
      ref: MediaRef(
        providerId: 'netease',
        instanceId: 'default',
        accountId: accountScopeId(),
        sourceId: '$id',
      ),
    );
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

  static String _randomHex(int length) {
    const chars = '0123456789ABCDEF';
    return List.generate(
      length,
      (i) => chars[(DateTime.now().microsecondsSinceEpoch >> (i % 8)) % 16],
    ).join();
  }

  static String _randomLower(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyz';
    return List.generate(
      length,
      (i) => chars[(DateTime.now().microsecondsSinceEpoch >> (i % 8)) % 26],
    ).join();
  }
}

class NeteaseException implements Exception {
  const NeteaseException(this.message);
  final String message;
  @override
  String toString() => 'NeteaseException: $message';
}
