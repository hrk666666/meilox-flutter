import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';

/// SwiftUI-style springs, expressed the way Flutter wants them.
///
/// Glasmio models every header animation as `HeaderSpring(duration, bounce)`
/// — SwiftUI's `Spring(duration:bounce:)` — and converts it to a Compose
/// spring with:
///
/// ```kotlin
/// val omega = (2.0 * PI / duration).toFloat()
/// val damping = if (bounce >= 0f) 1f - bounce else 1f / (1f + bounce)
/// ```
///
/// with the stiffness being `omega²`. The same mapping is used here:
///
/// ```dart
/// dampingRatio = bounce >= 0 ? 1 - bounce : 1 / (1 + bounce)
/// stiffness    = (2 * pi / duration)²
/// ```
///
/// Reference: `io/github/neoruaa/glasmio/scaffold/HeaderMotion.kt`.
abstract final class Spring {
  /// `HeaderSpring(duration, bounce)` → Flutter's [SpringDescription].
  static SpringDescription from(double duration, double bounce) {
    final omega = 2 * math.pi / duration;
    final ratio = bounce >= 0 ? 1 - bounce : 1 / (1 + bounce);
    return SpringDescription(
      mass: 1,
      stiffness: omega * omega,
      // c = 2 * ratio * sqrt(k * m), with m = 1.
      damping: 2 * ratio * omega,
    );
  }

  /// `HeaderSprings.geometry` — `Spring(duration: 0.416, bounce: 0.25)`.
  ///
  /// This is the spring the large title's collapse and the header's geometry
  /// use.
  static final SpringDescription geometry = from(0.416, 0.25);

  /// `HeaderSprings.interactive` — `Spring(duration: 0.2, bounce: 0)`.
  static final SpringDescription interactive = from(0.2, 0);

  /// `HeaderSprings.up` — `Spring(duration: 0.292, bounce: 0.5)`.
  static final SpringDescription up = from(0.292, 0.5);

  /// `HeaderSprings.downHeight` — `Spring(duration: 0.416, bounce: 0.416)`.
  static final SpringDescription downHeight = from(0.416, 0.416);

  /// `HeaderSprings.downWidth` — `Spring(duration: 0.416, bounce: 0.5)`.
  static final SpringDescription downWidth = from(0.416, 0.5);

  /// `HeaderSprings.kick` — `Spring(duration: 0.25, bounce: 0)`.
  static final SpringDescription kick = from(0.25, 0);

  /// `HeaderSprings.returning` — `Spring(duration: 0.5, bounce: 0.166)`.
  static final SpringDescription returning = from(0.5, 0.166);

  /// `GlasmioHeaderCollapseDefaults.Spring`.
  ///
  /// The library states it as damping ratio 0.75 and stiffness 228.125, which
  /// is `geometry` above.
  static final SpringDescription collapse = geometry;

  /// `nativeNavigationSpring(response = .3f)` from MeiloX.
  ///
  /// ```kotlin
  /// spring(dampingRatio = .8f, stiffness = ((2.0 * PI / response) * (2.0 * PI / response)).toFloat())
  /// ```
  static final SpringDescription navigation = SpringDescription(
    mass: 1,
    stiffness: math.pow(2 * math.pi / 0.3, 2).toDouble(),
    damping: 2 * 0.8 * (2 * math.pi / 0.3),
  );
}

/// The large-title collapse breakpoints and state machine.
///
/// Glasmio's `GlasmioHeaderCollapseDefaults` and `nextCollapsed`:
///
/// ```kotlin
/// val EnterBreakpoint = 56.dp
/// val ExitBreakpoint = 24.dp
///
/// fun nextCollapsed(collapsed, firstVisibleItemIndex, firstVisibleItemScrollOffset,
///                    enterBreakpoint, exitBreakpoint) = when {
///   firstVisibleItemIndex > 0 -> true
///   collapsed -> firstVisibleItemScrollOffset > exitBreakpoint
///   else -> firstVisibleItemScrollOffset >= enterBreakpoint
/// }
/// ```
///
/// The hysteresis is what makes the title stable while the user scrolls
/// near the boundary: collapsing needs a deeper scroll than expanding does.
abstract final class CollapseMotion {
  /// The scroll offset at which the large title starts collapsing.
  static const double enterBreakpoint = 56;

  /// The offset the header must return above before it expands again.
  static const double exitBreakpoint = 24;

  /// Whether the title is collapsed.
  ///
  /// Mirrors `nextCollapsed`.
  static bool isCollapsed({
    required bool collapsed,
    required int firstVisibleItemIndex,
    required double firstVisibleItemScrollOffset,
  }) {
    if (firstVisibleItemIndex > 0) return true;
    if (collapsed) {
      return firstVisibleItemScrollOffset > exitBreakpoint;
    }
    return firstVisibleItemScrollOffset >= enterBreakpoint;
  }
}
