import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../api/music_repository.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models.dart';

/// Two-column grid of playlists (feed `GRID` section).
class GridSection extends StatelessWidget {
  const GridSection({
    super.key,
    required this.future,
    required this.onOpenPlaylist,
  });

  final Future<LoadState<List<Playlist>>> future;
  final void Function(int id) onOpenPlaylist;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LoadState<List<Playlist>>>(
      future: future,
      builder: (context, snapshot) {
        final state = snapshot.data;
        if (state is! LoadData<List<Playlist>>) return const SizedBox.shrink();
        final items = state.value.take(6).toList();
        if (items.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: T.pageH),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: items.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 1.32,
            ),
            itemBuilder: (_, i) {
              final p = items[i];
              return MeiCard(
                padding: EdgeInsets.zero,
                onTap: () => onOpenPlaylist(p.id),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Artwork(
                      palette: p.palette,
                      glyph: p.glyph,
                      radius: T.rCompact,
                      imageUrl: p.coverUrl,
                    ),
                    Positioned(
                      left: 10,
                      right: 10,
                      bottom: 10,
                      child: Text(
                        p.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: T.font,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFFFFFFF),
                          shadows: const [
                            Shadow(color: Color(0x99000000), blurRadius: 8),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}
