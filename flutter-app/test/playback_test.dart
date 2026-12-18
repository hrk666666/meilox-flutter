import 'package:cupertino_ui/cupertino_ui.dart' show Color;
import 'package:flutter_test/flutter_test.dart';
import 'package:meilox/domain/models.dart';
import 'package:meilox/state/playback_state.dart';

void main() {
  test('player starts empty and paused', () {
    expect(hasCurrentTrack, isFalse);
    expect(isPlaying.value, isFalse);
    expect(playHistory, isEmpty);
  });

  test('selecting a track loads it without auto-starting playback', () {
    const track = Track(
      title: 'T',
      artist: 'A',
      palette: Palette(Color(0xFF000000), Color(0xFF111111), Color(0xFF222222)),
      glyph: 'T',
      id: 42,
    );
    playTrack(track);
    expect(currentTrack.value.id, 42);
    expect(isPlaying.value, isFalse);
    expect(playHistory.length, 1);
    togglePlayback();
    expect(isPlaying.value, isTrue);
    togglePlayback();
  });
}
