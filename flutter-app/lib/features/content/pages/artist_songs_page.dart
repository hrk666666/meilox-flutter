part of '../content_pages.dart';

class ArtistSongsPage extends StatefulWidget {
  const ArtistSongsPage({super.key});

  @override
  State<ArtistSongsPage> createState() => _ArtistSongsPageState();
}

class _ArtistSongsPageState extends State<ArtistSongsPage> {
  late Future<LoadState<List<Track>>> _future = _load();

  Future<LoadState<List<Track>>> _load() async {
    try {
      final tracks = await _repo.client.artistSongs(
        _store.i('content.artistId', 6452),
        limit: 50,
      );
      if (tracks.isEmpty) return const LoadEmpty();
      return LoadData(tracks);
    } catch (e) {
      return LoadError('$e', retry: _load);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '歌手歌曲',
      onRefresh: () async => setState(() => _future = _load()),
      children: (context, collapse) => [
        FutureBuilder<LoadState<List<Track>>>(
          future: _future,
          builder: (context, snap) {
            final state = snap.data;
            if (state == null || state is LoadLoading) {
              return const MeiStateView(kind: MeiStateKind.loading);
            }
            if (state is LoadError<List<Track>>) {
              return MeiStateView(
                kind: MeiStateKind.error,
                message: state.message,
                onRetry: () => setState(() => _future = _load()),
              );
            }
            final tracks = state is LoadData<List<Track>>
                ? state.value
                : <Track>[];
            if (tracks.isEmpty) {
              return const MeiStateView(
                kind: MeiStateKind.empty,
                message: '暂无歌曲',
              );
            }
            return WeiGroupedTracks(tracks: tracks, numbered: true);
          },
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// artist-albums — 歌手专辑
// ---------------------------------------------------------------------------
