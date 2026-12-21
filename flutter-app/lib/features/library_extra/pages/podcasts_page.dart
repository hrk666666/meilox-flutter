part of '../library_extra_pages.dart';

class PodcastsPage extends StatefulWidget {
  const PodcastsPage({super.key});

  @override
  State<PodcastsPage> createState() => _PodcastsPageState();
}

class _PodcastsPageState extends State<PodcastsPage> {
  int _tab = 0;
  String? _category;
  bool _loading = false;
  bool _failed = false;
  bool _more = false;
  int _offset = 0;
  int _generation = 0;
  String _session = '';
  final _podcasts = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _featured = [];
  List<Map<String, dynamic>> _categories = [];

  bool get _authenticated => _session.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _session = _s.s('account.cookie', '');
    _s.addListener(_accountChanged);
    _load(reset: true);
  }

  @override
  void dispose() {
    _s.removeListener(_accountChanged);
    super.dispose();
  }

  void _accountChanged() {
    final cookie = _s.s('account.cookie', '');
    if (cookie == _session) return;
    _session = cookie;
    _category = null;
    _load(reset: true);
  }

  Future<void> _load({required bool reset}) async {
    if (!reset && (_loading || !_more)) return;
    final generation = ++_generation;
    final discover = _tab == 0;
    final category = _category;
    setState(() {
      _loading = discover || _authenticated;
      _failed = false;
      if (reset) {
        _podcasts.clear();
        _offset = 0;
        _more = false;
      }
    });
    if (!_loading) return;
    try {
      final List<Map<String, dynamic>> rows;
      var more = false;
      int? fetched;
      if (discover && category == null) {
        final home = await _podcastFeature('podcastHome', {});
        if (home is! Map) throw const FormatException();
        if (!mounted || generation != _generation) return;
        _categories = _podcastRows(home['categories']);
        _featured = _podcastRows(home['featured']);
        rows = _podcastRows(home['personalized']);
      } else if (discover) {
        rows = _podcastRows(
          await _podcastFeature('podcasts', {
            'categoryId': category,
            'offset': _offset,
            'limit': 30,
          }),
        );
        more = rows.length == 30;
      } else {
        final page = await _podcastFeature('subscribedPodcasts', {
          'offset': _offset,
          'limit': 30,
        });
        if (page is! Map) throw const FormatException();
        rows = _podcastRows(page['podcasts']);
        more = page['hasMore'] == true;
        fetched = (page['fetchedCount'] as num?)?.toInt();
      }
      if (!mounted || generation != _generation) return;
      setState(() {
        _offset += fetched ?? rows.length;
        final ids = _podcasts.map((row) => row['id']).toSet();
        _podcasts.addAll(rows.where((row) => ids.add(row['id'])));
        _more = more && (fetched ?? rows.length) > 0;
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

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '播客',
      onRefresh: () => _load(reset: true),
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: GlassSegmentedControl(
            segments: const [
              GlassSegment(label: '发现'),
              GlassSegment(label: '我的订阅'),
            ],
            selectedIndex: _tab,
            onSegmentSelected: (index) {
              if (index == _tab) return;
              _tab = index;
              _load(reset: true);
            },
          ),
        ),
        if (_tab == 0 && _categories.isNotEmpty)
          FilterChips(
            items: [
              '全部',
              for (final category in _categories) category['name'].toString(),
            ],
            selected: {
              _categories.indexWhere(
                    (row) => row['id']?.toString() == _category,
                  ) +
                  1,
            },
            onSelected: (indices) {
              if (indices.isEmpty) return;
              final index = indices.last;
              _category = index == 0
                  ? null
                  : _categories[index - 1]['id'].toString();
              _load(reset: true);
            },
          ),
        if (_tab == 0) ...[
          if (_podcasts.isNotEmpty)
            _podcastRail(_category == null ? '为你推荐' : '分类播客', _podcasts),
          if (_featured.isNotEmpty) _podcastRail('精选播客', _featured),
        ] else if (!_authenticated)
          MeiGroup(
            children: [
              MeiRow(
                title: '登录后查看订阅',
                subtitle: '播客订阅将与网易云音乐账号同步。',
                icon: SfSymbols.personFill,
                onTap: () => go(context, 'account/login'),
              ),
            ],
          )
        else if (_podcasts.isNotEmpty)
          MeiGroup(
            children: [
              for (final podcast in _podcasts)
                MeiRow(
                  title: podcast['name'].toString(),
                  subtitle: _podcastHost(podcast),
                  detail: _episodeCount(podcast['programCount']),
                  leading: SizedBox(
                    width: 44,
                    height: 44,
                    child: _podcastArtwork(podcast),
                  ),
                  onTap: () => _openPodcast(podcast),
                ),
            ],
          ),
        if (_loading)
          const MeiStateView(kind: MeiStateKind.loading)
        else if (_failed)
          MeiStateView(
            kind: MeiStateKind.error,
            message: '加载失败',
            onRetry: () => _load(reset: !_more),
          )
        else if (_more)
          Center(
            child: MeiButton(label: '加载更多', onTap: () => _load(reset: false)),
          )
        else if (_podcasts.isEmpty &&
            (_tab == 0 ? _featured.isEmpty : _authenticated))
          MeiStateView(
            kind: MeiStateKind.empty,
            message: _tab == 0 ? '暂无播客' : '暂无订阅',
          ),
      ],
    );
  }

  Widget _podcastRail(String title, List<Map<String, dynamic>> podcasts) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(title, style: T.sectionOf(context)),
        ),
        SizedBox(
          height: 198,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: podcasts.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final podcast = podcasts[index];
              return PlaylistTile(
                width: 146,
                titleLines: 2,
                playlist: Playlist(
                  title: podcast['name'].toString(),
                  subtitle:
                      _podcastHost(podcast) ??
                      podcast['category']?.toString() ??
                      '',
                  palette: _podcastPalette,
                  glyph: '',
                  coverUrl: podcast['picUrl'] as String?,
                ),
                onTap: () => _openPodcast(podcast),
              );
            },
          ),
        ),
      ],
    );
  }

  void _openPodcast(Map<String, dynamic> podcast) {
    final id = int.tryParse(podcast['id'].toString());
    if (id != null) Navigator.of(context).pushNamed('podcast', arguments: id);
  }
}
