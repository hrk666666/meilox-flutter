part of '../library_extra_pages.dart';

class PodcastDetailPage extends StatefulWidget {
  const PodcastDetailPage({super.key, this.id});
  final int? id;

  @override
  State<PodcastDetailPage> createState() => _PodcastDetailPageState();
}

class _PodcastDetailPageState extends State<PodcastDetailPage> {
  Map<String, dynamic>? _podcast;
  final _programs = <Map<String, dynamic>>[];
  int _offset = 0;
  int _total = 0;
  bool _more = false;
  bool _failed = false;
  bool _loading = false;
  bool _subscribing = false;
  bool _searching = false;
  String _query = '';
  int _generation = 0;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({required bool reset}) async {
    final id = widget.id;
    if (id == null || (!reset && (_loading || !_more))) return;
    final generation = ++_generation;
    final offset = reset ? 0 : _offset;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final page = await _podcastFeature(
        reset ? 'podcastDetail' : 'podcastPrograms',
        {'id': id, 'offset': offset, 'limit': 30},
      );
      if (!mounted || generation != _generation) return;
      if (page is! Map) throw const FormatException();
      final programs = _podcastRows(page['programs']);
      final count = (page['fetchedCount'] as num?)?.toInt() ?? programs.length;
      setState(() {
        if (reset) {
          _podcast = (page['podcast'] as Map?)?.cast<String, dynamic>();
          _programs.clear();
        }
        final ids = _programs.map((row) => row['id']).toSet();
        _programs.addAll(programs.where((row) => ids.add(row['id'])));
        _offset = (page['nextOffset'] as num?)?.toInt() ?? offset + count;
        _total = (page['totalCount'] as num?)?.toInt() ?? _programs.length;
        _more = page['hasMore'] == true && _offset > offset;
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

  Future<void> _toggleSubscription() async {
    final podcast = _podcast;
    if (podcast == null || _subscribing) return;
    if (_s.s('account.cookie', '').isEmpty) {
      go(context, 'account/login');
      return;
    }
    final subscribe = podcast['isSubscribed'] != true;
    setState(() => _subscribing = true);
    try {
      await _podcastFeature('setPodcastSubscribed', {
        'id': widget.id,
        'subscribed': subscribe,
      });
      if (mounted && identical(_podcast, podcast)) {
        setState(() => podcast['isSubscribed'] = subscribe);
      }
    } catch (_) {
      if (mounted) GlassToast.show(context, message: '订阅操作失败');
    } finally {
      if (mounted) setState(() => _subscribing = false);
    }
  }

  Track? _track(Map<String, dynamic> program, Map<String, dynamic> podcast) {
    final id = int.tryParse(program['mainSongId'].toString());
    if (id == null || id <= 0) return null;
    final milliseconds = (program['durationMs'] as num?)?.toInt() ?? 0;
    return Track(
      id: id,
      title: program['name'].toString(),
      artist: _podcastHost(program) ?? _podcastHost(podcast) ?? '',
      album: podcast['name'].toString(),
      palette: _podcastPalette,
      glyph: '',
      artworkUrl: (program['coverUrl'] ?? podcast['picUrl']) as String?,
      duration: Duration(milliseconds: milliseconds),
    );
  }

  @override
  Widget build(BuildContext context) {
    final podcast = _podcast;
    final query = _query.trim().toLowerCase();
    final visible = _programs.where(
      (item) =>
          query.isEmpty ||
          item['name'].toString().toLowerCase().contains(query) ||
          (_podcastHost(item)?.toLowerCase().contains(query) ?? false),
    );
    final tracks = podcast == null
        ? <Track>[]
        : visible.map((item) => _track(item, podcast)).nonNulls.toList();
    final subscribed = podcast?['isSubscribed'] == true;
    return GlassListPage(
      title: podcast?['name']?.toString() ?? '播客详情',
      onRefresh: () => _load(reset: true),
      actions: [
        if (podcast != null)
          MeiIconAction(
            icon: const SfIcon(SfSymbols.magnifyingglass, size: 18),
            label: '搜索节目',
            onTap: () => setState(() {
              _searching = !_searching;
              if (!_searching) {
                _query = '';
                _search.clear();
              }
            }),
          ),
      ],
      children: (context, collapse) => [
        if (podcast != null) ...[
          Center(
            child: SizedBox(
              width: 220,
              height: 220,
              child: _podcastArtwork(podcast, radius: 18),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              _podcastHost(podcast) ?? '',
              style: T.rowSubtitleOf(context),
            ),
          ),
          Center(
            child: Text(_episodeCount(_total), style: T.rowSubtitleOf(context)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                MeiIconAction(
                  icon: const SfIcon(SfSymbols.shuffle, size: 18),
                  label: '随机播放',
                  onTap: tracks.isEmpty
                      ? null
                      : () {
                          final queue = List<Track>.of(tracks)..shuffle();
                          playCollection(queue, queue.first);
                        },
                ),
                const SizedBox(width: 8),
                MeiButton(
                  icon: const SfIcon(SfSymbols.playFill, size: 15),
                  label: '播放',
                  onTap: tracks.isEmpty
                      ? null
                      : () => playCollection(tracks, tracks.first),
                ),
                const SizedBox(width: 8),
                MeiIconAction(
                  icon: SfIcon(
                    subscribed ? SfSymbols.checkmark : SfSymbols.plus,
                    size: 18,
                  ),
                  label: subscribed ? '取消订阅' : '订阅',
                  onTap: _subscribing ? null : _toggleSubscription,
                ),
              ],
            ),
          ),
        ],
        if (_searching)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: MeiSearchBar(
              controller: _search,
              placeholder: '搜索节目',
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
        if (tracks.isNotEmpty)
          MeiGroup(
            children: [
              for (final track in tracks)
                SongTile(
                  track: track,
                  trailing: TrackMenuButton(track: track),
                  onTap: () => playCollection(tracks, track),
                  onLongPress: () => showTrackActions(context, track),
                  showSeparator: track != tracks.last,
                ),
            ],
          ),
        if (_loading)
          const MeiStateView(kind: MeiStateKind.loading)
        else if (_failed)
          MeiStateView(
            kind: MeiStateKind.error,
            message: '加载失败',
            onRetry: () => _load(reset: _podcast == null || !_more),
          )
        else if (_more)
          Center(
            child: MeiButton(label: '加载更多节目', onTap: () => _load(reset: false)),
          )
        else if (tracks.isEmpty)
          MeiStateView(
            kind: MeiStateKind.empty,
            message: widget.id == null ? '请选择播客' : '暂无节目',
          ),
      ],
    );
  }
}
