import 'package:flutter_test/flutter_test.dart';
import 'package:meilox/domain/models.dart';
import 'package:meilox/state/playback_state.dart';
import 'package:meilox/state/sleep_timer.dart';

Track song(int id) => Track(
  id: id,
  title: 'Song $id',
  artist: 'Artist',
  palette: emptyTrack.palette,
  glyph: '',
);

void main() {
  setUp(() {
    playHistory.clear();
    playNextQueue.clear();
    playbackQueue.clear();
    currentTrack.value = emptyTrack;
    isPlaying.value = false;
    setPlayMode(PlayMode.repeatAll);
  });
  tearDown(() => sleepTimer.clear());

  test(
    'priority tracks precede FIFO and snapshot contains consumed history',
    () {
      playTrack(song(1));
      addToQueue(song(2));
      addToQueue(song(3));
      playNext(song(4));
      playNext(song(4));
      nextTrack();
      expect(currentTrack.value.id, 4);
      expect(playNextQueue, isEmpty);
      nextTrack();
      expect(currentTrack.value.id, 2);
      playHistory.clear();
      playbackQueue.clear();
      restoreQueueSnapshot();
      expect(playbackQueue.map((t) => t.id), [3]);
      expect(playHistory.map((t) => t.id), [2, 4, 1]);
      nextTrack();
      expect(currentTrack.value.id, 3);
      expect(isPlaying.value, isFalse);
    },
  );

  test('repeat all traverses three tracks before wrapping', () {
    for (final id in [3, 2, 1]) {
      playTrack(song(id));
    }
    for (final id in [2, 3, 1]) {
      nextTrack();
      expect(currentTrack.value.id, id);
    }
    previousTrack();
    expect(currentTrack.value.id, 3);
  });

  test(
    'switching tracks consumes end-of-track timer even when autoplay was requested',
    () {
      playTrack(song(1));
      sleepTimer.start(SleepTimer.endOfTrack);
      playTrack(song(2), autoplay: true);
      expect(currentTrack.value.id, 2);
      expect(isPlaying.value, isFalse);
      expect(sleepTimer.option, isNull);
    },
  );

  test('a countdown persists across queue changes', () {
    playTrack(song(1));
    sleepTimer.start(15);
    addToQueue(song(2));
    nextTrack();
    expect(sleepTimer.option, 15);
    expect(currentTrack.value.id, 2);
  });
}
