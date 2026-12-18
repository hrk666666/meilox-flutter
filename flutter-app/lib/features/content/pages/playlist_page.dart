part of '../content_pages.dart';

class PlaylistPage extends StatefulWidget {
  const PlaylistPage({super.key, required this.id});

  /// The playlist id, passed explicitly by the route instead of via a global.
  final int id;

  @override
  State<PlaylistPage> createState() => _PlaylistPageState();
}

class _PlaylistPageState extends State<PlaylistPage> {
  late Future<LoadState<(Map<String, dynamic>, List<Track>)>> _future;
  String? _tintUrl;
  Color? _tint;

  final _scroll = ScrollController();
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';
  final List<int> _customOrder = [];
  bool _selecting = false;
  final Set<int> _selected = {};

  bool get _loggedIn => _store.b('account.loggedIn', false);

  List<Track> _filtered(List<Track> all) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all
        .where(
          (t) =>
              t.title.toLowerCase().contains(q) ||
              t.artist.toLowerCase().contains(q),
        )
        .toList();
  }

  /// Continuous scroll-edge progress, matching upstream
  /// `rememberGlasmioHeaderScrollEdge`: offset / 56dp clamped to 0..1
  /// (upstream playlist detail replaces it with a 0/1 hero check, which has
  /// the same effect once the list scrolls under the toolbar).
  final _edge = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    _load();
    _scroll.addListener(_onScroll);
    final raw = _store.s('playlist.order.${widget.id}', '');
    if (raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw);
        if (list is List) {
          _customOrder.addAll(
            list.map((e) => int.tryParse('$e') ?? 0).where((e) => e > 0),
          );
        }
      } catch (_) {}
    }
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final e = (_scroll.offset / CollapseMotion.enterBreakpoint).clamp(0.0, 1.0);
    if ((e - _edge.value).abs() > 0.001) _edge.value = e;
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    _edge.dispose();
    super.dispose();
  }

  void _load() {
    _future = _repo.playlistDetail(widget.id);
  }

  void _loadTint(String cover) {
    if (cover.isEmpty || cover == _tintUrl) return;
    _tintUrl = cover;
    coverAverageColor('$cover?param=100y100').then((c) {
      if (mounted && c != null) setState(() => _tint = c);
    });
  }

  static String _compact(num v) {
    if (v >= 100000000) return '${(v / 100000000).toStringAsFixed(1)}亿';
    if (v >= 10000) return '${(v / 10000).toStringAsFixed(1)}万';
    return v.toInt().toString();
  }

  Future<void> _sharePlaylist() async {
    const url = 'https://music.163.com/#/playlist?id=';
    final link = '$url${widget.id}';
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) return;
    showInfoDialog(context, title: '系统分享', message: '歌单链接已复制到剪贴板：$link');
  }

  Future<void> _toggleSubscribe(bool subscribed) async {
    if (!_loggedIn) {
      go(context, 'account/login');
      return;
    }
    try {
      await NeteaseCollectionService.instance
          .setPlaylistSaved(widget.id, !subscribed);
      if (!mounted) return;
      setState(_load);
    } on NeteaseCollectionException catch (e) {
      if (!mounted) return;
      showInfoDialog(
        context,
        title: subscribed ? '取消收藏歌单' : '收藏歌单',
        message: e.message,
      );
    }
  }

  void _focusSearch() => _searchFocus.requestFocus();

  void _toggleSelectAll(List<Track> shown) {
    final ids = shown.map((t) => t.id).toSet();
    if (ids.isEmpty) return;
    setState(() {
      if (_selected.containsAll(ids)) {
        _selected.removeAll(ids);
      } else {
        _selected.addAll(ids);
      }
    });
  }

  List<Track> _applyOrder(List<Track> tracks) {
    if (_customOrder.isEmpty) return tracks;
    final pos = <int, int>{
      for (var i = 0; i < _customOrder.length; i++) _customOrder[i]: i,
    };
    final copy = [...tracks];
    copy.sort((a, b) {
      final ia = pos[a.id], ib = pos[b.id];
      if (ia == null && ib == null) return 0;
      if (ia == null) return 1;
      if (ib == null) return -1;
      return ia.compareTo(ib);
    });
    return copy;
  }

  void _refresh() {
    setState(_load);
  }

  void _startSelection() {
    setState(() {
      _selecting = true;
      _selected.clear();
    });
  }

  void _exitSelection() {
    setState(() {
      _selecting = false;
      _selected.clear();
    });
  }

  Future<void> _enqueueDownloads(
    List<Track> tracks,
    String quality,
    String name,
  ) async {
    final queued = await DownloadService.I.enqueue(
      tracks,
      quality: quality,
      playlistTitle: name,
    );
    if (!mounted) return;
    showInfoDialog(
      context,
      title: '下载',
      message: queued == 0
          ? '所选歌曲已在下载队列中。'
          : '已添加 $queued 项到下载队列',
    );
  }

  /// `DownloadConfirmDialog`: current quality + save location, with
  /// 修改设置 / 查看队列 / 开始下载.
  Future<String?> _confirmDownload(int count) {
    final quality = _store.s('download.quality', '极高');
    final path = _store.s('download.path', '');
    return showCupertinoDialog<String>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('确认下载'),
        content: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('当前音质：$quality'),
              const SizedBox(height: 4),
              Text('保存位置：${path.isEmpty ? '系统音乐文件夹' : path}'),
              const SizedBox(height: 4),
              Text('共 $count 首'),
            ],
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop('settings'),
            child: const Text('修改设置'),
          ),
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop('manage'),
            child: const Text('查看队列'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop('download'),
            child: const Text('开始下载'),
          ),
        ],
      ),
    );
  }

  Future<void> _downloadQuality(
    String quality,
    List<Track> tracks,
    String name,
  ) async {
    _store.set('download.quality', quality);
    await _enqueueDownloads(tracks, quality, name);
  }

  Future<void> _downloadSelected(List<Track> shown, String name) async {
    final picked = shown.where((t) => _selected.contains(t.id)).toList();
    if (picked.isEmpty) return;
    final action = await _confirmDownload(picked.length);
    if (!mounted || action == null) return;
    switch (action) {
      case 'settings':
        go(context, 'setting/download');
      case 'manage':
        go(context, 'download_manage');
      case 'download':
        final quality = _store.s('download.quality', '极高');
        _exitSelection();
        await _enqueueDownloads(picked, quality, name);
    }
  }

  Future<void> _openOrder(List<Track> tracks) async {
    final ordered = _applyOrder(tracks);
    final result = await GlassModalSheet.show<List<int>>(
      context: context,
      initialState: GlassSheetState.full,
      detents: const {GlassSheetDetent.large},
      horizontalMargin: 8,
      bottomMargin: 8,
      showDragIndicator: false,
      surfaceStyle: GlassSurfaceStyle.glass,
      builder: (ctx) => _PlaylistOrderSheet(
        tracks: ordered,
        onDone: (ids) => Navigator.of(ctx).pop(ids),
      ),
    );
    if (result == null || !mounted) return;
    // The original's `saveOrder` writes the order to the account; the local
    // order is only applied once the plugin accepted it.
    try {
      await NeteaseCollectionService.instance.reorderTracks(
        playlistId: widget.id,
        trackIds: result,
      );
    } on NeteaseCollectionException catch (e) {
      if (!mounted) return;
      showInfoDialog(context, title: '编辑顺序', message: e.message);
      return;
    }
    if (!mounted) return;
    setState(() {
      _customOrder
        ..clear()
        ..addAll(result);
    });
    _store.set('playlist.order.${widget.id}', jsonEncode(result));
  }

  Future<void> _editPlaylist(String name, String description) async {
    _store.set('source.editPlaylistId', widget.id);
    _store.set('source.editPlaylistName', name);
    _store.set('source.editPlaylistDesc', description);
    await Navigator.of(context).pushNamed('source/playlist/edit');
    if (!mounted) return;
    setState(_load);
  }

  void _openComments() {
    _store.set('content.commentId', widget.id);
    _store.set('content.commentType', 'playlist');
    Navigator.of(context).pushNamed('comment');
  }

  Future<void> _saveCover(String cover, String name) async {
    if (cover.isEmpty) {
      showInfoDialog(context, title: '保存封面', message: '当前歌单没有可保存的封面。');
      return;
    }
    try {
      final uri = Uri.parse('$cover?param=1000y1000');
      final client = HttpClient();
      final request = await client.getUrl(uri);
      final response = await request.close();
      if (response.statusCode != 200) {
        client.close();
        throw Exception('HTTP ${response.statusCode}');
      }
      final bytes = <int>[];
      await for (final chunk in response) {
        bytes.addAll(chunk);
      }
      client.close();
      final home = Platform.environment['USERPROFILE'] ??
          Platform.environment['HOME'] ??
          Directory.systemTemp.path;
      final dir = Directory('$home${Platform.pathSeparator}Pictures${Platform.pathSeparator}MeiloX');
      await dir.create(recursive: true);
      final safeName = name.replaceAll(RegExp(r'[\/:*?"<>|]'), '_');
      final file = File('${dir.path}${Platform.pathSeparator}cover_$safeName.jpg');
      await file.writeAsBytes(bytes, flush: true);
      if (mounted) {
        showInfoDialog(context, title: '保存封面', message: '已保存到 ${file.path}');
      }
    } catch (e) {
      if (mounted) showInfoDialog(context, title: '保存封面', message: '保存失败：$e');
    }
  }

  Future<void> _deletePlaylist(String name) async {
    if (!_loggedIn) {
      go(context, 'account/login');
      return;
    }
    final ok = await showConfirmDialog(
      context,
      title: '删除歌单',
      message: '从你的账号中删除“$name”？',
      confirm: '删除',
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await NeteaseCollectionService.instance.deletePlaylist(widget.id);
    } on NeteaseCollectionException catch (e) {
      if (!mounted) return;
      showInfoDialog(context, title: '操作失败', message: e.message);
      return;
    }
    if (!mounted) return;
    Navigator.of(context).maybePop();
  }

  List<MeiMenuEntry> _moreEntries(
    String name,
    String description,
    int count,
    List<Track> tracks,
    String cover,
    bool subscribed,
  ) {
    void later(VoidCallback fn) => Future<void>.microtask(() {
      if (!mounted) return;
      fn();
    });
    // `MusicQuality.entries` labels, in the original's declaration order.
    const qualities = [
      '标准',
      '高品质',
      '无损',
      'Hi-Res',
      '高清环绕声',
      '沉浸环绕声',
      '超清母带',
      '杜比全景声',
    ];
    return [
      MeiMenuEntry(
        '下载全部（$count 首）',
        icon: SfSymbols.arrowDownCircle,
        submenu: [
          for (final q in qualities)
            MeiMenuEntry(
              q,
              onTap: () => later(() => _downloadQuality(q, tracks, name)),
            ),
        ],
      ),
      MeiMenuEntry(
        '多选',
        icon: SfSymbols.checklist,
        onTap: () => later(_startSelection),
      ),
      // `canReorder`: the original only offers reordering for playlists the
      // account may reorder.
      if (_loggedIn)
        MeiMenuEntry(
          '编辑顺序',
          icon: SfSymbols.line3Horizontal,
          onTap: () => later(() => _openOrder(tracks)),
        ),
      MeiMenuEntry(
        subscribed ? '取消收藏歌单' : '收藏歌单',
        icon: subscribed ? SfSymbols.checkmark : SfSymbols.plus,
        separatorBefore: true,
        onTap: () => later(() => _toggleSubscribe(subscribed)),
      ),
      MeiMenuEntry(
        '刷新',
        icon: SfSymbols.arrowClockwise,
        onTap: () => later(_refresh),
      ),
      MeiMenuEntry(
        '编辑歌单',
        icon: SfSymbols.pencil,
        onTap: () => later(() => _editPlaylist(name, description)),
      ),
      MeiMenuEntry(
        '评论',
        icon: SfSymbols.bubbleLeftAndBubbleRight,
        onTap: () => later(_openComments),
      ),
      if (cover.isNotEmpty)
        MeiMenuEntry(
          '保存封面',
          icon: SfSymbols.squareAndArrowDown,
          onTap: () => later(() => _saveCover(cover, name)),
        ),
      MeiMenuEntry(
        '系统分享',
        icon: SfSymbols.squareAndArrowUp,
        onTap: () => later(_sharePlaylist),
      ),
      MeiMenuEntry(
        '删除歌单',
        icon: SfSymbols.trash,
        destructive: true,
        separatorBefore: true,
        onTap: () => later(() => _deletePlaylist(name)),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LoadState<(Map<String, dynamic>, List<Track>)>>(
      future: _future,
      builder: (context, snap) {
        final state = snap.data;
        if (state == null || state is LoadLoading) {
          return GlassListPage(
            title: '歌单',
            children: (context, collapse) => const [
              MeiStateView(kind: MeiStateKind.loading),
            ],
          );
        }
        if (state is LoadError<(Map<String, dynamic>, List<Track>)>) {
          return GlassListPage(
            title: '歌单',
            children: (context, collapse) => [
              MeiStateView(
                kind: MeiStateKind.error,
                message: '加载失败：${state.message}',
                onRetry: () => setState(_load),
              ),
            ],
          );
        }
        final (
          meta,
          tracks,
        ) = state is LoadData<(Map<String, dynamic>, List<Track>)>
            ? state.value
            : (<String, dynamic>{}, <Track>[]);
        final name = (meta['name'] ?? '歌单') as String;
        final cover = (meta['coverImgUrl'] ?? '') as String;
        final description = (meta['description'] ?? '') as String;
        final subscribed = meta['subscribed'] == true;
        final creator =
            ((meta['creator'] as Map?)?['nickname'] ?? '网易云音乐') as String;
        final count = (meta['trackCount'] as num?)?.toInt() ?? tracks.length;
        final playCount = (meta['playCount'] as num?)?.toInt() ?? 0;
        _loadTint(cover);

        final wide = deviceInfoOf(context).usesWideLayout;
        final topInset = MediaQuery.paddingOf(context).top;
        final width = MediaQuery.sizeOf(context).width;
        final base =
            _tint ??
            (tracks.isNotEmpty
                ? tracks.first.palette.b
                : const Color(0xFF4A4A55));
        final fallbackPalette = tracks.isNotEmpty
            ? tracks.first.palette
            : const Palette(
                Color(0xFF2E5A8C),
                Color(0xFF6E9FD0),
                Color(0xFF1B3A61),
              );
        final headerCover = cover.isEmpty ? null : '$cover?param=500y500';
        final fg = wide ? T.contentOf(context) : const Color(0xFFFFFFFF);
        final subFg = wide
            ? T.secondaryContentOf(context)
            : const Color(0xFFFFFFFF).withValues(alpha: 0.72);
        final metaText = [
          '$count 首歌曲',
          if (playCount > 0) '${_compact(playCount)} 次播放',
        ].join(' · ');

        final topOffset = topInset + (wide ? (T.toolbarH - 40) / 2 : 4);

        void playAll() {
          if (tracks.isEmpty) return;
          playTrack(tracks.first, autoplay: true);
        }

        void shufflePlay() {
          if (tracks.isEmpty) return;
          playTrack(tracks[DateTime.now().millisecond % tracks.length], autoplay: true);
        }

        final header = wide
            ? Padding(
                padding: const EdgeInsets.fromLTRB(24, 6, 24, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 240,
                      height: 240,
                      child: Artwork(
                        palette: fallbackPalette,
                        glyph: '',
                        showGlyph: false,
                        imageUrl: headerCover,
                        radius: 14,
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 10),
                          Text(
                            name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: T.font,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: fg,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            creator,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: T.font,
                              fontSize: 20,
                              fontWeight: FontWeight.w300,
                              color: subFg,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            metaText,
                            style: TextStyle(
                              fontFamily: T.font,
                              fontSize: 15,
                              color: T.secondaryContentOf(context),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              GlassIconButton(
                                icon: SfIcon(
                                  SfSymbols.shuffle,
                                  size: 22,
                                  color: T.contentOf(context),
                                ),
                                size: 54,
                                onPressed: shufflePlay,
                              ),
                              const SizedBox(width: 16),
                              GestureDetector(
                                onTap: playAll,
                                child: Container(
                                  width: 180,
                                  height: 54,
                                  decoration: BoxDecoration(
                                    color: T.contentOf(context),
                                    borderRadius: BorderRadius.circular(27),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      SfIcon(
                                        SfSymbols.playFill,
                                        size: 16,
                                        color: T.bgOf(context),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '播放',
                                        style: TextStyle(
                                          fontFamily: T.font,
                                          fontSize: 19,
                                          fontWeight: FontWeight.w600,
                                          color: T.bgOf(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              GlassIconButton(
                                icon: SfIcon(
                                  SfSymbols.plus,
                                  size: 22,
                                  color: T.contentOf(context),
                                ),
                                size: 54,
                                onPressed: () => _toggleSubscribe(subscribed),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            : Column(
                children: [
                  const SizedBox(height: 14),
                  SizedBox(
                    width: (width * 0.8).clamp(180.0, 300.0),
                    height: (width * 0.8).clamp(180.0, 300.0),
                    child: Artwork(
                      palette: fallbackPalette,
                      glyph: '',
                      showGlyph: false,
                      imageUrl: headerCover,
                      radius: 12,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      name,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: T.font,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFFFFFFF),
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    creator,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: T.font,
                      fontSize: 16,
                      color: const Color(0xFFFFFFFF).withValues(alpha: 0.72),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    metaText,
                    style: TextStyle(
                      fontFamily: T.font,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFFFFFFF).withValues(alpha: 0.58),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      GlassIconButton(
                        icon: SfIcon(
                          SfSymbols.shuffle,
                          size: 20,
                          color: T.contentOf(context),
                        ),
                        size: 48,
                        onPressed: shufflePlay,
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        onTap: playAll,
                        child: Container(
                          width: 148,
                          height: 48,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFFFF),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SfIcon(
                                SfSymbols.playFill,
                                size: 15,
                                color: Color(0xFF000000),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                '播放',
                                style: TextStyle(
                                  fontFamily: T.font,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF000000),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      GlassIconButton(
                        icon: SfIcon(
                          SfSymbols.plus,
                          size: 20,
                          color: T.contentOf(context),
                        ),
                        size: 48,
                        onPressed: () => _toggleSubscribe(subscribed),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                ],
              );

        // Upstream CommonSongListScreen exposes an in-playlist search
        // (`detailSearchLabel`, "在歌单中搜索") that filters the track list;
        // screenshot 04-playlist-detail shows the pill right above the list.
        final shown = _filtered(_applyOrder(tracks));
        final searchField = Padding(
          padding: EdgeInsets.fromLTRB(wide ? 24 : 16, 0, wide ? 24 : 16, 8),
          child: MeiSearchBar(
            controller: _searchCtrl,
            focusNode: _searchFocus,
            placeholder: '在歌单中搜索',
            onChanged: (v) => setState(() => _query = v),
          ),
        );

        Widget rowOf(int i) {
          final t = shown[i];
          final selected = _selected.contains(t.id);
          final active =
              currentTrack.value.id == t.id &&
              currentTrack.value.title == t.title;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (_selecting) {
                setState(() {
                  if (!_selected.add(t.id)) _selected.remove(t.id);
                });
              } else {
                playTrack(t, autoplay: true);
              }
            },
            child: Column(
              children: [
                SizedBox(
                  height: 56,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: wide ? 24 : 16),
                    child: Row(
                      children: [
                        if (_selecting) ...[
                          // DetailTrackRow: 24dp circle / checkmark.circle.fill
                          // in the content colour, then a 12dp gap.
                          SfIcon(
                            selected
                                ? SfSymbols.checkmarkCircleFill
                                : SfSymbols.circle,
                            size: 24,
                            color: wide
                                ? T.contentOf(context)
                                : const Color(0xFFFFFFFF),
                          ),
                          const SizedBox(width: 12),
                        ],
                        SizedBox(
                          width: 28,
                          child: Text(
                            '${i + 1}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: T.font,
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: active
                                  ? (wide
                                        ? T.accentOf(context)
                                        : const Color(0xFFFFFFFF))
                                  : (wide
                                        ? T.secondaryContentOf(context)
                                        : const Color(0xFFFFFFFF)
                                              .withValues(alpha: 0.56)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            t.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: T.font,
                              fontSize: 16,
                              fontWeight: active && !_selecting
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: active && wide && !_selecting
                                  ? T.accentOf(context)
                                  : fg,
                            ),
                          ),
                        ),
                        if (wide && t.duration.inMilliseconds > 0)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Text(
                              formatDuration(t.duration),
                              style: T
                                  .rowSubtitleOf(context)
                                  .copyWith(fontSize: 14),
                            ),
                          ),
                        if (!_selecting)
                          TrackMenuButton(
                            track: t,
                            size: 18,
                            color: wide
                                ? T.secondaryOf(context)
                                : T.contentOf(context),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(
                    left: (wide ? 64 : 56) + (_selecting ? 36 : 0),
                    right: wide ? 24 : 16,
                  ),
                  child: Container(
                    height: 0.5,
                    color: wide
                        ? T.separatorOf(context)
                        : const Color(0x3DFFFFFF),
                  ),
                ),
              ],
            ),
          );
        }

        final colorful = _store.b('appearance.colorfulBg', true);
        return PopScope(
          canPop: !_selecting,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && _selecting) _exitSelection();
          },
          child: GlassScaffold(
          // The page draws its own scroll-edge material (one progressive
          // blur + content fade). Disable the scaffold's built-in edge fade
          // so it never stacks a second layer above/behind it.
          edgeFade: false,
          background: wide || !colorful
              ? ColoredBox(color: T.bgOf(context))
              : _PlaylistBackground(color: base),
          body: Stack(
            children: [
              Positioned.fill(
                child: CustomScrollView(
                  controller: _scroll,
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.only(
                        top: topInset + (wide ? T.toolbarH : 44),
                      ),
                      sliver: SliverToBoxAdapter(child: header),
                    ),
                    SliverToBoxAdapter(child: searchField),
                    if (wide && _store.b('appearance.playlistHeader', false))
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 6, 24, 2),
                          child: Row(
                            children: [
                              const SizedBox(width: 28),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  '歌曲',
                                  style: T.footerHintOf(context),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                child: Text(
                                  '时长',
                                  style: T.footerHintOf(context),
                                ),
                              ),
                              const SizedBox(width: 36),
                            ],
                          ),
                        ),
                      ),
                    if (tracks.isEmpty)
                      const SliverToBoxAdapter(
                        child: MeiStateView(
                          kind: MeiStateKind.empty,
                          message: '歌单没有歌曲',
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.only(bottom: 110),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, i) => rowOf(i),
                            childCount: shown.length,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              // Upstream `MeiloXPinnedPage` -> `GlasmioPageBody`: one
              // progressive blur + content fade, opacity driven by scroll
              // edge. No scaffold edge fade and no solid divider.
              ValueListenableBuilder<double>(
                valueListenable: _edge,
                builder: (context, e, _) => GlasmioScrollEdgeMaterial(
                  progress: e,
                  base: wide || !colorful
                      ? T.bgOf(context)
                      : Color.lerp(base, const Color(0xFF000000), .46)!,
                ),
              ),
              // Top bar: back circle + trailing search / detail menu
              // (`CommonSongListScreen.actions`). In selection mode the
              // trailing action becomes the accent "完成" text action and
              // back exits the selection instead of the page.
              Positioned(
                top: topOffset,
                left: wide ? 20 : 12,
                right: wide ? 20 : 12,
                child: Row(
                  children: [
                    GlassIconButton(
                      icon: SfIcon(
                        SfSymbols.chevronBackward,
                        size: 19,
                        color: T.contentOf(context),
                      ),
                      size: 40,
                      onPressed: _selecting
                          ? _exitSelection
                          : () => Navigator.of(context).maybePop(),
                    ),
                    const Spacer(),
                    if (_selecting)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _exitSelection,
                        child: SizedBox(
                          height: 40,
                          child: Center(
                            child: Text(
                              '完成',
                              style: TextStyle(
                                fontFamily: T.font,
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: T.accentOf(context),
                              ),
                            ),
                          ),
                        ),
                      )
                    else ...[
                      GlassIconButton(
                        icon: SfIcon(
                          SfSymbols.magnifyingglass,
                          size: 19,
                          color: T.contentOf(context),
                        ),
                        size: 40,
                        onPressed: _focusSearch,
                      ),
                      const SizedBox(width: 8),
                      MeiMenuButton(
                        alignment: GlassMenuAlignment.bottomRight,
                        semanticLabel: '歌单操作',
                        triggerBuilder: (context, open) => GlassIconButton(
                          icon: SfIcon(
                            SfSymbols.ellipsis,
                            size: 19,
                            color: T.contentOf(context),
                          ),
                          size: 40,
                          onPressed: open,
                        ),
                        entries: _moreEntries(
                          name,
                          description,
                          count > tracks.length ? count : tracks.length,
                          tracks,
                          cover,
                          subscribed,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (_selecting)
                // `DetailSelectionToolbar`: two navigation glass buttons
                // (全选 / 开始下载) that replace the player controls.
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 12 + MediaQuery.paddingOf(context).bottom,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GlassIconButton(
                        icon: SfIcon(
                          SfSymbols.checkmarkCircle,
                          size: 20,
                          color: T.accentOf(context),
                        ),
                        size: 44,
                        onPressed: () => _toggleSelectAll(shown),
                      ),
                      GlassIconButton(
                        icon: SfIcon(
                          SfSymbols.arrowDownCircle,
                          size: 20,
                          color: T.accentOf(context),
                        ),
                        size: 44,
                        onPressed: _selected.isEmpty
                            ? null
                            : () => _downloadSelected(shown, name),
                      ),
                    ],
                  ),
                )
              else if (!wide)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: ValueListenableBuilder<Track>(
                    valueListenable: currentTrack,
                    builder: (_, t, _) =>
                        MiniPlayer(track: t, onTap: () => openPlayer(context)),
                  ),
                ),
            ],
          ),
          ),
        );
      },
    );
  }
}

class _PlaylistBackground extends StatelessWidget {
  const _PlaylistBackground({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, .45, 1],
          colors: [
            Color.lerp(color, const Color(0xFF000000), .46)!,
            Color.lerp(color, const Color(0xFF000000), .24)!,
            Color.lerp(color, const Color(0xFF000000), .12)!,
          ],
        ),
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });
  final SfSymbol icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final color = primary ? T.accentOf(context) : T.contentOf(context);
    return MeiButton(
      primary: primary,
      label: label,
      icon: SfIcon(icon, size: 18, color: color),
      onTap: onTap,
    );
  }
}

// ---------------------------------------------------------------------------
// album — 专辑
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// 编辑顺序 — PlaylistOrderSheet
// ---------------------------------------------------------------------------

/// Mirrors `PlaylistOrderSheet.kt`: 取消 / 完成 sheet toolbar, the drag hint,
/// then one grouped row per track (number, 42dp cover, title / artists and a
/// 48dp long-press drag handle).
class _PlaylistOrderSheet extends StatefulWidget {
  const _PlaylistOrderSheet({required this.tracks, required this.onDone});

  final List<Track> tracks;
  final void Function(List<int> ids) onDone;

  @override
  State<_PlaylistOrderSheet> createState() => _PlaylistOrderSheetState();
}

class _PlaylistOrderSheetState extends State<_PlaylistOrderSheet> {
  late final List<Track> _items = [...widget.tracks];

  @override
  Widget build(BuildContext context) {
    final accent = T.accentOf(context);
    final secondary = T.secondaryContentOf(context);
    return Column(
      children: [
        SizedBox(height: MediaQuery.paddingOf(context).top + 8),
        SizedBox(
          height: 44,
          child: Row(
            children: [
              SizedBox(
                width: 72,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).maybePop(),
                  child: Center(
                    child: Text(
                      '取消',
                      style: TextStyle(
                        fontFamily: T.font,
                        fontSize: 17,
                        color: accent,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  '编辑顺序',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: T.font,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: T.contentOf(context),
                  ),
                ),
              ),
              SizedBox(
                width: 72,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () =>
                      widget.onDone(_items.map((t) => t.id).toList()),
                  child: Center(
                    child: Text(
                      '完成',
                      style: TextStyle(
                        fontFamily: T.font,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: accent,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(26, 8, 26, 8),
          child: SizedBox(
            width: double.infinity,
            child: Text(
              '长按右侧拖动手柄调整歌曲顺序，点击完成后保存。',
              style: TextStyle(
                fontFamily: T.font,
                fontSize: 13,
                color: secondary,
              ),
            ),
          ),
        ),
        Expanded(
          child: ReorderableListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            itemCount: _items.length,
            buildDefaultDragHandles: false,
            // `onReorderItem` already adjusts newIndex for the removed item.
            onReorderItem: (oldIndex, newIndex) {
              setState(() {
                final item = _items.removeAt(oldIndex);
                _items.insert(newIndex, item);
              });
            },
            itemBuilder: (context, index) {
              final t = _items[index];
              final first = index == 0;
              final last = index == _items.length - 1;
              return Column(
                key: ValueKey('${t.id}-${t.title}-${t.album}'),
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: T.cardOf(context),
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(first ? 26 : 0),
                        bottom: Radius.circular(last ? 26 : 0),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 28,
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              fontFamily: T.font,
                              fontSize: 13,
                              color: secondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 42,
                          height: 42,
                          child: Artwork(
                            palette: t.palette,
                            glyph: '',
                            showGlyph: false,
                            imageUrl: t.artworkUrl,
                            radius: 8,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: T.font,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: T.contentOf(context),
                                ),
                              ),
                              Text(
                                t.artist.isEmpty ? '${t.id}' : t.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: T.font,
                                  fontSize: 12,
                                  color: secondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ReorderableDelayedDragStartListener(
                          index: index,
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Center(
                              child: SfIcon(
                                SfSymbols.line3Horizontal,
                                size: 20,
                                color: secondary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!last)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Container(
                        height: 0.5,
                        color: T.separatorOf(context),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
