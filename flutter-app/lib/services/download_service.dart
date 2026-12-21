import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../api/music_repository.dart';
import '../domain/models.dart';
import '../state/settings_store.dart';

/// State of one queued song download.
enum DownloadStatus { queued, downloading, paused, done, failed }

/// One download record. Mirrors the original `SongDownloadInfo` + the task
/// rows `DownloadManagePage` shows (title / artist / progress / failure).
class DownloadTask {
  const DownloadTask({
    required this.id,
    required this.songId,
    required this.title,
    required this.artist,
    required this.album,
    required this.quality,
    required this.playlistTitle,
    this.cover,
    this.status = DownloadStatus.queued,
    this.progress = 0,
    this.path,
    this.error,
  });

  final String id;
  final int songId;
  final String title;
  final String artist;
  final String album;
  final String? cover;
  final String quality;
  final String playlistTitle;
  final DownloadStatus status;
  final double progress;
  final String? path;
  final String? error;

  DownloadTask copyWith({
    DownloadStatus? status,
    double? progress,
    String? path,
    String? error,
  }) {
    return DownloadTask(
      id: id,
      songId: songId,
      title: title,
      artist: artist,
      album: album,
      cover: cover,
      quality: quality,
      playlistTitle: playlistTitle,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      path: path ?? this.path,
      error: error ?? this.error,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'songId': songId,
        'title': title,
        'artist': artist,
        'album': album,
        'cover': cover,
        'quality': quality,
        'playlistTitle': playlistTitle,
        'status': status.name,
        'progress': progress,
        'path': path,
        'error': error,
      };

  static DownloadTask fromJson(Map<String, dynamic> json) {
    final statusName = json['status'] as String? ?? 'queued';
    return DownloadTask(
      id: json['id'] as String? ?? '',
      songId: (json['songId'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? '',
      artist: json['artist'] as String? ?? '',
      album: json['album'] as String? ?? '',
      cover: json['cover'] as String?,
      quality: json['quality'] as String? ?? '标准',
      playlistTitle: json['playlistTitle'] as String? ?? '',
      status: DownloadStatus.values.firstWhere(
        (s) => s.name == statusName,
        orElse: () => DownloadStatus.queued,
      ),
      progress: (json['progress'] as num?)?.toDouble() ?? 0,
      path: json['path'] as String?,
      error: json['error'] as String?,
    );
  }
}

/// The download queue.
///
/// The original enqueues `SongDownloadInfo`s into `DownloadManager` and shows
/// `detail_download_queued`; this port keeps the same contract (enqueue with a
/// chosen quality, sequential download to the configured folder, persisted
/// task list) using the same song-url endpoint playback already uses.
class DownloadService {
  DownloadService._();
  static final DownloadService I = DownloadService._();

  static const _key = 'download.tasks';

  final ValueNotifier<List<DownloadTask>> tasks =
      ValueNotifier<List<DownloadTask>>(const []);
  bool _pumping = false;
  bool _restored = false;

  /// Loads persisted tasks. Anything left `downloading` by a crash resumes as
  /// queued so the queue never stalls on a dead task.
  void restore() {
    if (_restored) return;
    _restored = true;
    final raw = SettingsStore.I.s(_key, '');
    if (raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      final loaded = <DownloadTask>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        final task = DownloadTask.fromJson(item.cast<String, dynamic>());
        if (task.id.isEmpty) continue;
        loaded.add(
          task.status == DownloadStatus.downloading
              ? task.copyWith(status: DownloadStatus.queued, progress: 0)
              : task,
        );
      }
      tasks.value = loaded;
      _pump();
    } catch (_) {}
  }

  void _persist() {
    SettingsStore.I.set(
      _key,
      jsonEncode(tasks.value.map((t) => t.toJson()).toList()),
    );
  }

  /// `MusicQuality.text` bitrates. The endpoint clamps to what the account
  /// may play, so unknown labels fall back to the lossless request.
  static int brForQuality(String quality) {
    switch (quality) {
      case '标准':
        return 128000;
      case '高品质':
      case '极高':
        return 320000;
      case 'Hi-Res':
      case '超清母带':
        return 1999000;
      default:
        return 999000;
    }
  }

  /// The configured folder, falling back to the user's Music folder when the
  /// stored Android path does not exist on this host.
  Future<Directory> resolveDirectory() async {
    final stored = SettingsStore.I.s('download.path', '');
    final candidates = <String>[
      if (stored.isNotEmpty) stored,
      '${_home()}${Platform.pathSeparator}Music${Platform.pathSeparator}Mei',
    ];
    for (final candidate in candidates) {
      try {
        final dir = Directory(candidate);
        await dir.create(recursive: true);
        return dir;
      } catch (_) {}
    }
    final fallback = Directory.systemTemp.createTempSync('meilox_downloads');
    return fallback;
  }

  static String _home() =>
      Platform.environment['USERPROFILE'] ??
      Platform.environment['HOME'] ??
      Directory.systemTemp.path;

  static String _safe(String value) =>
      value.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();

  /// Queues [tracks] and returns how many were actually added (already
  /// queued / finished songs are skipped, like the original's de-duplication
  /// by track ref).
  Future<int> enqueue(
    List<Track> tracks, {
    required String quality,
    required String playlistTitle,
  }) async {
    restore();
    final pending = tasks.value
        .where((t) => t.status != DownloadStatus.failed)
        .map((t) => t.songId)
        .toSet();
    final fresh = <DownloadTask>[];
    for (final track in tracks) {
      if (track.id <= 0 || !pending.add(track.id)) continue;
      fresh.add(
        DownloadTask(
          id: '${track.id}-${DateTime.now().microsecondsSinceEpoch}',
          songId: track.id,
          title: track.title,
          artist: track.artist,
          album: track.album,
          cover: track.artworkUrl,
          quality: quality,
          playlistTitle: playlistTitle,
        ),
      );
    }
    if (fresh.isEmpty) return 0;
    tasks.value = [...tasks.value, ...fresh];
    _persist();
    _pump();
    return fresh.length;
  }

  void _update(String id, {DownloadStatus? status, double? progress, String? path, String? error}) {
    final next = <DownloadTask>[];
    for (final task in tasks.value) {
      next.add(
        task.id == id
            ? task.copyWith(
                status: status,
                progress: progress,
                path: path,
                error: error,
              )
            : task,
      );
    }
    tasks.value = next;
    _persist();
  }

  Future<void> _pump() async {
    if (_pumping) return;
    _pumping = true;
    try {
      while (true) {
        DownloadTask? next;
        for (final task in tasks.value) {
          if (task.status == DownloadStatus.queued) {
            next = task;
            break;
          }
        }
        if (next == null) break;
        await _run(next);
      }
    } finally {
      _pumping = false;
    }
  }

  Future<void> _run(DownloadTask task) async {
    _update(task.id, status: DownloadStatus.downloading, progress: 0);
    HttpClient? client;
    IOSink? sink;
    try {
      final url = await MusicRepository()
          .client
          .playerUrl(task.songId, br: brForQuality(task.quality));
      if (url == null || url.isEmpty) {
        throw StateError('无法获取下载地址（可能需要登录或该歌曲无版权）');
      }
      final dir = await resolveDirectory();
      client = HttpClient();
      final request = await client.getUrl(Uri.parse(url));
      final response = await request.close();
      if (response.statusCode != 200) {
        throw StateError('HTTP ${response.statusCode}');
      }
      final mime = response.headers.contentType?.mimeType ?? '';
      final ext = mime.contains('flac') ? '.flac' : '.mp3';
      final name = '${_safe(task.title)} - ${_safe(task.artist)}$ext';
      final file = File('${dir.path}${Platform.pathSeparator}$name');
      sink = file.openWrite();
      final total = response.contentLength;
      var received = 0;
      await for (final chunk in response) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) {
          _update(task.id, progress: (received / total).clamp(0.0, 0.99));
        }
      }
      await sink.flush();
      await sink.close();
      sink = null;
      _update(
        task.id,
        status: DownloadStatus.done,
        progress: 1,
        path: file.path,
      );
    } catch (e) {
      if (sink != null) {
        try {
          await sink.close();
        } catch (_) {}
      }
      _update(task.id, status: DownloadStatus.failed, error: '$e');
    } finally {
      client?.close(force: true);
    }
  }

  /// Removes finished and failed records from the list. Files on disk are
  /// kept; the record is what this clears.
  int clearFinished() {
    final before = tasks.value.length;
    tasks.value = tasks.value
        .where((t) =>
            t.status != DownloadStatus.done && t.status != DownloadStatus.failed)
        .toList();
    _persist();
    return before - tasks.value.length;
  }

  /// Retries one failed task.
  void retry(String id) {
    _update(id, status: DownloadStatus.queued, progress: 0);
    _pump();
  }

  /// Drops one record (and its file when it had finished downloading).
  Future<void> remove(String id, {bool deleteFile = false}) async {
    DownloadTask? target;
    for (final task in tasks.value) {
      if (task.id == id) target = task;
    }
    if (target == null) return;
    tasks.value = tasks.value.where((t) => t.id != id).toList();
    _persist();
    final path = target.path;
    if (deleteFile && path != null && path.isNotEmpty) {
      try {
        final file = File(path);
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
  }
}
