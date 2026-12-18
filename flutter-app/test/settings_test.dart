import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:meilox/app.dart';
import 'package:meilox/state/settings_store.dart';

/// Every appearance / layout preference must persist through the store and
/// keep the main screens rendering without throwing.
void main() {
  testWidgets('toggling appearance settings keeps pages healthy', (
    tester,
  ) async {
    final store = SettingsStore.I;
    await tester.pumpWidget(LiquidGlassWidgets.wrap(child: const MeiloxApp()));
    await tester.pump(const Duration(milliseconds: 300));
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);

    final mutations = <String, List<Object?>>{
      'appearance.themeMode': ['system', 'light', 'dark'],
      'theme.color': ['default', 'artwork', 'custom'],
      'appearance.colorfulBg': [true, false],
      'appearance.colorfulBg': [false, true],
      'appearance.mergeSearch': [false, true],
      'appearance.fixedBottomBar': [false, true],
      'appearance.bottomSpacing': [0.0, 16.0],
      'appearance.letterSpacing': [0.0, 1.5],
      'appearance.horizontalSafeArea': [true, false],
      'appearance.libraryStyle': ['default', 'apple'],
      'appearance.libraryPage': ['default', 'playlists'],
      'appearance.playlistHeader': [false, true],
      'appearance.progressStyle': ['wave', 'linear'],
      'glass.enabled': [true, false],
      'glass.reduceTransparency': [false, true],
      'glass.style': ['ios27', 'ios26'],
      'glass.qualityMode': ['auto', 'manual'],
      'glass.manualQuality': ['standard', 'premium', 'minimal'],
      'glass.gyroLight': [false, true],
    };

    const routes = [
      'home',
      'library',
      'setting',
      'setting/appearance',
      'playlist',
      'player',
      'search',
    ];
    for (final entry in mutations.entries) {
      for (final value in entry.value) {
        store.set(entry.key, value);
        for (final r in routes) {
          nav.pushNamed(r);
          await tester.pump(const Duration(milliseconds: 120));
          expect(
            tester.takeException(),
            isNull,
            reason: '${entry.key}=$value on $r threw',
          );
          if (r != routes.first) nav.pop();
          await tester.pump(const Duration(milliseconds: 80));
        }
        expect(
          store.v(entry.key, value),
          value,
          reason: '${entry.key} did not persist $value',
        );
      }
    }
  });
}
