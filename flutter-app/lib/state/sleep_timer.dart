import 'dart:async';
import 'package:flutter/foundation.dart';

/// One timer per player, independent of the lifetime of the sheet.
class SleepTimer extends ChangeNotifier {
  SleepTimer(this._pause, {Duration Function()? elapsed})
    : _elapsed = elapsed ?? _monotonicClock();

  static Duration Function() _monotonicClock() {
    final watch = Stopwatch()..start();
    return () => watch.elapsed;
  }

  static const endOfTrack = -1;
  final VoidCallback _pause;
  final Duration Function() _elapsed;
  Timer? _tick;
  Duration? _deadline;
  int? _option;
  int? get option => _option;
  int get seconds {
    final deadline = _deadline;
    if (deadline == null) return 0;
    final us = (deadline - _elapsed()).inMicroseconds;
    return us <= 0 ? 0 : (us + 999999) ~/ 1000000;
  }

  String get label {
    if (option == endOfTrack) return '本曲结束';
    final s = seconds;
    return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
  }

  void start(int minutes) {
    if (minutes <= 0 && minutes != endOfTrack) {
      throw ArgumentError.value(minutes);
    }
    _tick?.cancel();
    _option = minutes;
    _deadline = minutes == endOfTrack
        ? null
        : _elapsed() + Duration(minutes: minutes);
    if (_deadline != null) {
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (seconds == 0) {
          _finish();
        } else {
          notifyListeners();
        }
      });
    }
    notifyListeners();
  }

  bool onTrackTransition() {
    if (option != endOfTrack) return false;
    _finish();
    return true;
  }

  void _finish() {
    clear();
    _pause();
  }

  void clear() {
    _tick?.cancel();
    _tick = null;
    _option = null;
    _deadline = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }
}
