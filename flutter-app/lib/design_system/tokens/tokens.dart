import 'package:cupertino_ui/cupertino_ui.dart';

import '../../state/playback_state.dart';
import '../../state/settings_store.dart';

/// Design tokens for the MeiloX port.
///
/// Two sources of truth, both taken verbatim from the original project:
///   * Colours  — Glasmio's `GlassTokens.kt` (`defaultGlassColors`) and
///     MeiloX's `ui/theme/Theme.kt`.
///   * Metrics  — MeiloX's `constants/Dimensions.kt`.
///
/// Nothing here is estimated from screenshots.
///
/// References:
///   io/github/neoruaa/glasmio/core/GlassTokens.kt
///   com/ljyh/mei/constants/Dimensions.kt
abstract final class T {
  // ---- Glass palette (Glasmio GlassTokens.kt) ---------------------------
  /// `accent` — 0xFF3B30 light / 0xFF4245 dark.
  static Color accentOf(BuildContext c) {
    final store = SettingsStore.I;
    switch (store.s('theme.color', 'default')) {
      case 'artwork':
        return currentTrack.value.palette.b;
      case 'custom':
        return Color(store.i('theme.customColor', 0xFF5856D6));
      default:
        return isDark(c) ? const Color(0xFFFF4245) : const Color(0xFFFF3B30);
    }
  }

  static double _ls(double base) =>
      base + SettingsStore.I.d('appearance.letterSpacing', 0);

  /// `content` — Black light / White dark.
  static Color contentOf(BuildContext c) =>
      isDark(c) ? const Color(0xFFFFFFFF) : const Color(0xFF000000);

  /// `secondaryContent` — Black@58% light / 0xB2EBEBF5 dark.
  static Color secondaryContentOf(BuildContext c) => isDark(c)
      ? const Color(0xB2EBEBF5)
      : const Color(0x94000000);

  /// `tertiaryContent` — 0x4D3C3C43 light / 0x4DEBEBF5 dark.
  static Color tertiaryContentOf(BuildContext c) => isDark(c)
      ? const Color(0x4DEBEBF5)
      : const Color(0x4D3C3C43);

  /// `container` — the frosted glass fill.
  static Color glassContainerOf(BuildContext c) => isDark(c)
      ? const Color(0x8A1C1C1E)
      : const Color(0xA3F8F8FA);

  /// `subtleStroke` — the hairline on a glass edge.
  static Color subtleStrokeOf(BuildContext c) =>
      isDark(c) ? const Color(0x2BFFFFFF) : const Color(0xA3FFFFFF);

  /// `groupedBackground` — the page canvas behind grouped lists.
  static Color groupedBackgroundOf(BuildContext c) =>
      isDark(c) ? const Color(0xFF000000) : const Color(0xFFF2F2F6);

  /// `elevatedBackground` — cards that sit above the canvas.
  static Color elevatedBackgroundOf(BuildContext c) =>
      isDark(c) ? const Color(0xFF1C1C1E) : const Color(0xFFFFFFFF);

  /// `separator` — 0xE6E6E6 light / 0x2BFFFFFF dark.
  static Color separatorOf(BuildContext c) =>
      isDark(c) ? const Color(0x2BFFFFFF) : const Color(0xFFE6E6E6);

  /// `destructive` — 0xFF383C light / 0xFF4245 dark.
  static Color destructiveOf(BuildContext c) =>
      isDark(c) ? const Color(0xFFFF4245) : const Color(0xFFFF383C);

  /// UIKit `systemGray4` — 0xD1D1D6 light / 0x3A3A3C dark.
  static Color systemGray4Of(BuildContext c) =>
      isDark(c) ? const Color(0xFF3A3A3C) : const Color(0xFFD1D1D6);

  /// UIKit `systemGray5` — 0xE5E5EA light / 0x2C2C2E dark.
  static Color systemGray5Of(BuildContext c) =>
      isDark(c) ? const Color(0xFF2C2C2E) : const Color(0xFFE5E5EA);

