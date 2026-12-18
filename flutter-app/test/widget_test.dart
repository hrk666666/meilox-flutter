import 'dart:ui' show Size;

import 'package:flutter/widgets.dart' show Scrollable;

import 'package:flutter_test/flutter_test.dart';
import 'package:meilox/app.dart';
import 'package:meilox/design_system/design_system.dart';

void main() {
  testWidgets('shell renders the home page', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(LiquidGlassWidgets.wrap(child: const MeiloxApp()));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('首页'), findsWidgets);
    // The section title is below the fold; scroll it into view.
    await tester.scrollUntilVisible(
      find.text('推荐歌单').first,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('推荐歌单'), findsWidgets);
  });

  testWidgets('the tab bar carries the configured destinations', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(LiquidGlassWidgets.wrap(child: const MeiloxApp()));
    await tester.pump(const Duration(milliseconds: 600));
    // Home and search are pinned; the rest come from the configuration.
    for (final tab in navigationConfig.tabs) {
      if (tab == AppTab.search) {
        // Search is the standalone circular extra button beside the pill.
        expect(
          find.byWidgetPredicate((w) => w is SfIcon && w.symbol == SfSymbols.magnifyingglass),
          findsWidgets,
          reason: '缺少搜索按钮',
        );
      } else {
        expect(find.text(tab.title), findsWidgets, reason: '缺少标签 ${tab.title}');
      }
    }
  });

  testWidgets('tab switch reaches the library page', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(LiquidGlassWidgets.wrap(child: const MeiloxApp()));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('媒体库').last);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('播放全部'), findsOneWidget);
    expect(find.text('心动模式'), findsOneWidget);
  });

  testWidgets('the search destination opens the search route', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(LiquidGlassWidgets.wrap(child: const MeiloxApp()));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tapAt(
      tester.getCenter(
        find.byWidgetPredicate(
          (w) => w is SfIcon && w.symbol == SfSymbols.magnifyingglass,
        ).first,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    // The search landing shows the field and the hint copy from the
    // original's strings.xml.
    expect(find.text('热搜'), findsWidgets);
  });

  testWidgets('the wide layout switches to the top capsule', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(LiquidGlassWidgets.wrap(child: const MeiloxApp()));
    await tester.pump(const Duration(milliseconds: 600));

    // The wide layout has no bottom bar, so the destinations live in the
    // centred top capsule instead.
    expect(find.byType(WideTopNavigation), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(WideTopNavigation),
        matching: find.byType(GlassContainer),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(WideTopNavigation),
        matching: find.byWidgetPredicate(
          (w) => w is SfIcon && w.symbol == SfSymbols.sidebarLeft,
        ),
      ),
      findsOneWidget,
    );
  });
}
