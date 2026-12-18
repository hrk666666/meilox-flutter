import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../design_system/design_system.dart';
import '../../../domain/models.dart';
import '../../../api/music_repository.dart';

/// The playlist rail: square covers in a horizontal list, tapping opens the
/// playlist page for that id.
class PlaylistSection extends StatelessWidget {
  const PlaylistSection({
    super.key,
    required this.future,
    required this.onOpenPlaylist,
    this.height = 200,
  });

  final Future<LoadState<List<Playlist>>> future;
  final void Function(Playlist playlist) onOpenPlaylist;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: FutureBuilder<LoadState<List<Playlist>>>(
        future: future,
        builder: (context, snapshot) {
          final state = snapshot.data;
          if (state == null) return const SizedBox.shrink();
          if (state is LoadError<List<Playlist>>) {
            return Center(
              child: Text(state.message, style: T.captionOf(context)),
            );
          }
          final playlists =
              state is LoadData<List<Playlist>> ? state.value : <Playlist>[];
          if (playlists.isEmpty) return const SizedBox.shrink();
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: T.pageH),
            itemCount: playlists.length,
            separatorBuilder: (_, _) =>
                const SizedBox(width: T.playlistSpacing),
            itemBuilder: (_, i) => PlaylistTile(
              playlist: playlists[i],
              onTap: () => onOpenPlaylist(playlists[i]),
            ),
          );
        },
      ),
    );
  }
}
