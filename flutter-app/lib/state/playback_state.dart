import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Color;

import '../domain/models.dart';
import '../playback/audio_engine.dart';
import 'settings_store.dart';
import 'sleep_timer.dart';

/// The palette used while no track is loaded.
const _emptyPalette = Palette(
  Color(0xFFE5E5EA),
  Color(0xFFD1D1D6),
  Color(0xFF8E8E93),
);

/// The placeholder shown before the user picks a song themselves.
///
/// The port never seeds the player with sample or previously played songs:
/// the player stays empty until the user selects something.
const emptyTrack = Track(
  title: '',
  artist: '',
  palette: _emptyPalette,
  glyph: '',
);

/// The track currently loaded in the player and the in-memory play history.
final ValueNotifier<Track> currentTrack = ValueNotifier<Track>(emptyTrack);

/// Whether a track has been selected by the user.
bool get hasCurrentTrack {
  final t = currentTrack.value;
  return t.id != 0 || t.title.isNotEmpty;
}

/// The id of the playlist / album / artist currently open.
final ValueNotifier<int> currentContentId = ValueNotifier<int>(3778678);

/// The last search query typed by the user.

/// Whether the player is currently playing.
final ValueNotifier<bool> isPlaying = ValueNotifier<bool>(false);

/// Playback repeat/shuffle mode, matching upstream `PlayMode` /
/// `MusicService.switchPlayMode()` (`PlayerConnection.kt:420-422`).
///
/// Upstream `switchPlayMode()` (with default `LoopPlaybackKey = true`) cycles:
///   REPEAT_MODE_ALL (repeat) -> SHUFFLE_MODE_ALL (shuffle) ->
///   REPEAT_MODE_ONE (repeat.1) -> REPEAT_MODE_ALL ...
/// See `MusicService.kt:1620-1636` (switchPlayMode) and
/// `PlayerActionToolbar.kt:254-258` (icon mapping repeat/repeat.1/shuffle).
enum PlayMode { repeatAll, repeatOne, shuffle }

/// Single source of truth for the play-mode button (mini player + full player).
/// Initial value mirrors upstream default `LoopPlaybackKey = true` ->
/// `REPEAT_MODE_ALL`.
final ValueNotifier<PlayMode> playMode = ValueNotifier<PlayMode>(PlayMode.repeatAll);

/// Derived views kept in sync by [setPlayMode] / [cyclePlayMode] so legacy
/// callers (mini player toggles, shuffle-aware [nextTrack]) keep working.
final ValueNotifier<bool> shuffleEnabled = ValueNotifier<bool>(false);
final ValueNotifier<bool> repeatEnabled = ValueNotifier<bool>(false);

const String _playModeKey = 'player.playMode';

/// Applies a play mode everywhere (play-mode button + derived legacy flags)
/// and persists it, mirroring upstream `LoopPlaybackKey`.
void setPlayMode(PlayMode mode) {
  playMode.value = mode;
  shuffleEnabled.value = mode == PlayMode.shuffle;
  repeatEnabled.value = mode == PlayMode.repeatAll || mode == PlayMode.repeatOne;
  SettingsStore.I.set(_playModeKey, mode.name);
}

/// Restores the persisted play mode at startup.
void restorePlayMode() {
  final raw = SettingsStore.I.s(_playModeKey, '');
  for (final mode in PlayMode.values) {
    if (mode.name == raw) {
      playMode.value = mode;
      shuffleEnabled.value = mode == PlayMode.shuffle;
      repeatEnabled.value =
          mode == PlayMode.repeatAll || mode == PlayMode.repeatOne;
      return;
    }
  }
}

/// Advances to the next play mode in upstream order: repeat -> shuffle -> repeat.1 -> repeat.
void cyclePlayMode() {
  final next = switch (playMode.value) {
    PlayMode.shuffle => PlayMode.repeatOne,
    PlayMode.repeatOne => PlayMode.repeatAll,
    PlayMode.repeatAll => PlayMode.shuffle,
  };
  setPlayMode(next);
}

/// Tracks played in this session, newest first.
final List<Track> playHistory = <Track>[];

