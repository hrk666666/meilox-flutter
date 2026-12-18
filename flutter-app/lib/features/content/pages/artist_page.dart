part of '../content_pages.dart';

class ArtistPage extends StatefulWidget {
  const ArtistPage({super.key, this.id});

  /// Explicit artist id from the route; 0 falls back to the last opened one.
  final int? id;

  @override
  State<ArtistPage> createState() => _ArtistPageState();
}

class _ArtistPageState extends State<ArtistPage> {
  late Future<LoadState<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final id = (widget.id ?? 0) > 0
        ? widget.id!
        : _store.i('content.artistId', 6452);
    _future = _repo.artist(id);
  }

  List<Track> _hotSongs(Map<String, dynamic> body) {
    final songs = (body['hotSongs'] as List?) ?? const [];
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
          Color(0xFF1F7A5E),
          Color(0xFF3FBF9A),
          Color(0xFF0E4A38),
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
            title: '歌手',
            children: (context, collapse) => const [
              MeiStateView(kind: MeiStateKind.loading),
            ],
          );
        }
        if (state is LoadError<Map<String, dynamic>>) {
          return GlassListPage(
            title: '歌手',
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
        final artist =
            (body['artist'] as Map?)?.cast<String, dynamic>() ?? const {};
        final tracks = _hotSongs(body);
        final name = (artist['name'] ?? '歌手') as String;
        final brief = (artist['briefDesc'] ?? '') as String;
        final pic = (artist['cover'] ?? artist['img1v1Url'] ?? '') as String;
        final albums = ((artist['albumSize'] as num?)?.toInt() ?? 0);
        final musicNum =
            ((artist['musicSize'] as num?)?.toInt() ?? tracks.length);
        return GlassListPage(
          title: name,
          onRefresh: () async => setState(_load),
          verticalSpacing: 0,
          children: (context, collapse) => [
            Padding(
              padding: const EdgeInsets.fromLTRB(T.pageH, 8, T.pageH, 10),
              child: Column(
                children: [
                  Row(
                    children: [
                      ClipOval(
                        child: SizedBox(
                          width: 92,
                          height: 92,
                          child: Artwork(
                            palette: const Palette(
                              Color(0xFF1F7A5E),
                              Color(0xFF3FBF9A),
                              Color(0xFF0E4A38),
                            ),
                            glyph: name,
                            imageUrl: pic.isEmpty ? null : '$pic?param=200y200',
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: T
                                  .sectionOf(context)
                                  .copyWith(fontSize: 24),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '单曲 $musicNum · 专辑 $albums',
                              style: T.rowSubtitleOf(context),
                            ),
                            if (brief.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  brief,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: T.footerHintOf(context),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _PillButton(
                          icon: SfSymbols.personFill,
                          label: '关注',
                          onTap: () => showInfoDialog(
                            context,
                            title: '关注',
                            message: '已关注 $name',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _PillButton(
                          icon: SfSymbols.infoCircle,
                          label: '歌手信息',
                          onTap: () => go(context, 'artist-info'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _PillButton(
                          icon: SfSymbols.musicNoteList,
                          label: '歌曲',
                          onTap: () => go(context, 'artist-songs'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            MeiGroup(
              title: '热门歌曲',
              children: [
                for (var i = 0; i < tracks.length && i < 20; i++)
                  MeiTrackRow(
                    track: tracks[i],
                    index: i + 1,
                    onTap: () {
                      playTrack(tracks[i], autoplay: true);
                      openPlayer(context);
                    },
                  ),
              ],
            ),
            MeiGroup(
              title: '专辑',
              children: [
                MeiRow(
                  title: '全部专辑',
                  subtitle: '$albums 张专辑',
                  icon: SfSymbols.rectangleStack,
                  onTap: () => go(context, 'artist-albums'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// artist-info — 歌手信息
// ---------------------------------------------------------------------------
