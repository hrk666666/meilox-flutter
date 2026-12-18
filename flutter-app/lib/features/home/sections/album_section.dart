import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../api/music_repository.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models.dart';

/// Horizontal rail of new album releases. Tapping opens the album page with
/// the id passed as the route argument.
class AlbumSection extends StatelessWidget {
  const AlbumSection({
    super.key,
    required this.future,
    required this.onOpenAlbum,
    this.height = 200,
  });

  final Future<LoadState<List<Playlist>>> future;
  final void Function(int id) onOpenAlbum;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: FutureBuilder<LoadState<List<Playlist>>>(
        future: future,
        builder: (context, snapshot) {
          final state = snapshot.data;
          if (state is! LoadData<List<Playlist>>) return const SizedBox.shrink();
          final albums = state.value;
          if (albums.isEmpty) return const SizedBox.shrink();
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: T.pageH),
            itemCount: albums.length,
            separatorBuilder: (_, _) => const SizedBox(width: T.playlistSpacing),
            itemBuilder: (_, i) => PlaylistTile(
              playlist: albums[i],
              onTap: () => onOpenAlbum(albums[i].id),
            ),
          );
        },
      ),
    );
  }
}
