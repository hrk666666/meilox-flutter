import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meilox/playback/audio_engine.dart';

void main() {
  test('windows mpv named-pipe IPC plays, pauses and seeks a real stream',
      () async {
    if (Platform.environment['MEILOX_AUDIO_SMOKE'] != '1') return;
    final engine = AudioEngine.instance;
    final url = Platform.environment['MEILOX_AUDIO_URL'] ??
        'https://music.163.com/song/media/outer/url?id=1973665667.mp3';
    final ok = await engine.loadTrack(1973665667, url: url, autoplay: true);
    expect(ok, isTrue, reason: 'mpv pipe/IPC did not start');
    await Future<void>.delayed(const Duration(seconds: 4));
    // ignore: avoid_print
    print('SMOKE playing=${engine.playing.value} '
        'pos=${engine.position.value.inMilliseconds} '
        'dur=${engine.duration.value?.inMilliseconds}');
    expect(engine.position.value.inMilliseconds, greaterThan(800));

    await engine.pause();
    await Future<void>.delayed(const Duration(milliseconds: 700));
    final pausedAt = engine.position.value;
    await Future<void>.delayed(const Duration(milliseconds: 800));
    // ignore: avoid_print
    print('SMOKE pausedAt=${pausedAt.inMilliseconds} '
        'later=${engine.position.value.inMilliseconds} '
        'playing=${engine.playing.value}');
    expect(
      (engine.position.value - pausedAt).inMilliseconds.abs(),
      lessThan(500),
    );
    expect(engine.playing.value, isFalse);

    await engine.seek(const Duration(seconds: 20));
    await engine.play();
    await Future<void>.delayed(const Duration(milliseconds: 900));
    // ignore: avoid_print
    print('SMOKE seek pos=${engine.position.value.inMilliseconds}');
    expect(engine.position.value.inSeconds, greaterThanOrEqualTo(19));
    engine.dispose();
  });
}
