import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';

import '../../domain/models.dart';
import '../tokens/tokens.dart';
import 'artwork_network.dart';

/// Album art.
///
/// When a cover URL is available the real image is shown — that is what the
/// original app displays. When it is not (the bundled sample data), a
/// generated gradient stands in.
class Artwork extends StatelessWidget {
  const Artwork({
    super.key,
    required this.palette,
    required this.glyph,
    this.radius = 0,
    this.glyphStyle,
    this.showGlyph = true,
    this.imageUrl,
    this.fit = BoxFit.cover,
  });

  final Palette palette;
  final String glyph;
  final double radius;
  final TextStyle? glyphStyle;
  final bool showGlyph;

  /// The real cover image, when the track came from the service.
  final String? imageUrl;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final c = palette.c ?? palette.a;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [palette.a, palette.b],
              ),
            ),
          ),
          // Soft light blobs to fake photographic depth.
          Positioned(
            left: -30,
            top: -20,
            child: _Blob(color: c.withValues(alpha: 0.55), size: 140, blur: 46),
          ),
          Positioned(
            right: -24,
            bottom: 24,
            child: _Blob(
              color: const Color(0xFFFFFFFF).withValues(alpha: 0.42),
              size: 120,
              blur: 40,
            ),
          ),
          Positioned(
            left: 24,
            bottom: -30,
            child: _Blob(
              color: palette.a.withValues(alpha: 0.6),
              size: 100,
              blur: 34,
            ),
          ),
          if (imageUrl != null && imageUrl!.isNotEmpty)
            Positioned.fill(
              child: artworkNetworkImage(imageUrl!, fit: fit),
            ),
          if (showGlyph && (imageUrl == null || imageUrl!.isEmpty))
            Center(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Text(
                  glyph,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style:
                      glyphStyle ??
                      TextStyle(
                        fontFamily: T.font,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: const Color(0xFFFFFFFF).withValues(alpha: 0.92),
                        shadows: const [
                          Shadow(color: Color(0x33000000), blurRadius: 12),
                        ],
                      ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.color, required this.size, required this.blur});
  final Color color;
  final double size;
  final double blur;

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}
