part of '../content_pages.dart';

class ArtistInfoPage extends StatefulWidget {
  const ArtistInfoPage({super.key});

  @override
  State<ArtistInfoPage> createState() => _ArtistInfoPageState();
}

class _ArtistInfoPageState extends State<ArtistInfoPage> {
  late Future<LoadState<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _repo.artist(_store.i('content.artistId', 6452));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LoadState<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snap) {
        final state = snap.data;
        final body = state is LoadData<Map<String, dynamic>>
            ? state.value
            : null;
        final artist =
            (body?['artist'] as Map?)?.cast<String, dynamic>() ?? const {};
        final name = (artist['name'] ?? '歌手') as String;
        final brief = (artist['briefDesc'] ?? '') as String;
        final aliases =
            (artist['alias'] as List?)?.whereType<String>().toList() ??
            const <String>[];
        final trans =
            (artist['transNames'] as List?)?.whereType<String>().toList() ??
            const <String>[];
        final albumSize = ((artist['albumSize'] as num?)?.toInt() ?? 0);
        final musicSize = ((artist['musicSize'] as num?)?.toInt() ?? 0);
        final mvSize = ((artist['mvSize'] as num?)?.toInt() ?? 0);
        return GlassListPage(
          title: '$name · 歌手信息',
          children: (context, collapse) => [
            if (state is LoadLoading || state == null)
              const MeiStateView(kind: MeiStateKind.loading)
            else if (state is LoadError<Map<String, dynamic>>)
              MeiStateView(
                kind: MeiStateKind.error,
                message: state.message,
                onRetry: () => setState(() {
                  _future = _repo.artist(_store.i('content.artistId', 6452));
                }),
              )
            else ...[
              MeiGroup(
                title: '目录',
                children: [
                  MeiRow(
                    title: '歌手歌曲',
                    subtitle: '$musicSize 首单曲',
                    icon: SfSymbols.musicNoteList,
                    onTap: () => go(context, 'artist-songs'),
                  ),
                  MeiRow(
                    title: '歌手专辑',
                    subtitle: '$albumSize 张专辑',
                    icon: SfSymbols.rectangleStack,
                    onTap: () => go(context, 'artist-albums'),
                  ),
                  MeiRow(
                    title: 'MV',
                    subtitle: '$mvSize 个 MV',
                    icon: SfSymbols.playFill,
                    showDisclosure: false,
                  ),
                ],
              ),
              if (trans.isNotEmpty)
                MeiGroup(
                  title: '译名',
                  children: [
                    MeiRow(title: trans.join(' / '), showDisclosure: false),
                  ],
                ),
              if (aliases.isNotEmpty)
                MeiGroup(
                  title: '别名',
                  children: [
                    MeiRow(title: aliases.join(' / '), showDisclosure: false),
                  ],
                ),
              if (brief.isNotEmpty)
                MeiGroup(
                  title: '简介',
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        brief,
                        style: T
                            .bodyOf(context)
                            .copyWith(fontSize: 15, height: 1.45),
                      ),
                    ),
                  ],
                ),
            ],
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// artist-songs — 歌手歌曲
// ---------------------------------------------------------------------------
