import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../design_system/tokens/tokens.dart';
import 'sf_symbols.dart';

export 'sf_symbols.dart';

/// Renders an upstream SF Symbols glyph (exported from the Android
/// `glasmio-icons` `sfcompose` bundle) with template tinting.
class SfIcon extends StatelessWidget {
  const SfIcon(this.symbol, {super.key, this.size, this.color});

  final SfSymbol symbol;
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final extent = size ?? 20;
    // Library glass components tint their children through `IconTheme`
    // (e.g. selected/unselected tab items, glass buttons on tinted fills).
    // Honour that first so glyphs match the surface they sit on; fall back to
    // the theme content colour when no explicit tint is provided (the default
    // fallback is opaque black, which is wrong on dark glass).
    final themeColor = IconTheme.of(context).color;
    final Color tint;
    if (color != null) {
      tint = color!;
    } else if (themeColor != null && themeColor != const Color(0xFF000000)) {
      tint = themeColor;
    } else {
      tint = T.contentOf(context);
    }
    return Semantics(
      label: symbol.name,
      child: SvgPicture.asset(
        'assets/icons/sf/${symbol.name}.svg',
        width: extent,
        height: extent,
        fit: BoxFit.contain,
        colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
      ),
    );
  }
}
