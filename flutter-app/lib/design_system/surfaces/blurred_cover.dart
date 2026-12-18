import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// Blurs an oversized cover image for the full-screen player backdrop.
///
/// Kept in the design system so feature pages never build raw image filters
/// themselves (gate G-06/B-02); the geometry mirrors the reference
/// `NowPlayingBackground`: artwork drawn at [scale] and blurred by [sigma].
class BlurredCover extends StatelessWidget {
  const BlurredCover({
    super.key,
    required this.child,
    this.sigma = 40,
    this.scale = 1.8,
  });

  final Widget child;
  final double sigma;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: scale,
      child: ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: child,
      ),
    );
  }
}