/// Loads [track] into the player.
///
/// When [autoplay] is true (song rows, play-all, queue taps) playback starts
/// immediately; otherwise the previous playing state is preserved. Automation
/// seeding uses the default `false` so screenshots stay paused.
ValueNotifier<Track> playTrack(Track track, {bool autoplay = false}) {
  _ensureEngineHook();
  final request = ++_playRequest;
  final wasPlaying = isPlaying.value;
  final stopOnChange = track.identity != currentTrack.value.identity &&
      sleepTimer.onTrackTransition();
  final shouldPlay = !stopOnChange && (autoplay || wasPlaying);
  final engine = AudioEngine.instance;
  currentTrack.value = track;
  isPlaying.value = false;
  recordHistory(track);
  persistQueueSnapshot();
  if (shouldPlay && track.id != 0) {
    isPlaying.value = true;
    if (engine.loadedTrackId == track.id && autoplay) {
      engine.play();
    } else {
      engine.loadTrack(track.id, metadata: track, autoplay: true).then((ok) {
        if (!ok && request == _playRequest) {
          isPlaying.value = false;
          debugPrint('[audio] 无法加载歌曲音频: ${track.title}');
        }
      });
    }
  } else if (engine.loadedTrackId != track.id) {
    engine.pause();
  }
  return currentTrack;
}

/// Removes one entry from the session queue and persists the snapshot.
void removeHistoryAt(int index) {
  if (index < 0 || index >= playHistory.length) return;
  playHistory.removeAt(index);
  persistQueueSnapshot();
}

/// Clears the session queue and persists the empty snapshot.
void clearHistory() {
  playHistory.clear();
  persistQueueSnapshot();
}

/// Reorders the session queue (the original queue drag-sort) and persists.
void reorderHistory(int oldIndex, int newIndex) {
  if (oldIndex < 0 || oldIndex >= playHistory.length) return;
  final t = playHistory.removeAt(oldIndex);
  playHistory.insert(newIndex.clamp(0, playHistory.length), t);
  persistQueueSnapshot();
}

void recordHistory(Track track) {
  playHistory.removeWhere(
    (t) => t.identity == track.identity && t.title == track.title,
  );
  playHistory.insert(0, track);
}

/// Tracks queued to play next ("下一首播放") and the normal queue.
final List<Track> playNextQueue = <Track>[];
final List<Track> playbackQueue = <Track>[];

/// Starts a collection at the selected track. Subsequent entries are queued
/// in display order, with the selected track excluded from upcoming playback.
void playCollection(List<Track> tracks, Track selected) {
  final index = tracks.indexWhere((track) => track.identity == selected.identity);
  playbackQueue
    ..clear()
    ..addAll(index < 0 ? tracks : tracks.skip(index + 1));
  playNextQueue.clear();
  playTrack(selected, autoplay: true);
}

/// Version of the persisted queue snapshot format.
const int queueSnapshotVersion = 1;
const String _queueSnapshotKey = 'player.queueSnapshot';

int _playRequest = 0;
final sleepTimer = SleepTimer(() {
  _playRequest++;
  isPlaying.value = false;
  AudioEngine.instance.pause();
});

bool _engineHooked = false;
void _ensureEngineHook() {
  if (_engineHooked) return;
  _engineHooked = true;
  AudioEngine.instance.onEnd = _onTrackEnded;
  AudioEngine.instance.onAndroidPlayState = (playing) {
    isPlaying.value = playing;
  };
}

/// EOF handler: single-track repeat replays the loaded track instead of
/// advancing to the next queue item.
void _onTrackEnded() {
  if (sleepTimer.onTrackTransition()) return;
  if (playMode.value == PlayMode.repeatOne ||
      (playNextQueue.isEmpty && playbackQueue.isEmpty && playHistory.length <= 1)) {
    final t = currentTrack.value;
    if (t.id == 0) return;
    isPlaying.value = true;
    final request = ++_playRequest;
    AudioEngine.instance.loadTrack(t.id, metadata: t, autoplay: true).then((ok) {
      if (!ok && request == _playRequest) isPlaying.value = false;
    });
    return;
  }
  nextTrack();
}

void playNext(Track track) {
  playNextQueue.removeWhere(
    (t) => t.identity == track.identity && t.title == track.title,
  );
  playNextQueue.insert(0, track);
  persistQueueSnapshot();
}

void addToQueue(Track track) {
  playbackQueue.add(track);
  persistQueueSnapshot();
}

Map<String, Object?> _trackToJson(Track t) => {
  'ref': {
    'provider': t.identity.providerId,
    'instance': t.identity.instanceId,
    'account': t.identity.accountId,
    'sourceId': t.identity.sourceId,
  },
  'id': t.id,
  'title': t.title,
  'artist': t.artist,
  'album': t.album,
  'albumId': t.albumId,
  'artistId': t.artistId,
  'artworkUrl': t.artworkUrl,
  'localUri': t.localUri,
  'durationMs': t.duration.inMilliseconds,
  'palette': [t.palette.a.toARGB32(), t.palette.b.toARGB32()],
};