  // ---- Legacy aliases kept for call sites that predate the rename -------
  static Color red = const Color(0xFFFF3B30);
  static bool isDark(BuildContext c) =>
      CupertinoTheme.brightnessOf(c) == Brightness.dark;
  static Color bgOf(BuildContext c) => groupedBackgroundOf(c);
  static Color cardOf(BuildContext c) => elevatedBackgroundOf(c);
  static Color labelOf(BuildContext c) => contentOf(c);
  static Color secondaryOf(BuildContext c) => secondaryContentOf(c);
  static Color tertiaryOf(BuildContext c) => tertiaryContentOf(c);
  static Color fieldOf(BuildContext c) => systemGray5Of(c);

  // ---- Metrics (Dimensions.kt) ------------------------------------------
  /// RecommendCardWidth = 300 * 3 / 4.
  static const double heroW = 240;

  /// RecommendCardHeight.
  static const double heroH = 320;

  /// RecommendCardCornerRadius.
  static const double rHero = 12;

  /// RecommendCardSpacing.
  static const double heroSpacing = 24;

  /// LandscapeHomeCardSpacing — the wide-layout card gap.
  static const double heroSpacingWide = 16;

  /// HomeSectionSpacing.
  static const double sectionSpacing = 24;

  /// HomeSectionTitlePadding.
  static const double sectionTitlePad = 12;

  /// HomeRowHorizontalPadding / feed large-title padding.
  static const double pageH = 20;

  /// PlaylistCardSize.
  static const double coverRail = 150;

  /// PlaylistCardSpacing.
  static const double playlistSpacing = 20;

  /// LandscapePlaylistCardSize = (RecommendCardWidth * 4 - 16) / 5.
  static const double coverRailWide = (225 * 4 - 16) / 5;

  /// HomeCardSpacing.
  static const double cardSpacing = 12;

  /// HomeSongCoverSize.
  static const double tileCover = 48;

  /// LandscapeSongCoverSize — same 48dp in the wide layout.
  static const double tileCoverWide = 48;

  /// HomeSongCoverCornerRadius.
  static const double rTileCover = 4;

  /// songListCoverCornerRadius(true) — 5dp in the wide layout.
  static const double rTileCoverWide = 5;

  /// ListItemHeight.
  static const double rowH = 64;

  /// MiniPlayerHeight.
  static const double miniH = 52;

  /// LandscapeMiniPlayerHeight.
  static const double miniHWide = 64;

  /// MiniPlayerArtworkCornerRadius.
  static const double rMiniArtwork = 5;

  /// BottomBarHorizontalPadding.
  static const double barHPadding = 20;

  /// NavigationBarBottomMargin.
  static const double barBottomMargin = 8;

  /// AppBarHeight.
  static const double appBarH = 64;

  /// SearchFilterHeight.
  static const double filterH = 48;

  /// ListThumbnailSize.
  static const double listThumb = 48;

  /// GridThumbnailHeight.
  static const double gridThumbH = 128;

  /// SmallGridThumbnailHeight.
  static const double smallGridThumbH = 92;

  /// PlayerHorizontalPadding.
  static const double playerHPadding = 24;

  /// CommonImageRadius.
  static const double rCommon = 8;

  /// Grouped-list / cover corner radii (Glasmio defaults).
  static const double rCard = 12;
  static const double rCover = 12;

  /// ThumbnailCornerRadius.
  static const double rThumb = 6;

  /// HomeSongRowSpacing.
  static const double songRowSpacing = 8;

  /// Glasmio `GlassDimensions` — compactCornerRadius.
  static const double rCompact = 16;

  /// Glasmio `GlassDimensions` — regularCornerRadius.
  static const double rRegular = 26;

  /// Glasmio `GlassDimensions` — sheetCornerRadius.
  static const double rSheet = 38;

  /// Glasmio `GlassDimensions` — controlHeight.
  static const double controlH = 48;

  /// Glasmio `GlassDimensions` — iconButtonSize.
  static const double iconButtonSize = 44;

  /// Glasmio `GlassDimensions` — bottomBarHeight.
  static const double barH = 64;

  /// Glasmio `GlasmioToolbarDefaults.Height`.
  static const double toolbarH = 62;

  /// Glasmio `GlasmioToolbarDefaults.ControlHeight`.
  static const double toolbarControlH = 44;

  /// Glasmio `CompactBottomControlSize`.
  static const double compactControl = 44;

  /// Glasmio `GlasmioAdaptiveNavigationDefaults.SidebarMinWidth`.
  static const double sidebarMinW = 280;

