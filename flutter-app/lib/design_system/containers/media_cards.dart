import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';

import '../../domain/models.dart';
import '../tokens/tokens.dart';
import '../surfaces/artwork.dart';

/// The large recommendation card on the home feed.
///
/// The reference builds this as a 225pt clear artwork on top of a 75pt
/// *reflection* of the same artwork, blurred with a progressive backdrop
/// blur (`RecommendCard.kt` in MeiloX). It is not an information bar.
///
/// The card's total height is `PortraitRecommendCardHeight` = 300: the clear
/// artwork takes 225 and the reflection band the remaining 75. Every band is
/// positioned explicitly so the rail's constraints cannot compress it.
class HeroTile extends StatelessWidget {
  const HeroTile({
    super.key,
    required this.card,
    this.onTap,
    this.width = T.heroW,
    this.height = T.heroH,
  });

  final HeroCard card;
  final VoidCallback? onTap;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    // PortraitRecommendCardWidth = 225, PortraitRecommendCardHeight = 300.
    final clear = width;
    final reflection = height - clear;

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(T.rHero),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // The clear artwork, occupying the top band.
              SizedBox(
                width: width,
                height: clear,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Artwork(
                      palette: card.palette,
                      glyph: '',
                      showGlyph: false,
                      imageUrl: card.imageUrl,
                    ),
                    // The artwork's own title, printed over it when there is
                    // no real cover image.
                    if ((card.imageUrl == null || card.imageUrl!.isEmpty) &&
                        card.art.isNotEmpty)
                      Positioned(
                        top: clear * 0.34,
                        left: 12,
                        right: 12,
                        child: Text(
                          card.art,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: T.font,
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFFFFFFF)
                                .withValues(alpha: 0.95),
                            shadows: const [
                              Shadow(color: Color(0x55000000), blurRadius: 14),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // The reflection band: the artwork mirrored, with the blur
              // growing towards the bottom, and the caption over it.
              SizedBox(
                width: width,
                height: reflection,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRect(
                      child: _ProgressiveReflection(
                        height: clear,
                        bandHeight: reflection,
                        width: width,
                        child: Artwork(
                          palette: card.palette,
                          glyph: '',
                          showGlyph: false,
                          imageUrl: card.imageUrl,
                        ),
                      ),
                    ),
                    // RecommendCard.kt:139-155 — vertical scrim from
                    // transparent (top of reflection) to black 30% at the
                    // bottom, so the caption stays legible over any artwork.
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                const Color(0x00000000),
                                const Color(0x4D000000),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: _HeroCaption(card: card),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The caption printed over the reflection.
class _HeroCaption extends StatelessWidget {
  const _HeroCaption({required this.card});

  final HeroCard card;

  @override
  Widget build(BuildContext context) {
    final desc = card.subtitle.isNotEmpty ? card.subtitle : card.kind;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (desc.isNotEmpty || (card.iconUrl?.isNotEmpty ?? false))
            Row(
              children: [
                if (card.iconUrl?.isNotEmpty ?? false)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: SizedBox(
                      width: 14,
                      height: 14,
                      child: Artwork(
                        palette: card.palette,
                        glyph: '',
                        imageUrl: card.iconUrl,
                      ),
                    ),
                  ),
                Expanded(
                  child: Text(
                    desc,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: T
                        .heroSubOf(context)
                        .copyWith(fontSize: 12, color: const Color(0xCCFFFFFF)),
                  ),
                ),
              ],
            ),
          Text(
            card.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: T
                .heroTitleOf(context)
                .copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFFFFFFF),
                ),
          ),
        ],
      ),
    );
  }
}

/// A mirrored image whose blur increases towards the bottom.
///
/// The reference uses a progressive backdrop blur. The glass library
/// implements that with a fragment shader, which needs a GPU; this version
/// uses the same visual contract with a plain `ImageFilter` so it renders
/// everywhere.
///
/// The band shows the artwork's lower strip, mirrored. It is divided into
/// slices whose blur grows towards the bottom.
class _ProgressiveReflection extends StatelessWidget {
  const _ProgressiveReflection({
    required this.child,
    required this.height,
    required this.bandHeight,
    required this.width,
  });

