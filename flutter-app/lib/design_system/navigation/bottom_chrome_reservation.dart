import 'package:cupertino_ui/cupertino_ui.dart';

import '../navigation/bottom_bar_collapse.dart';
import '../tokens/device_info.dart';
import '../tokens/tokens.dart';

/// The space the floating bottom controls reserve at the end of a list.
///
/// Mirrors MeiloX's `bottomChromeReservation`:
///
/// ```kotlin
/// val navigationTop = if (compact && navigationHeight > CompactBottomControlSize)
///     (navigationHeight + CompactBottomControlSize) / 2 else navigationHeight
/// val miniPlayerTop = if (navigationHeight > 0.dp && !inline)
///     navigationHeight + NavigationBarBottomMargin + miniPlayerHeight -
///         if (compact) miniPlayerTravel else 0.dp
/// else miniPlayerHeight
/// return maxOf(navigationTop, miniPlayerTop)
/// ```
///
/// Reference: `ui/navigation/MeiloXNavigationScrollState.kt`.
double bottomChromeReservation(BuildContext context) {
  final device = deviceInfoOf(context);
  final compact = bottomBarCollapseIsCompact;
  const navigationHeight = 58.0;
  const compactControlSize = 44.0;

  final navigationTop = (compact && navigationHeight > compactControlSize)
      ? (navigationHeight + compactControlSize) / 2
      : navigationHeight;

  // The wide layout has no bottom navigation; the mini player floats alone.
  if (device.topBarMode) {
    return T.miniHWide + T.barBottomMargin * 2;
  }

  final miniPlayerHeight = compact ? 0.0 : T.miniH.toDouble();
  if (miniPlayerHeight == 0) return navigationTop;

  final miniPlayerTop = navigationHeight + T.barBottomMargin + miniPlayerHeight;
  return miniPlayerTop > navigationTop ? miniPlayerTop : navigationTop;
}

/// Whether the bottom bar is currently in its compact form.
bool get bottomBarCollapseIsCompact => bottomBarCollapse.isCompactForm;
