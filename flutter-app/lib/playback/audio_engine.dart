import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart' as ffi;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../api/music_repository.dart';
import '../domain/models.dart';

/// Real audio output for the port.
///
/// MeiloX plays through Android media3/ExoPlayer; the desktop port drives a
/// single resident `mpv` process over its JSON IPC socket (`--input-ipc-server`)
/// and polls `time-pos` so the position, progress bar and word-timed lyrics
/// follow actual audio instead of a simulated timer.
///
/// Windows builds ship `mpv.exe` next to `meilox.exe`; Linux uses the system
/// `mpv`. When no player is found playback is reported as unavailable instead
/// of pretending to play.
///
/// Windows transport note (verified empirically against mpv 0.42 on Windows):
/// mpv ignores piped-stdin commands and `--term-status-msg` only prints on a
/// real terminal, so the named-pipe JSON IPC is the only working channel. The
/// pipe is opened and read from a helper isolate; properties are pushed via
/// `observe_property` so no polling timer is needed.
class AudioEngine {
  AudioEngine._();
  static final AudioEngine instance = AudioEngine._();

  static const _androidChannel = MethodChannel('com.meilox.meilox/playback');
  bool _androidConnected = false;
  String? _androidToken;
  ValueChanged<bool>? onAndroidPlayState;

  static const _userAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';

  /// Current playback position in the loaded track, updated from mpv.
  final ValueNotifier<Duration> position = ValueNotifier(Duration.zero);

  /// Duration reported by mpv for the loaded file (null before load).
  final ValueNotifier<Duration?> duration = ValueNotifier(null);

  /// True when a real audio output process is alive and decoding.
  final ValueNotifier<bool> playing = ValueNotifier(false);

  Process? _mpv;
  Socket? _socket;
  String? _buffer = '';
  int _requestId = 0;
  final Map<int, Completer<dynamic>> _pending = {};
  Timer? _poll;
  String? _loadedUrl;
  int _trackId = 0;
  int _loadGeneration = 0;
  Future<void>? _startingFuture;

  // Windows IPC named pipe (driven through Win32 FFI because dart:io's File
  // cannot open `\\.\pipe\...` device paths on Windows).
  _WinPipe? _winPipe;
  Timer? _winReadTimer;

  bool get isAvailable => _androidConnected || _mpv != null;

  String? _findMpv() {
    final env = Platform.environment['MEILOX_MPV'];
    if (env != null && env.isNotEmpty && File(env).existsSync()) return env;
    if (Platform.isWindows) {
      final dir = File(Platform.resolvedExecutable).parent.path;
      for (final name in ['mpv.exe', 'mpv\\mpv.exe']) {
        final p = '$dir\\$name';
        if (File(p).existsSync()) return p;
      }
      // Source/dev runs: the executable lives under build\windows\...; the
      // bundled player sits in third_party\mpv\ next to the project root.
      var up = dir;
      for (var i = 0; i < 8; i++) {
        final p = '$up\\third_party\\mpv\\mpv.exe';
        if (File(p).existsSync()) return p;
        final parent = File(up).parent.path;
        if (parent == up) break;
        up = parent;
      }
      return null;
    }
    for (final p in ['/usr/bin/mpv', '/usr/local/bin/mpv', '/snap/bin/mpv']) {
      if (File(p).existsSync()) return p;
    }
    return null;
  }

  Future<void> ensureStarted() {
    if (isAvailable) return Future.value();
    if (_startingFuture != null) return _startingFuture!;
    _startingFuture = _start().whenComplete(() {
      _startingFuture = null;
    });
    return _startingFuture!;
  }

