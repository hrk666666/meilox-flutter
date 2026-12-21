part of '../content_pages.dart';

class SongWikiPage extends StatefulWidget {
  const SongWikiPage({super.key, this.songId});
  final int? songId;

  @override
  State<SongWikiPage> createState() => _SongWikiPageState();
}

class _SongWikiPageState extends State<SongWikiPage> {
  late final int songId = widget.songId ?? currentTrack.value.id;
  Map? wiki;
  bool failed = false;
  int request = 0;
  int? loadingSong;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final ticket = ++request;
    setState(() => failed = false);
    try {
      final result = songId <= 0
          ? const <String, dynamic>{}
          : await NeteaseSocial.invoke('songWiki', {'songId': '$songId'});
      if (mounted && ticket == request) setState(() => wiki = result as Map);
    } catch (_) {
      if (mounted && ticket == request) setState(() => failed = true);
    }
  }

  Future<void> _play(int id) async {
    if (loadingSong != null) return;
    setState(() => loadingSong = id);
    try {
      final songs = await _repo.client.songDetail([id]);
      final song = songs.firstWhere((t) => t.id == id);
      if (mounted) playTrack(song, autoplay: true);
    } catch (_) {
      if (mounted) {
        showInfoDialog(context, title: '无法播放', message: '未能获取歌曲信息，请稍后再试。');
      }
    } finally {
      if (mounted) setState(() => loadingSong = null);
    }
  }

  Widget _section(String title, List<Widget> rows) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
            child: Text(
              title,
              style: T
                  .songTitleOf(context)
                  .copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        MeiCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, row) in rows.indexed) ...[
                if (i > 0) const GlassDivider(indent: 0, endIndent: 0),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: row,
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );

  Widget _text(Object? title, Object? value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (title != null && '$title'.isNotEmpty)
        Text('$title', style: T.rowSubtitleOf(context)),
      if (value != null) Text('$value', style: T.bodyOf(context)),
    ],
  );

  Widget _media(Map item, {required bool playlist}) {
    final id = int.tryParse('${item['id']}');
    final url = item['artworkUrl']?.toString();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: id == null
          ? null
          : () {
              if (playlist) {
                Navigator.of(context).pushNamed('playlist', arguments: id);
              } else {
                _play(id);
              }
            },
      child: Row(
        children: [
          SizedBox.square(
            dimension: 48,
            child: Artwork(
              palette: emptyTrack.palette,
              glyph: '',
              imageUrl: url,
              radius: 8,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item['title'] ?? ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: T.bodyOf(context),
                ),
                Text(
                  playlist
                      ? '${item['playCount'] ?? 0} 次播放'
                      : [
                          item['artist'],
                          item['note'],
                        ].whereType<String>().join(' · '),
                  style: T.rowSubtitleOf(context),
                ),
              ],
            ),
          ),
          if (!playlist && loadingSong == id)
            const CupertinoActivityIndicator()
          else
            SfIcon(
              SfSymbol(playlist ? 'chevron.forward' : 'play.fill'),
              size: 16,
              color: T.accentOf(context),
            ),
        ],
      ),
    );
  }

  List<Widget> _sections() {
    if (failed) {
      return [
        Padding(
          padding: const EdgeInsets.all(24),
          child: MeiButton(label: '加载失败，重试', onTap: _load),
        ),
      ];
    }
    if (wiki == null) {
      return [const Center(child: CupertinoActivityIndicator())];
    }
    List<Map> items(String key) =>
        (wiki![key] as List? ?? const []).whereType<Map>().toList();
    final memories = items('memories'),
        tags = items('tagGroups'),
        attributes = items('attributes'),
        reviews = items('reviews'),
        songs = items('similarSongs'),
        playlists = items('relatedPlaylists');
    final url = wiki!['contributionUrl'];
    final sections = <Widget>[
      if (memories.isNotEmpty)
        _section('回忆坐标', [
          for (final m in memories)
            _text(
              m['kind'] == 'FirstListen' ? '第一次听' : '累计播放',
              [
                m['date'],
                if (m['playCount'] != null) '${m['playCount']} 次',
                if (m['durationMinutes'] != null) '${m['durationMinutes']} 分钟',
                m['text'],
              ].whereType<String>().join(' · '),
            ),
        ]),
      if (tags.isNotEmpty)
        _section('歌曲标签', [
          for (final t in tags)
            _text(t['title'] ?? '基础信息', (t['values'] as List).join('、')),
        ]),
      if (attributes.isNotEmpty)
        _section('基础信息', [
          for (final a in attributes) _text(a['title'], a['value']),
        ]),
      for (final group in items('associationGroups'))
        _section(group['title'] ?? '关联资料', [
          for (final d in (group['details'] as List).whereType<Map>())
            _text(
              d['title'],
              [d['subtitle'], d['body']].whereType<String>().join('\n'),
            ),
        ]),
      if (reviews.isNotEmpty)
        _section('精选乐评', [
          for (final r in reviews) _text(r['attribution'], r['body']),
        ]),
      if (songs.isNotEmpty)
        _section('相似歌曲', [for (final s in songs) _media(s, playlist: false)]),
      if (playlists.isNotEmpty)
        _section('相关歌单', [
          for (final p in playlists) _media(p, playlist: true),
        ]),
      if (url is String && url.startsWith('https://'))
        MeiButton(
          label: '参与百科共建',
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: url));
            if (mounted) {
              showInfoDialog(context, title: '共建链接已复制', message: '请在浏览器中打开链接。');
            }
          },
        ),
    ];
    if (sections.isEmpty) {
      return [
        _section('', [
          Column(
            children: [
              SfIcon(SfSymbols.book, size: 42, color: T.tertiaryOf(context)),
              const SizedBox(height: 10),
              Text(
                '暂无百科资料',
                style: T
                    .songTitleOf(context)
                    .copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text('这首歌曲暂时还没有可展示的百科内容。', style: T.rowSubtitleOf(context)),
            ],
          ),
        ]),
      ];
    }
    return sections;
  }

  @override
  Widget build(BuildContext context) => GlassListPage(
    title: '歌曲百科',
    onRefresh: _load,
    children: (_, collapse) => _sections(),
  );
}
