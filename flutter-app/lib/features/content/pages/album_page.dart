part of '../content_pages.dart';

class AlbumPage extends StatefulWidget {
  const AlbumPage({super.key, this.id});

  /// Explicit album id from the route; 0 falls back to the last opened one.
  final int? id;

  @override
  State<AlbumPage> createState() => _AlbumPageState();
}

class _AlbumPageState extends State<AlbumPage> {
  late Future<LoadState<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final id = (widget.id ?? 0) > 0
        ? widget.id!
        : _store.i('content.albumId', 258609070);
    _future = _repo.album(id);
  }

  List<Track> _tracksFrom(Map<String, dynamic> body) {
    final songs = (body['songs'] as List?) ?? const [];
    return songs.whereType<Map>().map((m) {
      final map = m.cast<String, dynamic>();
      final artists = ((map['ar'] ?? map['artists']) as List? ?? const [])
          .whereType<Map>()
          .map((a) => (a['name'] ?? '').toString())
          .join(' / ');
      final al = (map['al'] ?? map['album']) as Map? ?? const {};
      final id = (map['id'] as num?)?.toInt() ?? 0;
      final title = (map['name'] ?? '').toString();
      return Track(
        id: id,
        title: title,
        artist: artists,
        album: (al['name'] ?? '').toString(),
        palette: const Palette(
          Color(0xFF5B4E8C),
          Color(0xFF9B8AD0),
          Color(0xFF2A1F4A),
        ),
        glyph: '',
        artworkUrl: (al['picUrl'] ?? '') as String?,
        duration: Duration(
          milliseconds: ((map['dt'] ?? map['duration'] ?? 0) as num).toInt(),
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LoadState<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snap) {
        final state = snap.data;
        if (state == null || state is LoadLoading) {
          return GlassListPage(
            title: '专辑',
            children: (context, collapse) => const [
              MeiStateView(kind: MeiStateKind.loading),
            ],
          );
        }
        if (state is LoadError<Map<String, dynamic>>) {
          return GlassListPage(
            title: '专辑',
            children: (context, collapse) => [
              MeiStateView(
                kind: MeiStateKind.error,
                message: '加载失败：${state.message}',
                onRetry: () => setState(_load),
              ),
            ],
          );
        }
        final body = state is LoadData<Map<String, dynamic>>
            ? state.value
            : <String, dynamic>{};
        final album =
            (body['album'] as Map?)?.cast<String, dynamic>() ?? const {};
        final tracks = _tracksFrom(body);
        final name = (album['name'] ?? '专辑') as String;
        final artistMap = album['artist'] as Map?;
        final artist = (artistMap?['name'] ?? '') as String;
        final artistId = (artistMap?['id'] as num?)?.toInt() ?? 0;
        final pic = ((album['picUrl'] ?? album['blurPicUrl'] ?? '') as String);
        final desc = (album['description'] ?? '') as String;
        final publish = (album['publishTime'] as num?)?.toInt() ?? 0;
        final date = publish > 0
            ? DateTime.fromMillisecondsSinceEpoch(publish)
                  .toIso8601String()
                  .substring(0, 10)
            : '';
        return GlassListPage(
          title: name,
          onRefresh: () async => setState(_load),
          verticalSpacing: 0,
          children: (context, collapse) => [
            Padding(
              padding: const EdgeInsets.fromLTRB(T.pageH, 8, T.pageH, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 136,
                    height: 136,
                    child: Artwork(
                      palette: const Palette(
                        Color(0xFF5B4E8C),
                        Color(0xFF9B8AD0),
                        Color(0xFF2A1F4A),
                      ),
                      glyph: '专辑',
                      imageUrl: pic.isEmpty ? null : '$pic?param=300y300',
                      radius: 14,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: T.sectionOf(context).copyWith(fontSize: 20),
                        ),
                        const SizedBox(height: 4),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: artistId <= 0
                              ? null
                              : () {
                                  _store.set('content.artistId', artistId);
                                  go(context, 'artist');
                                },
                          child: Text(
                            artist,
                            style: T.rowSubtitleOf(context).copyWith(
                              color: artistId > 0
                                  ? T.accentOf(context)
                                  : T.rowSubtitleOf(context).color,
                            ),
                          ),
                        ),
                        if (date.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              '$date · ${tracks.length} 首',
                              style: T.footerHintOf(context),
                            ),
                          ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            _PillButton(
                              icon: SfSymbols.playFill,
                              label: '播放全部',
                              primary: true,
                              onTap: () {
                                if (tracks.isEmpty) return;
                                playTrack(tracks.first, autoplay: true);
                                openPlayer(context);
                              },
                            ),
                            const SizedBox(width: 8),
                            _PillButton(
                              icon: SfSymbols.heart,
                              label: '收藏',
                              onTap: () => showInfoDialog(
                                context,
                                title: '收藏专辑',
                                message: '已收藏「$name」。',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (desc.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(T.pageH + 4, 0, T.pageH, 8),
                child: Text(
                  desc,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: T.footerHintOf(context),
                ),
              ),
            if (tracks.isEmpty)
              const MeiStateView(kind: MeiStateKind.empty, message: '专辑暂无歌曲')
            else
              WeiGroupedTracks(tracks: tracks, numbered: true),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// artist — 歌手
// ---------------------------------------------------------------------------