  Future<void> _start() async {
    if (Platform.isAndroid) {
      _androidChannel.setMethodCallHandler(_androidEvent);
      _androidConnected = await _androidCommand<bool>('connect') ?? false;
      return;
    }
    final exe = _findMpv();
    if (exe == null) return;
    if (Platform.isWindows) {
      await _startWindows(exe);
      return;
    }
    final id = DateTime.now().microsecondsSinceEpoch;
    final sock = '${Directory.systemTemp.path}/meilox-mpv-$id.sock';
    try {
      if (File(sock).existsSync()) {
        File(sock).deleteSync();
      }
      final proc = await Process.start(exe, [
        '--no-video',
        '--no-terminal',
        '--no-config',
        '--idle=yes',
        '--audio-display=no',
        '--keep-open=no',
        '--input-ipc-server=$sock',
        '--volume=100',
        '--user-agent=$_userAgent',
        '--referrer=https://music.163.com/',
        if (Platform.environment['MEILOX_MPV_AO'] case final ao?
            when ao.isNotEmpty)
          '--ao=$ao',
      ]);
      _mpv = proc;
      proc.stdout.drain<void>();
      proc.stderr.drain<void>();
      proc.exitCode.then((_) {
        if (identical(_mpv, proc)) {
          _mpv = null;
          playing.value = false;
          _poll?.cancel();
        }
      });
      // Wait for the IPC socket to appear (mpv creates it asynchronously).
      Socket? socket;
      for (var i = 0; i < 50 && socket == null; i++) {
        try {
          socket = await Socket.connect(
            InternetAddress(sock, type: InternetAddressType.unix),
            0,
          );
        } catch (_) {
          socket = null;
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      }
      if (socket == null) {
        proc.kill();
        _mpv = null;
        return;
      }
      _socket = socket;
      socket.listen(
        _onData,
        onDone: () {
          playing.value = false;
        },
        onError: (_) {
          playing.value = false;
        },
      );
      _poll = Timer.periodic(const Duration(milliseconds: 220), (_) => _tick());
    } catch (_) {
      _mpv = null;
    }
  }

  /// Windows: mpv is driven through its JSON IPC named pipe over Win32 FFI
  /// (piped stdin is ignored by mpv and the terminal status line does not
  /// exist without a TTY, so both previous channels were dead). The pipe is
  /// polled with `PeekNamedPipe` so reads never block the UI isolate.
  Future<void> _startWindows(String exe) async {
    final id = DateTime.now().microsecondsSinceEpoch;
    try {
      final pipeName = '\\\\.\\pipe\\meilox-mpv-$id';
      final proc = await Process.start(exe, [
        '--no-video',
        '--no-config',
        '--idle=yes',
        '--audio-display=no',
        '--keep-open=no',
        '--volume=100',
        '--user-agent=$_userAgent',
        '--referrer=https://music.163.com/',
        '--input-ipc-server=$pipeName',
        if (Platform.environment['MEILOX_MPV_AO'] case final ao?
            when ao.isNotEmpty)
          '--ao=$ao',
      ], runInShell: false);
      _mpv = proc;
      proc.stdout.drain<void>();
      proc.stderr.drain<void>();
      proc.exitCode.then((_) {
        if (identical(_mpv, proc)) {
          _handleWinClosed();
        }
      });
      _WinPipe? conn;
      for (var i = 0; i < 100 && conn == null; i++) {
        if (!identical(_mpv, proc)) break;
        conn = _WinPipe.tryOpen(pipeName);
        if (conn == null) {
          await Future<void>.delayed(const Duration(milliseconds: 60));
        }
      }
      if (conn == null) {
        if (identical(_mpv, proc)) proc.kill();
        if (identical(_mpv, proc)) _mpv = null;
        return;
      }
      _winPipe = conn;
      // Push the properties the UI follows; mpv sends `property-change`
      // events on every change, which are read by the poll timer below.
      conn.write(
        '${jsonEncode({
          'command': ['observe_property', 1, 'time-pos'],
        })}\n',
      );
      conn.write(
        '${jsonEncode({
          'command': ['observe_property', 2, 'pause'],
        })}\n',
      );
      conn.write(
        '${jsonEncode({
          'command': ['observe_property', 3, 'duration'],
        })}\n',
      );
      _winReadTimer?.cancel();
      _winReadTimer = Timer.periodic(
        const Duration(milliseconds: 8),
        (_) => _pollWindows(),
      );
    } catch (_) {
      _handleWinClosed();
    }
  }

  void _pollWindows() {
    final conn = _winPipe;
    if (conn == null) return;
    final lines = conn.pollLines();
    if (lines == null) {
      _handleWinClosed();
      return;
    }
    for (final line in lines) {
      if (line.isNotEmpty) _handleLine(line);
    }
  }

  void _handleWinClosed() {
    _winReadTimer?.cancel();
    _winReadTimer = null;
    _winPipe?.close();
    _winPipe = null;
    if (_mpv != null) {
      _mpv = null;
      playing.value = false;
    }
  }

  void _onData(List<int> data) {
    _buffer = (_buffer ?? '') + utf8.decode(data, allowMalformed: true);
    var idx = _buffer!.indexOf('\n');
    while (idx >= 0) {
      final line = _buffer!.substring(0, idx).trim();
      _buffer = _buffer!.substring(idx + 1);
      if (line.isNotEmpty) _handleLine(line);
      idx = _buffer!.indexOf('\n');
    }
  }

  void _handleLine(String line) {
    try {
      final msg = jsonDecode(line);
      if (msg is! Map) return;
      if (msg['event'] == 'property-change') {
        switch (msg['name']) {
          case 'time-pos':
            final v = msg['data'];
            if (v is num) {
              position.value = Duration(milliseconds: (v * 1000).round());
            }
            break;
          case 'pause':
            final v = msg['data'];
            if (v is bool) {
              final nowPlaying = !v && _loadedUrl != null;
              if (playing.value != nowPlaying) playing.value = nowPlaying;
            }
            break;
          case 'duration':
            final v = msg['data'];
            if (v is num && v > 0) {
              final d = Duration(milliseconds: (v * 1000).round());
              if (duration.value != d) duration.value = d;
            }
            break;
        }
        return;
      }
      if (msg['event'] == 'end-file') {
        final reason = msg['reason'];
        if (reason == 'eof' || reason == 'error') {
          _loadedUrl = null;
          _trackId = 0;
          playing.value = false;
          if (reason == 'eof' && _onEnd != null) _onEnd!();
        }
        return;
      }
      final rid = msg['request_id'];
      if (rid is int) {
        final c = _pending.remove(rid);
        if (c != null && !c.isCompleted) {
          c.complete(msg['data']);
        }
      }
    } catch (_) {}
  }

  /// Called when the loaded file reaches EOF so the queue can advance.
  VoidCallback? _onEnd;
  set onEnd(VoidCallback? cb) => _onEnd = cb;

  Future<dynamic> _command(List<Object?> args) async {
    if (Platform.isWindows) {
      final pipe = _winPipe;
      if (pipe == null) return null;
      final rid = ++_requestId;
      final c = Completer<dynamic>();
      _pending[rid] = c;
      final ok = pipe.write(
        '${jsonEncode({'command': args, 'request_id': rid})}\n',
      );
      if (!ok) {
        _pending.remove(rid);
        return null;
      }
      return c.future.timeout(
        const Duration(milliseconds: 1500),
        onTimeout: () {
          _pending.remove(rid);
          return null;
        },
      );
    }
    final sock = _socket;
    if (sock == null) return null;
    final rid = ++_requestId;
    final c = Completer<dynamic>();
    _pending[rid] = c;
    try {
      sock.write('${jsonEncode({'command': args, 'request_id': rid})}\n');
    } catch (_) {
      _pending.remove(rid);
      return null;
    }
    return c.future.timeout(
      const Duration(milliseconds: 1500),
      onTimeout: () {
        _pending.remove(rid);
        return null;
      },
    );
  }

  Future<void> _tick() async {
    if (_socket == null) return;
    final pos = await _command(['get_property', 'time-pos']);
    if (pos is num) {
      position.value = Duration(milliseconds: (pos * 1000).round());
    }
    final pause = await _command(['get_property', 'pause']);
    if (pause is bool) {
      final nowPlaying = !pause && _loadedUrl != null;
      if (playing.value != nowPlaying) playing.value = nowPlaying;
    }
    final dur = await _command(['get_property', 'duration']);
    if (dur is num) {
      final d = Duration(milliseconds: (dur * 1000).round());
      if (duration.value != d) duration.value = d;
    }
  }

  Future<T?> _androidCommand<T>(
    String method, [
    Map<String, Object?>? arguments,
  ]) async {
    try {
      return await _androidChannel.invokeMethod<T>(method, arguments);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<void> _androidEvent(MethodCall call) async {
    if (call.method == 'disconnected') {
      _androidConnected = false;
      _androidToken = null;
      _trackId = 0;
      playing.value = false;
      onAndroidPlayState?.call(false);
      return;
    }
    final token = _androidToken;
    if (token == null) return;
    if (call.method == 'state') {
      final info = call.arguments as Map;
      if (info['token'] != token) return;
      position.value = Duration(
        milliseconds: (info['position'] as num).toInt(),
      );
      final milliseconds = info['duration'];
      duration.value = milliseconds is num
          ? Duration(milliseconds: milliseconds.toInt())
          : null;
      final nowPlaying = info['playing'] == true;
      if (playing.value != nowPlaying) {
        playing.value = nowPlaying;
        onAndroidPlayState?.call(nowPlaying);
      }
    } else if (call.arguments == token && call.method == 'ended') {
      _onEnd?.call();
    } else if (call.arguments == token && call.method == 'failed') {
      _androidToken = null;
      _trackId = 0;
      playing.value = false;
      onAndroidPlayState?.call(false);
    }
  }

  /// Resolves the track's real stream URL and hands it to mpv.
  Future<bool> loadTrack(
    int trackId, {
    String? url,
    Track? metadata,
    bool autoplay = false,
  }) async {
    final generation = ++_loadGeneration;
    await ensureStarted();
    if (generation != _loadGeneration) return false;
    if (Platform.isAndroid && !_androidConnected) return false;
    if (!Platform.isAndroid && !Platform.isWindows && _socket == null) {
      return false;
    }
    if (Platform.isWindows && _winPipe == null) return false;
    String? target = url ?? metadata?.localUri;
    target ??= await _resolveUrl(trackId);
    if (generation != _loadGeneration || target == null || target.isEmpty) {
      return false;
    }
    if (Platform.isAndroid) {
      final token = generation.toString();
      _androidToken = token;
      _trackId = trackId;
      position.value = Duration.zero;
      duration.value = null;
      final loaded = await _androidCommand<bool>('load', {
        'url': target,
        'token': generation,
        'autoplay': autoplay,
        'title': metadata?.title,
        'artist': metadata?.artist,
        'album': metadata?.album,
        'artworkUrl': metadata?.artworkUrl,
      });
      if (generation != _loadGeneration) return false;
      if (loaded != true) {
        _androidToken = null;
        _trackId = 0;
        return false;
      }
      return true;
    }
    _trackId = trackId;
    _loadedUrl = target;
    position.value = Duration.zero;
    duration.value = null;
    final uri = Uri.tryParse(target);
    final filename = uri?.scheme == 'file' ? uri!.toFilePath() : target;
    await _command(['loadfile', filename, 'replace']);
    if (generation != _loadGeneration) return false;
    await _command(['set_property', 'pause', !autoplay]);
    if (autoplay) playing.value = true;
    return true;
  }

  Future<String?> _resolveUrl(int trackId) async {
    if (trackId <= 0) return null;
    try {
      return await MusicRepository().client.playerUrl(trackId);
    } catch (_) {
      return 'https://music.163.com/song/media/outer/url?id=$trackId.mp3';
    }
  }

  Future<void> play() async {
    _loadGeneration++;
    if (Platform.isAndroid) {
      await _androidCommand<void>('play');
      return;
    }
    if (_socket == null && _winPipe == null) return;
    await _command(['set_property', 'pause', false]);
    playing.value = true;
  }

  Future<void> pause() async {
    // Invalidate any stream resolution still in flight when a sleep timer fires.
    _loadGeneration++;
    if (Platform.isAndroid) {
      await _androidCommand<void>('pause');
      return;
    }
    if (_socket == null && _winPipe == null) return;
    await _command(['set_property', 'pause', true]);
    playing.value = false;
  }

  Future<void> seek(Duration target) async {
    position.value = target;
    if (Platform.isAndroid) {
      await _androidCommand<void>('seek', {
        'milliseconds': target.inMilliseconds,
      });
      return;
    }
    final secs = target.inMilliseconds / 1000.0;
    if (_socket == null && _winPipe == null) return;
    await _command(['seek', secs, 'absolute']);
  }

  /// Track id currently handed to mpv.
  int get loadedTrackId => _trackId;

  void dispose() {
    _loadGeneration++;
    if (Platform.isAndroid) {
      unawaited(_androidCommand<void>('pause'));
      _androidChannel.setMethodCallHandler(null);
      _androidConnected = false;
      _androidToken = null;
      _trackId = 0;
      playing.value = false;
      return;
    }
    _poll?.cancel();
    _socket?.destroy();
    _winReadTimer?.cancel();
    _winReadTimer = null;
    _winPipe?.close();
    _winPipe = null;
    _mpv?.kill();
    _mpv = null;
    _socket = null;
  }
}

/// Minimal Win32 named-pipe client for mpv's JSON IPC.
///
/// `dart:io`'s `File` rejects `\\.\pipe\...` device paths on Windows, so the
/// handle is opened with `CreateFileW`; available bytes are checked with
/// `PeekNamedPipe` before `ReadFile` so polling never blocks the UI isolate.
class _WinPipe {
  _WinPipe._(this._handle)
    : _readBuffer = ffi.calloc<Uint8>(65536),
      _available = ffi.calloc<Uint32>(),
      _readCount = ffi.calloc<Uint32>();

  final int _handle;
  final Pointer<Uint8> _readBuffer;
  final Pointer<Uint32> _available;
  final Pointer<Uint32> _readCount;
  final List<int> _pending = <int>[];
  bool _closed = false;

  static final DynamicLibrary _kernel32 = DynamicLibrary.open('kernel32.dll');

  static final _CreateFileWDart _createFileW = _kernel32
      .lookupFunction<
        IntPtr Function(
          Pointer<ffi.Utf16>,
          Uint32,
          Uint32,
          Pointer<Void>,
          Uint32,
          Uint32,
          IntPtr,
        ),
        int Function(Pointer<ffi.Utf16>, int, int, Pointer<Void>, int, int, int)
      >('CreateFileW');

  static final _WriteFileDart _writeFile = _kernel32
      .lookupFunction<
        Int32 Function(
          IntPtr,
          Pointer<Uint8>,
          Uint32,
          Pointer<Uint32>,
          Pointer<Void>,
        ),
        int Function(int, Pointer<Uint8>, int, Pointer<Uint32>, Pointer<Void>)
      >('WriteFile');

  static final _ReadFileDart _readFile = _kernel32
      .lookupFunction<
        Int32 Function(
          IntPtr,
          Pointer<Uint8>,
          Uint32,
          Pointer<Uint32>,
          Pointer<Void>,
        ),
        int Function(int, Pointer<Uint8>, int, Pointer<Uint32>, Pointer<Void>)
      >('ReadFile');

  static final _PeekNamedPipeDart _peekNamedPipe = _kernel32
      .lookupFunction<
        Int32 Function(
          IntPtr,
          Pointer<Uint8>,
          Uint32,
          Pointer<Uint32>,
          Pointer<Uint32>,
          Pointer<Uint32>,
        ),
        int Function(
          int,
          Pointer<Uint8>,
          int,
          Pointer<Uint32>,
          Pointer<Uint32>,
          Pointer<Uint32>,
        )
      >('PeekNamedPipe');

  static final _CloseHandleDart _closeHandle = _kernel32
      .lookupFunction<Int32 Function(IntPtr), int Function(int)>('CloseHandle');

  static _WinPipe? tryOpen(String path) {
    final p = path.toNativeUtf16(allocator: ffi.calloc);
    try {
      final h = _createFileW(
        p,
        0xC0000000, // GENERIC_READ | GENERIC_WRITE
        0,
        nullptr,
        3, // OPEN_EXISTING
        0,
        0,
      );
      if (h == -1 || h == 0) return null;
      return _WinPipe._(h);
    } finally {
      ffi.calloc.free(p);
    }
  }

  bool write(String line) {
    if (_closed) return false;
    final bytes = utf8.encode(line);
    final buffer = ffi.calloc<Uint8>(bytes.length);
    final written = ffi.calloc<Uint32>();
    try {
      buffer.asTypedList(bytes.length).setAll(0, bytes);
      final ok = _writeFile(_handle, buffer, bytes.length, written, nullptr);
      return ok != 0 && written.value == bytes.length;
    } finally {
      ffi.calloc.free(buffer);
      ffi.calloc.free(written);
    }
  }

  /// Returns complete lines, an empty list when idle, or null when the pipe
  /// has closed.
  List<String>? pollLines() {
    if (_closed) return null;
    final peekOk = _peekNamedPipe(
      _handle,
      nullptr,
      0,
      nullptr,
      _available,
      nullptr,
    );
    if (peekOk == 0) return null;
    var available = _available.value;
    while (available > 0) {
      final want = available > 65536 ? 65536 : available;
      final readOk = _readFile(_handle, _readBuffer, want, _readCount, nullptr);
      if (readOk == 0) return null;
      final n = _readCount.value;
      if (n == 0) break;
      _pending.addAll(_readBuffer.asTypedList(n));
      available -= n;
    }
    if (_pending.isEmpty) return const [];
    final lines = <String>[];
    var start = 0;
    for (var i = 0; i < _pending.length; i++) {
      if (_pending[i] == 0x0A) {
        lines.add(
          utf8.decode(_pending.sublist(start, i), allowMalformed: true).trim(),
        );
        start = i + 1;
      }
    }
    if (start > 0) _pending.removeRange(0, start);
    return lines;
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _closeHandle(_handle);
    ffi.calloc.free(_readBuffer);
    ffi.calloc.free(_available);
    ffi.calloc.free(_readCount);
  }
}

typedef _CreateFileWDart = int Function(
  Pointer<ffi.Utf16>,
  int,
  int,
  Pointer<Void>,
  int,
  int,
  int,
);
typedef _WriteFileDart = int Function(
  int,
  Pointer<Uint8>,
  int,
  Pointer<Uint32>,
  Pointer<Void>,
);
typedef _ReadFileDart = int Function(
  int,
  Pointer<Uint8>,
  int,
  Pointer<Uint32>,
  Pointer<Void>,
);
typedef _PeekNamedPipeDart = int Function(
  int,
  Pointer<Uint8>,
  int,
  Pointer<Uint32>,
  Pointer<Uint32>,
  Pointer<Uint32>,
);
typedef _CloseHandleDart = int Function(int);
