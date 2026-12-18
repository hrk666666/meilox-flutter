import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../api/music_repository.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models.dart';

/// Horizontal rail of hot artists with circular artwork.
class ArtistSection extends StatelessWidget {
  const ArtistSection({
    super.key,
    required this.future,
    required this.onOpenArtist,
    this.height = 168,
  });

  final Future<LoadState<List<Artist>>> future;
  final void Function(int id) onOpenArtist;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: FutureBuilder<LoadState<List<Artist>>>(
        future: future,
        builder: (context, snapshot) {
          final state = snapshot.data;
          if (state is! LoadData<List<Artist>>) return const SizedBox.shrink();
          final artists = state.value;
          if (artists.isEmpty) return const SizedBox.shrink();
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: T.pageH),
            itemCount: artists.length,
            separatorBuilder: (_, _) => const SizedBox(width: 18),
            itemBuilder: (_, i) {
              final artist = artists[i];
              return GestureDetector(
                onTap: () => onOpenArtist(artist.id),
                behavior: HitTestBehavior.opaque,
                child: SizedBox(
                  width: 104,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 96,
                        height: 96,
                        child: Artwork(
                          palette: artist.palette,
                          glyph: artist.name.isEmpty ? '♪' : artist.name[0],
                          radius: 48,
                          imageUrl: artist.avatarUrl,
                          glyphStyle: TextStyle(
                            fontFamily: T.font,
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFFFFFFF).withValues(alpha: 0.9),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        artist.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: T.coverTitleOf(context),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        artist.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: T.coverSubOf(context),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
