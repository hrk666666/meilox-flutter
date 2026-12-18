part of '../content_pages.dart';

class ArtistAlbumsPage extends StatefulWidget {
  const ArtistAlbumsPage({super.key});

  @override
  State<ArtistAlbumsPage> createState() => _ArtistAlbumsPageState();
}

class _ArtistAlbumsPageState extends State<ArtistAlbumsPage> {
  late Future<LoadState<Map<String, dynamic>>> _future = _load();

  Future<LoadState<Map<String, dynamic>>> _load() =>
      _repo.artist(_store.i('content.artistId', 6452));

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '歌手专辑',
      onRefresh: () async => setState(() => _future = _load()),
      children: (context, collapse) => [
        FutureBuilder<LoadState<Map<String, dynamic>>>(
          future: _future,
          builder: (context, snap) {
            final state = snap.data;
            if (state == null || state is LoadLoading) {
              return const MeiStateView(kind: MeiStateKind.loading);
            }
            if (state is LoadError<Map<String, dynamic>>) {
              return MeiStateView(
                kind: MeiStateKind.error,
                message: state.message,
                onRetry: () => setState(() => _future = _load()),
              );
            }
            final body = state is LoadData<Map<String, dynamic>>
                ? state.value
                : <String, dynamic>{};
            final artist =
                (body['artist'] as Map?)?.cast<String, dynamic>() ?? const {};
            final hot =
                ((body['hotAlbums'] as List?) ??
                (body['albums'] as List?) ??
                const []);
            if (hot.isEmpty) {
              return MeiGroup(
                children: [
                  MeiRow(
                    title: '全部专辑',
                    subtitle: '${artist['albumSize'] ?? 0} 张专辑',
                    icon: SfSymbols.rectangleStack,
                    onTap: () => go(context, 'album'),
                  ),
                ],
              );
            }
            return MeiGroup(
              children: [
                for (final raw in hot.whereType<Map>())
                  MeiRow(
                    title: (raw['name'] ?? '').toString(),
                    subtitle: (raw['publishTime'] != null)
                        ? DateTime.fromMillisecondsSinceEpoch(
                            (raw['publishTime'] as num).toInt(),
                          ).toIso8601String().substring(0, 10)
                        : '',
                    leading: SizedBox(
                      width: 48,
                      height: 48,
                      child: Artwork(
                        palette: const Palette(
                          Color(0xFF5B4E8C),
                          Color(0xFF9B8AD0),
                          Color(0xFF2A1F4A),
                        ),
                        glyph: '',
                        imageUrl: (raw['picUrl'] ?? '') as String?,
                        radius: 8,
                      ),
                    ),
                    onTap: () {
                      final id = (raw['id'] as num?)?.toInt() ?? 0;
                      if (id > 0) {
                        _store.set('content.albumId', id);
                        go(context, 'album');
                      }
                    },
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// everyday — 每日推荐
// ---------------------------------------------------------------------------
