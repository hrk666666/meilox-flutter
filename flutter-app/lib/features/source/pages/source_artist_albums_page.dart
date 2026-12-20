part of '../source_pages.dart';

class SourceArtistAlbumsPage extends StatefulWidget {
  const SourceArtistAlbumsPage({super.key});

  @override
  State<SourceArtistAlbumsPage> createState() => _SourceArtistAlbumsPageState();
}

class _SourceArtistAlbumsPageState extends State<SourceArtistAlbumsPage> {
  late final Future<Map<String, dynamic>> _future = _load();

  Future<Map<String, dynamic>> _load() async {
    try {
      final state = await _repo.artist(_s.i('content.artistId', 6452));
      if (state is LoadData<Map<String, dynamic>>) return state.value;
      return <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '歌手专辑',
      children: (context, collapse) => [
        FutureBuilder<Map<String, dynamic>>(
          future: _future,
          builder: (context, snap) {
            if (!snap.hasData) {
              return const MeiStateView(kind: MeiStateKind.loading);
            }
            final body = snap.data!;
            final artist = (body['artist'] as Map?)?.cast<String, dynamic>() ?? const {};
            final albums = ((body['hotAlbums'] as List?) ??
                    (body['albums'] as List?) ??
                    const [])
                .whereType<Map>()
                .toList();
            final name = (artist['name'] ?? '歌手') as String;
            if (albums.isEmpty) {
              return const MeiStateView(kind: MeiStateKind.empty, message: '暂无专辑');
            }
            return MeiGroup(
              title: '$name 的专辑',
              children: [
                for (final raw in albums)
                  MeiRow(
                    title: (raw['name'] ?? '').toString(),
                    subtitle: (raw['publishTime'] != null)
                        ? DateTime.fromMillisecondsSinceEpoch(
                                (raw['publishTime'] as num).toInt())
                            .toIso8601String()
                            .substring(0, 10)
                        : '',
                    leading: SizedBox(
                      width: 48,
                      height: 48,
                      child: Artwork(
                        palette: const Palette(Color(0xFF5B4E8C), Color(0xFF9B8AD0), Color(0xFF2A1F4A)),
                        glyph: '',
                        imageUrl: (raw['picUrl'] ?? '') as String?,
                        radius: 8,
                      ),
                    ),
                    onTap: () {
                      final id = (raw['id'] as num?)?.toInt() ?? 0;
                      if (id > 0) {
                        _s.set('content.albumId', id);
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
// source/account — 音源账号
// ---------------------------------------------------------------------------
