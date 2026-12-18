import 'package:cupertino_ui/cupertino_ui.dart';

import '../../domain/models.dart';
import '../tokens/tokens.dart';
import '../surfaces/artwork.dart';
import '../icons/sf_icon.dart';

/// A single song row, 64 tall, hairline separator inset by 72.
class SongTile extends StatelessWidget {
  const SongTile({
    super.key,
    required this.track,
    this.onTap,
    this.trailing,
    this.leading,
    this.onLongPress,
    this.onMore,
    this.showSeparator = true,
  });

  final Track track;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onMore;
  final Widget? trailing;
  final Widget? leading;
  final bool showSeparator;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onLongPress: onLongPress,
      child: SizedBox(
        height: T.rowH,
        child: Column(
          children: [
            Expanded(
              child: Row(
                children: [
                  ?leading,
                  SizedBox(
                    width: T.tileCover,
                    height: T.tileCover,
                    child: Artwork(
                      palette: track.palette,
                      glyph: track.glyph,
                      imageUrl: track.artworkUrl,
                      radius: T.rTileCover,
                      glyphStyle: TextStyle(
                        fontFamily: T.font,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFFFFFFF).withValues(alpha: 0.9),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: T.songTitleOf(context),
                        ),
                        SizedBox(height: 2),
                        Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: T.songArtistOf(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  trailing ??
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(44, 44),
                        onPressed: onMore ?? onLongPress,
                        child: SfIcon(
                          SfSymbols.ellipsis,
                          size: 20,
                          color: T.secondaryOf(context),
                        ),
                      ),
                ],
              ),
            ),
            if (showSeparator)
              Padding(
                padding: const EdgeInsets.only(left: 64),
                child: Container(height: 0.5, color: T.separatorOf(context)),
              ),
          ],
        ),
      ),
    );
  }
}

/// Floating glass mini player, 56 tall, capsule.
