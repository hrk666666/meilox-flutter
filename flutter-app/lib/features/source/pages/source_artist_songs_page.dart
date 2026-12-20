part of '../source_pages.dart';

class SourceArtistSongsPage extends StatefulWidget {
  const SourceArtistSongsPage({super.key});

  @override
  State<SourceArtistSongsPage> createState() => _SourceArtistSongsPageState();
}

class _SourceArtistSongsPageState extends State<SourceArtistSongsPage> {
  late final Future<List<Track>> _future = _load();

  Future<List<Track>> _load() async {
    try {
      return await _repo.client.artistSongs(_s.i('content.artistId', 6452), limit: 50);
    } catch (_) {
      return <Track>[];
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '歌手歌曲',
      children: (context, collapse) => [
        FutureBuilder<List<Track>>(
          future: _future,
          builder: (context, snap) {
            if (!snap.hasData) {
              return const MeiStateView(kind: MeiStateKind.loading);
            }
            final tracks = snap.data!;
            if (tracks.isEmpty) {
              return const MeiStateView(kind: MeiStateKind.error, message: '内容加载失败');
            }
            return MeiGroup(
              children: [
                for (var i = 0; i < tracks.length; i++)
                  MeiTrackRow(
                    track: tracks[i],
                    index: i + 1,
                    onTap: () {
                      playTrack(tracks[i], autoplay: true);
                      openPlayer(context);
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
// source/artist/albums — 音源歌手专辑
// ---------------------------------------------------------------------------
