import 'dart:convert';
import 'dart:io';

import '../state/settings_store.dart';
import 'music_repository.dart';

/// Sign-in failure with a message that names the real cause.
class NeteaseLoginException implements Exception {
  const NeteaseLoginException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// One QR sign-in attempt.
class NeteaseQr {
  const NeteaseQr({required this.key, required this.url});
  final String key;
  final Uri url;
}

enum NeteaseQrStatus { waiting, scanned, expired, signedIn }

class NeteaseQrPoll {
  const NeteaseQrPoll(this.status, {this.account, this.message});
  final NeteaseQrStatus status;
  final NeteaseVerifiedAccount? account;
  final String? message;
}

/// A cookie that `/api/w/nuser/account/get` accepted.
class NeteaseVerifiedAccount {
  const NeteaseVerifiedAccount({
    required this.cookie,
    required this.id,
    this.nickname = '',
    this.avatarUrl,
  });
  final String cookie;
  final int id;
  final String nickname;
  final String? avatarUrl;
}

/// Port of MeloX's `NeteaseLoginSession.swift`.
///
/// MeloX signs in without any private SDK: a plain `music.163.com/api`
/// QR handshake, the cookies the service sets, and a verification call.
/// Nothing here is encrypted or signed, and no URS / security-header native
/// component is involved.
class NeteaseQrLoginSession {
  NeteaseQrLoginSession() {
    _client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      ..autoUncompress = true;
    final proxy = SettingsStore.I.s('network.proxy', '');
    if (proxy.isNotEmpty) {
      _client.findProxy = (_) => 'PROXY $proxy';
    }
  }

  static final Uri origin = Uri.parse('https://music.163.com');

  late final HttpClient _client;
  final Map<String, String> _jar = <String, String>{};

  void close() => _client.close(force: true);

  /// `POST /api/login/qrcode/unikey` (type 3) -> the code key and the URL the
  /// NetEase app scans.
  Future<NeteaseQr> makeQr() async {
    final reply = await _request(
      'login/qrcode/unikey',
      form: const {'type': '3'},
    );
    final data = reply['data'];
    final key = (reply['unikey'] ??
            (data is Map ? data['unikey'] : null) ??
            '')
        .toString();
    if (_code(reply) != 200 || key.isEmpty) {
      throw NeteaseLoginException(_serviceMessage(reply));
    }
    return NeteaseQr(
      key: key,
      url: origin.replace(path: '/login', queryParameters: {'codekey': key}),
    );
  }

  /// `POST /api/login/qrcode/client/login`: 800 expired, 801 waiting,
  /// 802 scanned, 803 signed in.
  Future<NeteaseQrPoll> poll(NeteaseQr qr) async {
    final reply = await _request(
      'login/qrcode/client/login',
      form: {'key': qr.key, 'type': '3'},
    );
    switch (_code(reply)) {
      case 800:
        return const NeteaseQrPoll(NeteaseQrStatus.expired);
      case 801:
        return const NeteaseQrPoll(NeteaseQrStatus.waiting);
      case 802:
        return const NeteaseQrPoll(NeteaseQrStatus.scanned);
      case 803:
        final account = await verify(cookieHeader());
        return NeteaseQrPoll(NeteaseQrStatus.signedIn, account: account);
      default:
        throw NeteaseLoginException(_serviceMessage(reply));
    }
  }

  /// `GET /api/w/nuser/account/get` with the candidate cookie: the account
  /// must exist before any session is replaced.
  Future<NeteaseVerifiedAccount> verify(String? candidate) async {
    if (candidate == null || candidate.isEmpty) {
      throw const NeteaseLoginException('未能验证网易云账号，请重新登录。');
    }
    final reply = await _request(
      'w/nuser/account/get',
      headers: {'Cookie': candidate},
    );
    final account = reply['account'];
    final id = account is Map ? (account['id'] as num?)?.toInt() ?? 0 : 0;
    if (_code(reply) != 200 || id <= 0) {
      throw const NeteaseLoginException('未能验证网易云账号，请重新登录。');
    }
    final profile = reply['profile'];
    return NeteaseVerifiedAccount(
      cookie: candidate,
      id: id,
      nickname: profile is Map ? (profile['nickname'] ?? '').toString() : '',
      avatarUrl:
          profile is Map ? profile['avatarUrl']?.toString() : null,
    );
  }