  final Widget child;

  /// The artwork's height.
  final double height;

  /// The visible band's height — the artwork's lower strip.
  final double bandHeight;

  final double width;
  static const double maxSigma = 26;
  static const int slices = 6;

  @override
  Widget build(BuildContext context) {
    final sliceHeight = bandHeight / slices;

    // Mirror about the artwork's bottom edge: the flip sends the artwork's
    // bottom to the top of the band, and the shift brings it back into
    // view. Written as an explicit matrix because a `Transform` with an
    // alignment flips about that anchor and pushes the content out of the
    // parent's box.
    // The matrix order matters: `Matrix4`'s cascade multiplies on the right,
    // so the translation has to be applied *before* the flip in source order
    // to yield `T * S`. The result maps the artwork's bottom edge to the
    // band's top and its top edge to the band's bottom.
    // Each slice is a window of `sliceHeight` onto the mirrored artwork.
    // The artwork must keep its full height inside that window, so it is
    // placed in an `OverflowBox` — otherwise the slice's tight height would
    // squeeze it and the flip would land outside the band.
    Widget flipped() => Transform(
      // The matrix order matters: `Matrix4`'s cascade multiplies on the
      // right, so the translation is applied first in source order to yield
      // `T * S`. The result maps the artwork's bottom edge to the band's top
      // and its top edge to the band's bottom.
      transform: Matrix4.identity()
        ..translateByDouble(0, height, 0, 1)
        ..scaleByDouble(1.0, -1.0, 1.0, 1.0),
      child: OverflowBox(
        alignment: Alignment.topCenter,
        minWidth: width,
        maxWidth: width,
        minHeight: height,
        maxHeight: height,
        child: SizedBox(width: width, height: height, child: child),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < slices; i++)
          SizedBox(
            width: width,
            height: sliceHeight,
            // Each slice shows only its own part of the mirrored artwork, and
            // is blurred by a sigma that grows with the slice index, matching
            // the upstream progressive backdrop blur (sigma = max(r/2, 1)).
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(
                sigmaX: maxSigma * _curve(i),
                sigmaY: maxSigma * _curve(i),
                tileMode: TileMode.clamp,
              ),
              child: ClipRect(
                child: Transform.translate(
                  offset: Offset(0, -i * sliceHeight),
                  child: flipped(),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// Blur growth curve: light at the seam with the artwork, heavy at the
  /// bottom of the reflection.
  double _curve(int i) {
    if (slices <= 1) return 0;
    final t = i / (slices - 1);
    return 0.12 + 0.88 * t * t;
  }
}

/// The portrait playlist tile used in the horizontal rails (150 wide).
class PlaylistTile extends StatelessWidget {
  const PlaylistTile({
    super.key,
    required this.playlist,
    this.onTap,
    this.width = T.coverRail,
    this.titleLines = 1,
    this.coverCaption = '',
  });

  final Playlist playlist;
  final VoidCallback? onTap;
  final double width;
  final int titleLines;
  final String coverCaption;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: width,
              height: width,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Artwork(
                    palette: playlist.palette,
                    glyph: playlist.glyph,
                    radius: T.rCover,
                    imageUrl: playlist.coverUrl,
                    glyphStyle: TextStyle(
                      fontFamily: T.font,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFFFFFFF).withValues(alpha: 0.9),
                    ),
                  ),
                  if (coverCaption.isNotEmpty)
                    Positioned(
                      left: 8,
                      right: 8,
                      bottom: 8,
                      child: Text(
                        coverCaption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFFFFFFF),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          shadows: [
                            Shadow(color: Color(0xCC000000), blurRadius: 5),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              playlist.title,
              maxLines: titleLines,
              overflow: TextOverflow.ellipsis,
              style: T.coverTitleOf(context),
            ),
            const SizedBox(height: 1),
            Text(
              playlist.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: T.coverSubOf(context),
            ),
          ],
        ),
      ),
    );
  }
}
