import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meilox/design_system/design_system.dart';
import 'package:meilox/features/home/home_page.dart';
import 'package:meilox/features/home/model/feed_section.dart';

void main() {
  testWidgets('home displays provider sections and opens the selected card', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final feed = HomeFeed.fromSource({
      'sections': [
        {
          'id': 'daily',
          'layout': 'HERO',
          'title': '今日',
          'cards': [
            {
              'title': '每日推荐',
              'target': {'kind': 'route', 'route': 'everyday'},
            },
          ],
        },
        {
          'id': 'playlists',
          'layout': 'PLAYLISTS',
          'title': '推荐歌单',
          'items': [
            {
              'type': 'playlist',
              'playlist': {'playlistId': '123', 'title': '测试歌单'},
            },
          ],
        },
      ],
    });

    Object? opened;
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        child: CupertinoApp(
          home: HomePage(
            tabIndex: 0,
            onTabSelected: (_) {},
            onOpenPlayer: () {},
            loadFeed: (_, _) async => feed,
          ),
          routes: {
            'playlist': (context) {
              opened = ModalRoute.of(context)?.settings.arguments;
              return const CupertinoPageScaffold(child: Text('歌单详情'));
            },
          },
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('今日'), findsNothing);
    expect(find.text('每日推荐'), findsOneWidget);
    expect(find.text('推荐歌单'), findsOneWidget);
    await tester.tap(find.text('测试歌单'));
    await tester.pumpAndSettle();
    expect(opened, 123);
    expect(find.text('歌单详情'), findsOneWidget);
  });
}
