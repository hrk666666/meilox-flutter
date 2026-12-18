import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'netease_client.dart';

/// Persists the NetEase session across launches.
///
/// The original stores the session cookie in its own preferences and sends it
/// with every request; `NeteaseClient` reads the same cookie value.
class SessionStore {
  SessionStore({SharedPreferences? preferences}) : _prefs = preferences;


  static const String _cookieKey = 'netease.cookie';
  static const String _uidKey = 'netease.uid';

  SharedPreferences? _prefs;

  /// The stored cookie, if any.
  String get cookie => _prefs?.getString(_cookieKey) ?? '';

  /// The stored user id, if any.
  int get uid => _prefs?.getInt(_uidKey) ?? 0;

  bool get isLoggedIn => cookie.contains('MUSIC_U');

  /// Loads the session from disk.
  Future<void> load() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  /// Stores a session cookie — the raw `MUSIC_U` value or a full cookie
  /// string, both of which the original accepts.
  Future<void> save(String cookie) async {
    await load();
    await _prefs!.setString(_cookieKey, cookie);
  }

  /// Stores the user id alongside the cookie.
  Future<void> saveSession({required String cookie, required int uid}) async {
    await load();
    await _prefs!.setString(_cookieKey, cookie);
    await _prefs!.setInt(_uidKey, uid);
  }

  /// Clears the session.
  Future<void> clear() async {
    await load();
    await _prefs!.remove(_cookieKey);
    await _prefs!.remove(_uidKey);
  }

  /// Applies the stored session to a client.
  void applyTo(NeteaseClient client) {
    if (cookie.isNotEmpty) client.cookie = cookie;
  }

  /// Extracts the `MUSIC_U` value from a full cookie string.
  static String musicUFrom(String cookie) {
    for (final part in cookie.split(';')) {
      final kv = part.split('=');
      if (kv.length == 2 && kv.first.trim() == 'MUSIC_U') {
        return kv[1].trim();
      }
    }
    return '';
  }

  /// Builds the JSON payload a QR-login callback returns.
  static Map<String, dynamic> parseQrCallback(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded is Map ? decoded.cast<String, dynamic>() : const {};
    } catch (_) {
      return const {};
    }
  }
}
