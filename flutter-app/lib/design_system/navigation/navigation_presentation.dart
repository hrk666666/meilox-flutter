import 'package:cupertino_ui/cupertino_ui.dart';

import '../tokens/device_info.dart';
import '../tokens/tokens.dart';

/// How the root navigation is presented.
///
/// Mirrors Glasmio's `adaptiveNavigationLayout` and
/// `adaptiveNavigationBarStyle`:
///
///   * portrait and short landscape → a bottom bar,
///   * short landscape (height < 600dp) → a *horizontal* bottom bar,
///   * wide landscape → a centred top capsule.
enum NavigationPresentation {
  /// The standard bottom tab bar.
  bottomBar,

  /// A landscape bottom bar whose items sit in a row with labels beside the
  /// icons.
  horizontalBar,

  /// A centred capsule at the top of the window.
  topTabs,
}

/// Resolves the navigation presentation for a window.
NavigationPresentation navigationPresentationOf(BuildContext context) {
  final device = deviceInfoOf(context);
  if (device.usesHorizontalBottomBar) {
    return NavigationPresentation.horizontalBar;
  }
  if (device.usesTopTabs) {
    return NavigationPresentation.topTabs;
  }
  return NavigationPresentation.bottomBar;
}

/// The height the navigation surface reserves at the bottom of the window.
double navigationReservationOf(BuildContext context) {
  final device = deviceInfoOf(context);
  if (device.topBarMode) {
    // The wide layout has no bottom navigation, but the mini player still
    // floats above the content.
    return T.miniHWide + T.barBottomMargin;
  }
  return 58 + T.barBottomMargin;
}
