import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:meilox/app.dart';
import 'package:meilox/pages/route_index_page.dart';
import 'package:meilox/routes.dart';

void main() {
  testWidgets('every route in the table resolves without throwing', (
    tester,
  ) async {
    await tester.pumpWidget(LiquidGlassWidgets.wrap(child: const MeiloxApp()));
    await tester.pump(const Duration(milliseconds: 400));

    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    for (final r in appRoutes) {
      nav.pushNamed(r.route);
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        tester.takeException(),
        isNull,
        reason: 'route ${r.route} threw while building',
      );
      nav.pop();
      await tester.pump(const Duration(milliseconds: 120));
    }
  });

  testWidgets('the route index lists every page', (tester) async {
    await tester.pumpWidget(LiquidGlassWidgets.wrap(child: const MeiloxApp()));
    await tester.pump(const Duration(milliseconds: 400));
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.pushNamed(RouteIndexPage.routeName);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('页面索引'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