  /// Glasmio `GlasmioAdaptiveNavigationDefaults.SidebarMaxWidth`.
  static const double sidebarMaxW = 400;

  /// Glasmio `GlasmioAdaptiveNavigationDefaults.SearchTopPadding`.
  static const double searchTopPadding = 65;

  /// Glasmio `GlasmioAdaptiveNavigationDefaults.HorizontalLayoutSideMargin`.
  static const double horizontalSideMargin = 36;

  /// Glasmio `GlasmioAdaptiveNavigationDefaults.PortraitLayoutSideMargin`.
  static const double portraitSideMargin = 20;

  /// LandscapeSearchTopPadding - 72dp.
  static const double landscapeSearchTopAdjustment = 65 - 72;

  static const String font = 'NotoSansSC';

  // ---- Typography (iOS type scale, as used by Glasmio IosTypography) ----
  static TextStyle largeTitleOf(BuildContext c) => TextStyle(
    fontFamily: font,
    fontSize: 34,
    fontWeight: FontWeight.w700,
    letterSpacing: _ls(-0.4),
    height: 1.16,
    color: contentOf(c),
  );
  static TextStyle sectionOf(BuildContext c) => TextStyle(
    fontFamily: font,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: _ls(-0.2),
    height: 1.2,
    color: contentOf(c),
  );
  static TextStyle heroTitleOf(BuildContext c) => TextStyle(
    fontFamily: font,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: contentOf(c),
  );
  static TextStyle heroSubOf(BuildContext c) => TextStyle(
    fontFamily: font,
    fontSize: 13,
    height: 1.3,
    color: isDark(c) ? const Color(0xFFAEAEB2) : const Color(0xFF6E6E73),
  );
  static TextStyle coverTitleOf(BuildContext c) => TextStyle(
    fontFamily: font,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.3,
    color: contentOf(c),
  );
  static TextStyle coverSubOf(BuildContext c) => TextStyle(
    fontFamily: font,
    fontSize: 12,
    height: 1.3,
    color: secondaryContentOf(c),
  );
  static TextStyle songTitleOf(BuildContext c) => TextStyle(
    fontFamily: font,
    fontSize: 17,
    height: 1.25,
    color: contentOf(c),
  );
  static TextStyle songArtistOf(BuildContext c) => TextStyle(
    fontFamily: font,
    fontSize: 14,
    height: 1.3,
    color: secondaryContentOf(c),
  );
  static TextStyle navTitleOf(BuildContext c) => TextStyle(
    fontFamily: font,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: _ls(0),
    color: contentOf(c),
  );
  static TextStyle miniTitleOf(BuildContext c) => TextStyle(
    fontFamily: font,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.2,
    color: contentOf(c),
  );
  static TextStyle miniSubOf(BuildContext c) => TextStyle(
    fontFamily: font,
    fontSize: 12,
    height: 1.2,
    color: secondaryContentOf(c),
  );
  static TextStyle bodyOf(BuildContext c) => TextStyle(
    fontFamily: font,
    fontSize: 17,
    letterSpacing: _ls(0),
    color: contentOf(c),
  );
  static TextStyle captionOf(BuildContext c) => TextStyle(
    fontFamily: font,
    fontSize: 12,
    height: 1.3,
    color: tertiaryContentOf(c),
  );

  /// Section headers above a grouped card (IosTypography.body, 590, secondary).
  static TextStyle sectionHintOf(BuildContext c) => TextStyle(
    fontFamily: font,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    color: secondaryContentOf(c),
  );

  /// Table footer / explanatory copy below a card.
  static TextStyle footerHintOf(BuildContext c) => TextStyle(
    fontFamily: font,
    fontSize: 13,
    height: 1.35,
    color: secondaryContentOf(c),
  );

  /// Secondary line inside a list row (IosTypography.subheadline).
  static TextStyle rowSubtitleOf(BuildContext c) => TextStyle(
    fontFamily: font,
    fontSize: 15,
    height: 1.3,
    letterSpacing: _ls(0),
    color: secondaryContentOf(c),
  );

  /// Small detail text aligned to the right of a row.
  static TextStyle detailOf(BuildContext c) => TextStyle(
    fontFamily: font,
    fontSize: 15,
    color: secondaryContentOf(c),
  );
}
