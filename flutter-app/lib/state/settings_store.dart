import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// In-memory preference store with write-through persistence.
///
/// Mirrors the keys the original keeps in DataStore (`rememberPreference`).
/// UI reads through [SettingsStore.v] and writes through [SettingsStore.set];
/// listeners rebuild on change.
class SettingsStore extends ChangeNotifier {
  SettingsStore._();
  static final SettingsStore I = SettingsStore._();

  static const _prefix = 'pref.';
  final Map<String, Object?> _values = {};
  SharedPreferences? _prefs;

  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      for (final k in _prefs!.getKeys()) {
        if (k.startsWith(_prefix)) _values[k.substring(_prefix.length)] = _prefs!.get(k);
      }
      notifyListeners();
    } catch (_) {
      // Storage is optional in headless test/screenshot runs.
    }
  }

  T v<T>(String key, T fallback) {
    final raw = _values[key];
    if (raw is T) return raw;
    if (fallback is double && raw is num) return raw.toDouble() as T;
    if (fallback is int && raw is num) return raw.toInt() as T;
    return fallback;
  }

  bool b(String key, bool fallback) => v<bool>(key, fallback);
  double d(String key, double fallback) => v<double>(key, fallback);
  int i(String key, int fallback) => v<int>(key, fallback);
  String s(String key, String fallback) => v<String>(key, fallback);

  void set(String key, Object? value) {
    _values[key] = value;
    notifyListeners();
    final p = _prefs;
    if (p == null) return;
    if (value is bool) p.setBool('$_prefix$key', value);
    if (value is int) p.setInt('$_prefix$key', value);
    if (value is double) p.setDouble('$_prefix$key', value);
    if (value is String) p.setString('$_prefix$key', value);
    if (value == null) p.remove('$_prefix$key');
  }

  void toggle(String key, bool fallback) => set(key, !b(key, fallback));
}