Track? _trackFromJson(Object? raw) {
  if (raw is! Map) return null;
  final refMap = raw['ref'];
  final palette = raw['palette'];
  if (refMap is! Map || palette is! List || palette.length < 2) return null;
  return Track(
    id: (raw['id'] as num?)?.toInt() ?? 0,
    title: (raw['title'] ?? '').toString(),
    artist: (raw['artist'] ?? '').toString(),
    album: (raw['album'] ?? '').toString(),
    albumId: (raw['albumId'] as num?)?.toInt() ?? 0,
    artistId: (raw['artistId'] as num?)?.toInt() ?? 0,
    palette: Palette(
      Color((palette[0] as num?)?.toInt() ?? 0xFF888888),
      Color((palette[1] as num?)?.toInt() ?? 0xFF666666),
    ),
    glyph: '',
    artworkUrl: raw['artworkUrl'] as String?,
    localUri: raw['localUri'] as String?,
    duration: Duration(milliseconds: (raw['durationMs'] as num?)?.toInt() ?? 0),
    ref: MediaRef(
      providerId: (refMap['provider'] ?? 'netease').toString(),
      instanceId: (refMap['instance'] ?? 'default').toString(),
      accountId: (refMap['account'] ?? '').toString(),
      sourceId: (refMap['sourceId'] ?? '0').toString(),
    ),
  );
}

/// Persists both queues as a versioned snapshot keyed by opaque provider ids.
void persistQueueSnapshot() {
  SettingsStore.I.set(
    _queueSnapshotKey,
    jsonEncode({
      'version': queueSnapshotVersion,
      'playNext': playNextQueue.map(_trackToJson).toList(),
      'queue': playbackQueue.map(_trackToJson).toList(),
      'history': playHistory.map(_trackToJson).toList(),
    }),
  );
}

/// Restores the queues saved by [persistQueueSnapshot]; unknown versions are
/// ignored and old snapshots are dropped.
void restoreQueueSnapshot() {
  final raw = SettingsStore.I.s(_queueSnapshotKey, '');
  if (raw.isEmpty) return;
  try {
    final data = jsonDecode(raw);
    if (data is! Map || data['version'] != queueSnapshotVersion) {
      SettingsStore.I.set(_queueSnapshotKey, null);
      return;
    }
    playNextQueue
      ..clear()
      ..addAll(
        ((data['playNext'] as List?) ?? const [])
            .map(_trackFromJson)
            .whereType<Track>(),
      );
    playbackQueue
      ..clear()
      ..addAll(
        ((data['queue'] as List?) ?? const [])
            .map(_trackFromJson)
            .whereType<Track>(),
      );
    playHistory
      ..clear()
      ..addAll(
        ((data['history'] as List?) ?? const [])
            .map(_trackFromJson)
            .whereType<Track>(),
      );
  } catch (_) {
    SettingsStore.I.set(_queueSnapshotKey, null);
  }
}

void togglePlayback() {
  final request = ++_playRequest;
  final engine = AudioEngine.instance;
  if (isPlaying.value) {
    isPlaying.value = false;
    engine.pause();
    return;
  }
  _ensureEngineHook();
  final t = currentTrack.value;
  if (t.id == 0) return;
  isPlaying.value = true;
  if (engine.loadedTrackId != t.id) {
    engine.loadTrack(t.id, metadata: t, autoplay: true).then((ok) {
      if (!ok && request == _playRequest) {
        isPlaying.value = false;
        debugPrint('[audio] 无法加载歌曲音频: ${t.title}');
      }
    });
  } else {
    engine.play();
  }
}

void nextTrack() {
  final upcoming = playNextQueue.isNotEmpty ? playNextQueue : playbackQueue;
  if (upcoming.isNotEmpty) {
    final t = upcoming.removeAt(0);
    playTrack(t);
    return;
  }
  final list = playHistory;
  if (list.isNotEmpty) {
    final current = currentTrack.value;
    final i = list.indexWhere(
      (t) => t.identity == current.identity && t.title == current.title,
    );
    if (list.length == 1 && i == 0) return;
    if (shuffleEnabled.value) {
      final count = list.length - (i >= 0 ? 1 : 0);
      final pick = DateTime.now().microsecondsSinceEpoch % count;
      playTrack(list[i >= 0 && pick >= i ? pick + 1 : pick]);
    } else {
      // Rotate the traversed prefix so promoting the selected song does
      // not bounce forever between the first two entries.
      if (i >= 0) {
        final prefix = list.sublist(0, i + 1);
        list.removeRange(0, i + 1);
        list.addAll(prefix);
      }
      playTrack(list.first);
    }
  }
}

void previousTrack() {
  final list = playHistory;
  if (list.isNotEmpty) {
    final current = currentTrack.value;
    final i = list.indexWhere(
      (t) => t.identity == current.identity && t.title == current.title,
    );
    if (list.length == 1 && i == 0) return;
    playTrack(list[i <= 0 ? list.length - 1 : i - 1]);
  }
}
