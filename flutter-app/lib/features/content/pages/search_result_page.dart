part of '../content_pages.dart';

void _recordSearch(String query) {
  final history = _store.s('search.history', '');
  final entries = history.isEmpty ? <String>[] : history.split('\u0001');
  entries.remove(query);
  entries.insert(0, query);
  _store.set('search.history', entries.take(10).join('\u0001'));
}

class SearchResultPage extends StatefulWidget {
  const SearchResultPage({super.key, this.query = ''});

  final String query;

  @override
  State<SearchResultPage> createState() => _SearchResultPageState();
}

class _SearchResultPageState extends State<SearchResultPage> {
  static const _pageSize = 30;
  late final _controller = TextEditingController(text: widget.query);
  late String _query = widget.query;
  CatalogSearchType _type = CatalogSearchType.song;
  final _rows = <Map<String, dynamic>>[];
  int _generation = 0;
  int _offset = 0;
  bool _loading = false;
  bool _hasMore = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
    if (!reset && _loading) return;
    final generation = ++_generation;
    setState(() {
      if (reset) {
        _rows.clear();
        _offset = 0;
        _hasMore = false;
      }
      _failed = false;
      _loading = _query.isNotEmpty;
    });
    if (_query.isEmpty) return;

    final type = _type;
    try {
      final result = await _repo.client.searchCatalog(
        _query,
        type,
        offset: _offset,
        limit: _pageSize,
      );
      if (!mounted || generation != _generation) return;
      final page = type.rows(result);
      final total = result[type.countKey];
      setState(() {
        _offset += page.length;
        final ids = _rows.map((row) => row['id']).toSet();
        _rows.addAll(
          page.where((row) => row['id'] != null && ids.add(row['id'])),
        );
        _hasMore =
            page.isNotEmpty &&
            (total is num ? _offset < total : page.length == _pageSize);
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  void _submit(String value) {
    final query = value.trim();
    if (query.isEmpty) return;
    _controller.text = query;
    _query = query;
    _recordSearch(query);
    FocusScope.of(context).unfocus();
    _load(reset: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final types = CatalogSearchType.values;
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.depth == 0 &&
            notification.metrics.axis == Axis.vertical &&
            notification.metrics.extentAfter < 300 &&
            _hasMore &&
            !_loading &&
            !_failed) {
          final generation = _generation;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && generation == _generation) _load();
          });
        }
        return false;
      },
      child: GlassListPage(
        title: '搜索详情',
        onRefresh: () => _load(reset: true),
        children: (context, collapse) => [
          Padding(
            padding: const EdgeInsets.fromLTRB(T.pageH, 10, T.pageH, 10),
            child: MeiSearchBar(
              controller: _controller,
              placeholder: '搜索',
              onSubmitted: _submit,
            ),
          ),
          FilterChips(
            items: [for (final type in types) type.label],
            selected: {_type.index},
            onSelected: (indices) {
              if (indices.isEmpty || indices.last == _type.index) return;
              _type = types[indices.last];
              _load(reset: true);
            },
          ),
          if (_rows.isNotEmpty) _results(context),
          if (_loading) const MeiStateView(kind: MeiStateKind.loading),
          if (_failed)
            MeiStateView(
              kind: MeiStateKind.error,
              message: '搜索失败',
              onRetry: _load,
            ),
          if (!_loading && !_failed && _rows.isEmpty)
            MeiStateView(
              kind: MeiStateKind.empty,
              message: _query.isEmpty ? '输入关键词开始搜索' : '没有找到相关内容',
            ),
        ],
      ),
    );
  }

  Widget _results(BuildContext context) {
    if (_type == CatalogSearchType.song) {
      final tracks = _repo.client.tracksFromSearch({'songs': _rows});
      return MeiGroup(
        children: [
          for (final track in tracks)
            MeiTrackRow(
              track: track,
              onTap: () {
                playbackQueue
                  ..clear()
                  ..addAll(tracks);
                playNextQueue.clear();
                playTrack(track, autoplay: true);
              },
            ),
        ],
      );
    }
    return MeiGroup(
      children: [for (final row in _rows) _contentRow(context, row)],
    );
  }

  Widget _contentRow(BuildContext context, Map<String, dynamic> row) {
    final title = row['name']?.toString() ?? '';
    final cover = (row['picUrl'] ?? row['coverImgUrl'] ?? row['img1v1Url'])
        ?.toString();
    final id = int.tryParse(row['id'].toString());
    final artist = row['artist'];
    final creator = row['creator'];
    final aliases = row['alias'];
    final subtitle = switch (_type) {
      CatalogSearchType.album => [
        if (artist is Map && artist['name'] != null) artist['name'].toString(),
        if (row['size'] != null) '${row['size']} 首歌曲',
      ].join(' · '),
      CatalogSearchType.playlist => [
        if (row['trackCount'] != null) '${row['trackCount']} 首歌曲',
        if (creator is Map && creator['nickname'] != null)
          creator['nickname'].toString(),
      ].join(' · '),
      CatalogSearchType.artist => aliases is List ? aliases.join(' ') : '',
      CatalogSearchType.song => '',
    };
    return MeiRow(
      title: title,
      subtitle: subtitle.isEmpty ? null : subtitle,
      leading: SizedBox(
        width: 44,
        height: 44,
        child: Artwork(
          palette: const Palette(
            Color(0xFF53637C),
            Color(0xFF8194AE),
            Color(0xFF34445D),
          ),
          glyph: title,
          imageUrl: cover,
          radius: _type == CatalogSearchType.artist ? 22 : 10,
        ),
      ),
      onTap: id == null
          ? null
          : () => Navigator.of(context).pushNamed(_type.route, arguments: id),
    );
  }
}
