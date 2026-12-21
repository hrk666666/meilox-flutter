part of '../library_extra_pages.dart';

class CloudMusicPage extends StatefulWidget {
  const CloudMusicPage({super.key});

  @override
  State<CloudMusicPage> createState() => _CloudMusicPageState();
}

class _CloudMusicPageState extends State<CloudMusicPage> {
  final _songs = <Track>[];
  final _removing = <int>{};
  String _account = '';
  String _cookie = '';
  int _generation = 0;
  int _offset = 0;
  int? _used;
  int? _quota;
  bool _loading = false;
  bool _failed = false;
  bool _hasMore = false;
  bool _uploading = false;
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _s.addListener(_accountChanged);
    _accountChanged();
  }

  @override
  void dispose() {
    _s.removeListener(_accountChanged);
    super.dispose();
  }

  void _accountChanged() {
    final cookie = _s.s('account.cookie', '');
    final account = _s.s('account.accountId', '');
    if (cookie == _cookie && account == _account) return;
    _cookie = cookie;
    _account = account;
    _songs.clear();
    _removing.clear();
    _used = null;
    _quota = null;
    _load(reset: true);
  }

  Future<void> _load({required bool reset}) async {
    if (!reset && (_loading || !_hasMore)) return;
    final generation = ++_generation;
    final offset = reset ? 0 : _offset;
    setState(() {
      _loading = _cookie.isNotEmpty;
      _failed = false;
    });
    if (!_loading) return;

    try {
      final page = await BundledNeteaseSource.feature('cloud', 'cloudSongs', {
        'offset': offset,
        'limit': 50,
      });
      if (!mounted || generation != _generation) return;
      if (page is! Map || page['songs'] is! List) throw const FormatException();
      final rows = (page['songs'] as List).whereType<Map>();
      final tracks = <Track>[];
      for (final row in rows) {
        final id = int.tryParse(row['id'].toString());
        if (id == null || id <= 0) continue;
        tracks.add(
          Track(
            id: id,
            title: row['name']?.toString() ?? '',
            artist: row['artist']?.toString() ?? '',
            album: row['album']?.toString() ?? '',
            artworkUrl: row['coverUrl'] as String?,
            palette: const Palette(Color(0xFF687A90), Color(0xFF9BB1C6)),
            glyph: '',
            duration: Duration(
              milliseconds: (row['durationMs'] as num?)?.toInt() ?? 0,
            ),
            ref: MediaRef(accountId: _account, sourceId: id.toString()),
          ),
        );
      }
      setState(() {
        if (reset) _songs.clear();
        final ids = _songs.map((song) => song.id).toSet();
        _songs.addAll(tracks.where((track) => ids.add(track.id)));
        _offset = (page['nextOffset'] as num?)?.toInt() ?? offset + rows.length;
        _used = (page['usedSize'] as num?)?.toInt();
        _quota = (page['maxSize'] as num?)?.toInt();
        _hasMore = page['hasMore'] == true && _offset > offset;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  Future<void> _upload() async {
    final cookie = _cookie;
    bool active() => mounted && cookie == _cookie;
    setState(() {
      _uploading = true;
      _progress = 0;
    });
    try {
      final added = await CloudMusicUpload.selectAndUpload(
        isActive: active,
        onProgress: (value) {
          if (active() && (value == 1 || value - _progress >= .01)) {
            setState(() => _progress = value);
          }
        },
      );
      if (mounted && added && cookie == _cookie) {
        GlassToast.show(context, message: '上传完成');
        await _load(reset: true);
      }
    } catch (_) {
      if (mounted && cookie == _cookie) {
        GlassToast.show(context, message: '上传失败');
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _delete(Track song) async {
    final cookie = _cookie;
    final confirmed = await showConfirmDialog(
      context,
      title: '删除云盘歌曲',
      message: song.title,
      confirm: '删除',
      destructive: true,
    );
    if (!mounted ||
        !confirmed ||
        cookie != _cookie ||
        _removing.contains(song.id)) {
      return;
    }
    setState(() => _removing.add(song.id));
    try {
      await BundledNeteaseSource.feature('cloud', 'deleteCloudSong', {
        'id': song.id,
      });
      if (!mounted || cookie != _cookie) return;
      setState(() => _songs.removeWhere((track) => track.id == song.id));
      await _load(reset: true);
    } catch (_) {
      if (mounted && cookie == _cookie) {
        GlassToast.show(context, message: '删除失败');
      }
    } finally {
      if (mounted && cookie == _cookie) {
        setState(() => _removing.remove(song.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final used = _used;
    final quota = _quota;
    return GlassListPage(
      title: '云盘',
      onRefresh: _cookie.isEmpty ? null : () => _load(reset: true),
      actions: [
        if (_cookie.isNotEmpty)
          MeiIconAction(
            icon: const SfIcon(SfSymbols.arrowUpCircleFill, size: 18),
            label: '上传',
            onTap: _uploading ? null : _upload,
          ),
        MeiIconAction(
          icon: const SfIcon(SfSymbols.arrowClockwise, size: 18),
          label: '刷新',
          onTap: _cookie.isEmpty || _loading ? null : () => _load(reset: true),
        ),
      ],
      children: (context, collapse) => [
        if (used != null && quota != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              '已使用 ${_cloudBytes(used)}，共 ${_cloudBytes(quota)}',
              style: T.rowSubtitleOf(context),
            ),
          ),
        if (_uploading)
          MeiGroup(
            children: [
              MeiRow(
                title: _progress == 0
                    ? '上传'
                    : '正在上传 ${(_progress * 100).floor()}%',
                leading: const CupertinoActivityIndicator(),
                showDisclosure: false,
              ),
            ],
          ),
        if (_cookie.isEmpty)
          MeiGroup(
            children: [
              MeiRow(
                title: '登录后查看云盘',
                icon: SfSymbols.icloud,
                onTap: () => go(context, 'account/login'),
              ),
            ],
          )
        else if (_songs.isNotEmpty)
          MeiGroup(
            children: [
              for (final song in _songs)
                SongTile(
                  track: song,
                  trailing: CupertinoButton(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    onPressed: _removing.contains(song.id)
                        ? null
                        : () => _delete(song),
                    child: Text('删除', style: T.rowSubtitleOf(context)),
                  ),
                  onTap: () => playCollection(_songs, song),
                ),
            ],
          ),
        if (_loading)
          const MeiStateView(kind: MeiStateKind.loading)
        else if (_failed)
          MeiStateView(
            kind: MeiStateKind.error,
            message: '加载失败',
            onRetry: () => _load(reset: true),
          )
        else if (_hasMore)
          Center(
            child: MeiButton(label: '加载更多', onTap: () => _load(reset: false)),
          )
        else if (_cookie.isNotEmpty && _songs.isEmpty)
          const MeiStateView(kind: MeiStateKind.empty, message: '云盘里还没有歌曲'),
      ],
    );
  }
}

String _cloudBytes(int bytes) {
  final units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var size = bytes.toDouble();
  var unit = 0;
  while (size >= 1024 && unit < units.length - 1) {
    size /= 1024;
    unit++;
  }
  return '${size.toStringAsFixed(unit == 0 ? 0 : 1)} ${units[unit]}';
}
