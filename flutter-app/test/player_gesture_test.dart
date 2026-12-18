import 'dart:ui' show Size;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meilox/app.dart';
import 'package:meilox/design_system/design_system.dart';
import 'package:meilox/design_system/navigation/player_route.dart';
import 'package:meilox/features/player/pages/player_page.dart';

void main() {
  testWidgets('player route follows a downward drag and dismisses', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(child: MeiloxApp(navigatorKey: nav)),
    );
    await tester.pump(const Duration(milliseconds: 500));

    nav.currentState!.push(
      PlayerRoute<void>(builder: (_) => const PlayerPage()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(PlayerPage), findsOneWidget);

    final center = tester.getCenter(find.byType(PlayerPage));
    final before = tester.getTopLeft(find.byType(PlayerBackdrop));
    final gesture = await tester.startGesture(center);
    await gesture.moveBy(const Offset(0, 120));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 180));
    await tester.pump();
    final after = tester.getTopLeft(find.byType(PlayerBackdrop));
    expect(after.dy - before.dy, greaterThan(150),
        reason: 'page must follow the downward drag');

    await gesture.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));
    await tester.pump(const Duration(milliseconds: 320));
    expect(find.byType(PlayerPage), findsNothing);
  });

  testWidgets('wide sidebar slides in with animation', (tester) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(LiquidGlassWidgets.wrap(child: const MeiloxApp()));
    await tester.pump(const Duration(milliseconds: 500));

    final toggle = find.byWidgetPredicate(
      (w) => w is SfIcon && w.symbol == SfSymbols.sidebarLeft,
    );
    await tester.tap(toggle.first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final during = tester.getTopLeft(find.byType(WideSidebar));
    expect(during.dx, lessThan(0), reason: 'sidebar should still be sliding in');

    await tester.pump(const Duration(milliseconds: 350));
    final settled = tester.getTopLeft(find.byType(WideSidebar));
    expect(settled.dx, closeTo(0, 0.5));
  });
}