  /// The cookie header for this transaction, or null without `MUSIC_U`.
  String? cookieHeader() {
    final musicU = _jar['MUSIC_U'];
    if (musicU == null || musicU.isEmpty) return null;
    return _jar.entries.map((e) => '${e.key}=${e.value}').join('; ');
  }

  static int _code(Map<String, dynamic> reply) =>
      (reply['code'] as num?)?.toInt() ?? 0;

  static String _serviceMessage(Map<String, dynamic> reply) {
    final message = reply['message']?.toString();
    return message == null || message.isEmpty
        ? '网易云暂时无法完成此方式的登录，可重试或使用网页登录。'
        : message;
  }

  Future<Map<String, dynamic>> _request(
    String route, {
    Map<String, String> form = const {},
    Map<String, String> headers = const {},
  }) async {
    final uri = origin.replace(path: '/api/$route');
    final post = form.isNotEmpty;
    final request = await _client.openUrl(post ? 'POST' : 'GET', uri);
    request.headers.set('Referer', '${origin.toString()}/');
    request.headers.set('x-os', 'web');
    if (post) {
      request.headers.contentType =
          ContentType('application', 'x-www-form-urlencoded');
      request.write(form.entries
          .map((e) =>
              '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}')
          .join('&'));
    }
    final saved = cookieHeader();
    if (saved != null) request.headers.set('Cookie', saved);
    headers.forEach(request.headers.set);
    final response = await request.close();
    final status = response.statusCode;
    if (status < 200 || status >= 300) {
      throw NeteaseLoginException('网易云返回 HTTP $status');
    }
    // MeloX rejects a response that left the origin.
    for (final redirect in response.redirects) {
      if (redirect.location.host != origin.host) {
        throw const NeteaseLoginException('网易云登录请求被重定向到其他站点。');
      }
    }
    _storeCookies(response.headers);
    final body = await utf8.decoder.bind(response).join();
    final decoded = jsonDecode(body);
    if (decoded is! Map) {
      throw const NeteaseLoginException('网易云返回了无法解析的响应。');
    }
    return decoded.cast<String, dynamic>();
  }

  void _storeCookies(HttpHeaders headers) {
    for (final raw in headers['set-cookie'] ?? const <String>[]) {
      final parts = raw.split(';');
      final pair = parts.first.split('=');
      if (pair.length < 2) continue;
      final name = pair.first.trim();
      final value = pair.sublist(1).join('=').trim();
      if (name.isEmpty) continue;
      var expired = false;
      for (final attr in parts.skip(1)) {
        final kv = attr.split('=');
        final key = kv.first.trim().toLowerCase();
        if (key == 'max-age' && kv.length > 1) {
          expired = (int.tryParse(kv[1].trim()) ?? 1) <= 0;
        } else if (key == 'expires' && kv.length > 1) {
          final at = HttpDate.parse(kv.sublist(1).join('=').trim());
          expired = at.isBefore(DateTime.now());
        }
      }
      if (expired) {
        _jar.remove(name);
      } else {
        _jar[name] = value;
      }
    }
  }
}

/// Stores a verified session the way the rest of the app reads it.
void persistVerifiedAccount(NeteaseVerifiedAccount account) {
  SettingsStore.I.set('account.cookie', account.cookie);
  SettingsStore.I.set('account.loggedIn', true);
  SettingsStore.I.set('account.accountId', '${account.id}');
  if (account.nickname.isNotEmpty) {
    SettingsStore.I.set('account.nickname', account.nickname);
  }
  final avatar = account.avatarUrl;
  if (avatar != null && avatar.isNotEmpty) {
    SettingsStore.I.set('account.avatarUrl', avatar);
  }
  MusicRepository().client.cookie = account.cookie;
}
