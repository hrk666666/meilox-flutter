part of '../account_pages.dart';

class AccountListeningRankPage extends StatefulWidget {
  const AccountListeningRankPage({super.key});

  @override
  State<AccountListeningRankPage> createState() =>
      _AccountListeningRankPageState();
}

class _AccountListeningRankPageState extends State<AccountListeningRankPage> {
  int _period = 0;
  int _generation = 0;
  String _accountId = '';
  int? _total;
  bool _loading = false;
  bool _failed = false;
  List<({Track track, int? count, int? score})> _rows = [];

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
    final account = _s.s('account.cookie', '').isEmpty
        ? ''
        : _s.s('account.accountId', '');
    if (account == _accountId) return;
    _accountId = account;
    _total = null;
    _load();
  }

  Future<void> _load({bool refresh = false}) async {
    final generation = ++_generation;
    final account = _accountId;
    setState(() {
      _rows = [];
      _loading = account.isNotEmpty;
      _failed = false;
    });
    if (!_loading) return;

    Future<Object?> total() async {
      if (_total != null && !refresh) return null;
      try {
        return await BundledNeteaseSource.feature('account', 'accountDetail', {
          'userId': account,
        });
      } catch (_) {
        return null;
      }
    }

    final summary = total();
    try {
      final result = await BundledNeteaseSource.feature(
        'stats',
        'userPlayRecords',
        {'userId': account, 'allTime': _period == 1},
      );
      if (!mounted || generation != _generation) return;
      if (result is! List) throw const FormatException('听歌排行格式无效');
      final parsed = <({Track track, int? count, int? score})>[];
      for (final entry in result.whereType<Map>()) {
        final song = entry['song'];
        if (song is! Map) continue;
        final id = int.tryParse(song['id'].toString());
        if (id == null) continue;
        final artists = (song['artists'] as List? ?? []).whereType<String>();
        final ids = (song['artistIds'] as List? ?? [])
            .map((id) => int.tryParse(id.toString()))
            .nonNulls;
        parsed.add((
          track: Track(
            id: id,
            title: song['name'].toString(),
            artist: artists.join(' / '),
            album: song['album']?.toString() ?? '',
            albumId: int.tryParse(song['albumId'].toString()) ?? 0,
            artistId: ids.firstOrNull ?? 0,
            palette: const Palette(Color(0xFF65748A), Color(0xFF9AA7C1)),
            glyph: '',
            artworkUrl: song['coverUrl'] as String?,
            duration: Duration(
              milliseconds: (song['durationMs'] as num?)?.toInt() ?? 0,
            ),
            ref: MediaRef(accountId: account, sourceId: id.toString()),
          ),
          count: (entry['playCount'] as num?)?.toInt(),
          score: (entry['score'] as num?)?.toInt(),
        ));
      }
      setState(() {
        _rows = parsed;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
    final profile = await summary;
    if (mounted && generation == _generation && profile is Map) {
      setState(() => _total = (profile['listenSongs'] as num?)?.toInt());
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _total;
    final tracks = _rows.map((row) => row.track).toList();
    return GlassListPage(
      title: '听歌排行',
      onRefresh: _accountId.isEmpty ? null : () => _load(refresh: true),
      children: (context, collapse) => [
        if (total != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text('累计听歌 $total 首', style: T.sectionOf(context)),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: GlassSegmentedControl(
            segments: const [
              GlassSegment(label: '最近一周'),
              GlassSegment(label: '所有时间'),
            ],
            selectedIndex: _period,
            onSegmentSelected: (index) {
              if (index == _period) return;
              _period = index;
              _load();
            },
          ),
        ),
        if (_accountId.isEmpty)
          MeiGroup(
            children: [
              MeiRow(
                title: '登录后查看听歌排行',
                icon: SfSymbols.personFill,
                onTap: () => go(context, 'account/login'),
              ),
            ],
          )
        else if (_loading)
          const MeiStateView(kind: MeiStateKind.loading)
        else if (_failed)
          MeiStateView(
            kind: MeiStateKind.error,
            message: '加载失败',
            onRetry: _load,
          )
        else if (_rows.isEmpty)
          const MeiStateView(kind: MeiStateKind.empty, message: '暂无听歌记录')
        else
          MeiGroup(
            children: [
              for (var i = 0; i < _rows.length; i++)
                SongTile(
                  track: _rows[i].track,
                  leading: SizedBox(
                    width: 26,
                    child: Text('${i + 1}', style: T.rowSubtitleOf(context)),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_rows[i].count case final count?)
                        Text('$count 次', style: T.rowSubtitleOf(context))
                      else if (_rows[i].score case final score?)
                        SizedBox(
                          width: 42,
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: (score / 100).clamp(0, 1),
                            child: Container(
                              height: 3,
                              color: T.accentOf(context),
                            ),
                          ),
                        ),
                      TrackMenuButton(track: _rows[i].track),
                    ],
                  ),
                  onTap: () => playCollection(tracks, _rows[i].track),
                  onLongPress: () => showTrackActions(context, _rows[i].track),
                ),
            ],
          ),
      ],
    );
  }
}
