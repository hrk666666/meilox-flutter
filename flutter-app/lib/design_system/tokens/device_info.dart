import 'package:cupertino_ui/cupertino_ui.dart';

/// Device form factor, mirroring MeiloX's `DeviceInfo.kt` and Glasmio's
/// `adaptiveNavigationLayout`.
///
/// References:
///   com/ljyh/mei/ui/component/utils/DeviceInfo.kt
///   io/github/neoruaa/glasmio/scaffold/GlasmioAdaptiveNavigation.kt
class DeviceInfo {
  const DeviceInfo(this.widthDp, this.heightDp);

  final int widthDp;
  final int heightDp;

  /// `NearSquareMinAspectRatio` in DeviceInfo.kt.
  static const double nearSquareMinAspectRatio = 4 / 5;

  int get shortSide => widthDp < heightDp ? widthDp : heightDp;
  int get longSide => widthDp > heightDp ? widthDp : heightDp;

  /// `isTablet = shortSide >= 600`.
  bool get isTablet => shortSide >= 600;

  /// `isNearSquare = shortSide >= max(w, h) * 4 / 5`.
  bool get isNearSquare =>
      shortSide >= longSide * nearSquareMinAspectRatio;

  /// `usesWideLayout = screenWidthDp > screenHeightDp || (isTablet && isNearSquare)`.
  bool get usesWideLayout => widthDp > heightDp || (isTablet && isNearSquare);

  /// `usesTabletLayout = isTablet && usesWideLayout`.
  bool get usesTabletLayout => isTablet && usesWideLayout;

  /// Glasmio `adaptiveNavigationBarStyle`: a landscape window shorter than
  /// 600dp uses the horizontal bottom bar; anything else keeps the portrait
  /// bar.
  bool get usesHorizontalBottomBar => widthDp > heightDp && heightDp < 600;

  /// Glasmio `adaptiveNavigationLayout`: wide landscape windows that do not
  /// use the horizontal bottom bar switch to top tabs.
  bool get usesTopTabs =>
      widthDp > heightDp && !usesHorizontalBottomBar;

  /// MeiloX `topBarMode = usesWideLayout && !horizontalBarActive`.
  bool get topBarMode => usesWideLayout && !usesHorizontalBottomBar;

  /// Glasmio `adaptiveSidebarWidth`: 31.25% of the window, clamped between
  /// 280dp and 400dp (320dp for narrow windows).
  double get sidebarWidth {
    final maximum = widthDp < heightDp ? 320.0 : 400.0;
    final raw = widthDp * .3125;
    return raw.clamp(280.0, maximum);
  }
}

/// Resolves the device form factor from the current media query.
DeviceInfo deviceInfoOf(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  final dpr = MediaQuery.devicePixelRatioOf(context);
  final w = (size.width / dpr).round();
  final h = (size.height / dpr).round();
  return DeviceInfo(w, h);
}

/// Convenience accessor for the wide-layout flag.
bool isWideLayout(BuildContext context) => deviceInfoOf(context).usesWideLayout;

/// Convenience accessor for MeiloX's `topBarMode`.
bool isTopBarMode(BuildContext context) => deviceInfoOf(context).topBarMode;
