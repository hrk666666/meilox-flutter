import 'dart:math' as math;

import 'package:flutter/physics.dart' show SpringDescription;
import 'package:flutter_test/flutter_test.dart';
import 'package:meilox/design_system/design_system.dart';

/// The damping ratio implied by a spring's mass, stiffness and damping.
double _ratioOf(SpringDescription spring) =>
    spring.damping / (2 * math.sqrt(spring.stiffness * spring.mass));

/// The spring values and the collapse state machine are copied from the
/// original, so they are pinned here rather than left to drift.
void main() {
  group('swiftui spring conversion', () {
    // HeaderSpring(duration, bounce) →
    //   omega = 2π / duration
    //   dampingRatio = bounce >= 0 ? 1 - bounce : 1 / (1 + bounce)
    //   stiffness = omega²
    test('geometry matches the library statement', () {
      // Glasmio states `spring(dampingRatio = .75f, stiffness = 228.125f)`.
      expect(_ratioOf(Spring.geometry), closeTo(0.75, 0.0001));
      expect(Spring.geometry.stiffness, closeTo(228.125, 0.001));
      expect(Spring.geometry.mass, 1);
    });

    test('every header spring converts by the documented formula', () {
      final cases = <String, (SpringDescription, double, double)>{
        'geometry': (Spring.geometry, 0.416, 0.25),
        'interactive': (Spring.interactive, 0.2, 0),
        'up': (Spring.up, 0.292, 0.5),
        'downHeight': (Spring.downHeight, 0.416, 0.416),
        'downWidth': (Spring.downWidth, 0.416, 0.5),
        'kick': (Spring.kick, 0.25, 0),
        'returning': (Spring.returning, 0.5, 0.166),
      };
      cases.forEach((name, entry) {
        final (spring, duration, bounce) = entry;
        final omega = 2 * math.pi / duration;
        final ratio = bounce >= 0 ? 1 - bounce : 1 / (1 + bounce);
        expect(
          spring.stiffness,
          closeTo(omega * omega, 0.001),
          reason: '$name stiffness',
        );
        expect(
          _ratioOf(spring),
          closeTo(ratio, 0.0001),
          reason: '$name damping ratio',
        );
        expect(
          spring.damping,
          closeTo(2 * ratio * omega, 0.001),
          reason: '$name damping',
        );
      });
    });

    test('the navigation spring matches MeiloX', () {
      // `spring(dampingRatio = .8f, stiffness = ((2π / .3)²))`
      final omega = 2 * math.pi / 0.3;
      expect(_ratioOf(Spring.navigation), closeTo(0.8, 0.0001));
      expect(Spring.navigation.stiffness, closeTo(omega * omega, 0.001));
    });
  });

  group('collapse state machine', () {
    // nextCollapsed:
    //   firstVisibleItemIndex > 0 -> true
    //   collapsed -> firstVisibleItemScrollOffset > exitBreakpoint
    //   else -> firstVisibleItemScrollOffset >= enterBreakpoint
    test('the first screen below the top never expands', () {
      expect(
        CollapseMotion.isCollapsed(
          collapsed: true,
          firstVisibleItemIndex: 1,
          firstVisibleItemScrollOffset: 0,
        ),
        isTrue,
      );
    });

    test('a deep scroll collapses the title', () {
      expect(
        CollapseMotion.isCollapsed(
          collapsed: false,
          firstVisibleItemIndex: 0,
          firstVisibleItemScrollOffset: 56,
        ),
        isTrue,
      );
    });

    test('the hysteresis keeps the title collapsed between the breakpoints', () {
      // At 40dp the title is already collapsed, and it stays collapsed.
      expect(
        CollapseMotion.isCollapsed(
          collapsed: true,
          firstVisibleItemIndex: 0,
          firstVisibleItemScrollOffset: 40,
        ),
        isTrue,
      );
    });

    test('a small scroll does not collapse the title', () {
      expect(
        CollapseMotion.isCollapsed(
          collapsed: false,
          firstVisibleItemIndex: 0,
          firstVisibleItemScrollOffset: 55.9,
        ),
        isFalse,
      );
    });

    test('returning above the exit breakpoint expands it', () {
      expect(
        CollapseMotion.isCollapsed(
          collapsed: true,
          firstVisibleItemIndex: 0,
          firstVisibleItemScrollOffset: 24,
        ),
        isFalse,
      );
    });

    test('the breakpoints match the library', () {
      expect(CollapseMotion.enterBreakpoint, 56);
      expect(CollapseMotion.exitBreakpoint, 24);
    });
  });
}
