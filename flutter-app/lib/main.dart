import 'package:cupertino_ui/cupertino_ui.dart';

import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';


import 'api/music_repository.dart';
import 'domain/models.dart';
import 'state/playback_state.dart';
import 'design_system/navigation/navigation_config.dart';
import 'app.dart';
import 'tools/shot_tour.dart';
import 'tools/plugin_selftest.dart';

import 'package:sensors_plus/sensors_plus.dart';

import 'state/settings_store.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.environment['MEILOX_PLUGIN_SELFTEST'] == '1') {
    await runPluginSelfTest();
    return;
  }
  MeiloxApp.configureFromEnvironment(Platform.environment);
  await SettingsStore.I.load();
  restoreQueueSnapshot();
  restorePlayMode();
  final savedCookie = SettingsStore.I.s('account.cookie', '');
  if (savedCookie.isNotEmpty) MusicRepository().client.cookie = savedCookie;
  // Restore the saved theme, unless the screenshot/automation environment
  // explicitly forces dark mode for this launch.
  final forceDark =
      Platform.environment['MEILOX_DARK'] == '1' ||
      Uri.base.queryParameters['dark'] == '1';
  if (!forceDark) {
    final savedTheme = SettingsStore.I.s('appearance.themeMode', 'system');
    appearance.value = switch (savedTheme) {
      'light' => AppearanceMode.light,
      'dark' => AppearanceMode.dark,
      _ => AppearanceMode.system,
    };
  }
  applySavedNavigation();
  await LiquidGlassWidgets.initialize();
  // The browser build cannot call the service directly — the endpoints send
  // no CORS headers — so it goes through the same-origin proxy.
  if (kIsWeb) {
    proxyPrefix = Uri.base.queryParameters['proxy'] ?? '/netease';
  }
  await ProgressiveBlur.preload();
  // Screenshot automation hook for the dark appearance.
  if (Uri.base.queryParameters['dark'] == '1') {
    appearance.value = AppearanceMode.dark;
  }
  final tourDir = Platform.environment['MEILOX_TOUR_DIR'];
  if (tourDir != null) {
    final forms = (Platform.environment['MEILOX_TOUR_FORMS'] ??
            '390x844,844x390,320x568,820x1180,1180x820,1280x800')
        .split(',')
        .where((s) => s.contains('x'))
        .map((s) {
          final p = s.split('x');
          return (int.parse(p[0]), int.parse(p[1]));
        })
        .toList();
    runApp(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.ios27(),
        child: ShotTour(outDir: tourDir, forms: forms),
      ),
    );
    return;
  }
  runApp(
    ListenableBuilder(
      listenable: SettingsStore.I,
      builder: (context, _) {
        final store = SettingsStore.I;
        final glassOn =
            store.b('glass.enabled', true) &&
            !store.b('glass.reduceTransparency', false);
        final style = store.s('glass.style', 'ios27');
        final qualityMode = store.s('glass.qualityMode', 'auto');
        GlassQuality resolveQuality(String name) => switch (name) {
          'premium' => GlassQuality.premium,
          'minimal' => GlassQuality.minimal,
          _ => GlassQuality.standard,
        };
        final GlassAdaptiveScopeConfig? adaptiveConfig;
        if (!glassOn) {
          adaptiveConfig = null;
        } else if (qualityMode == 'manual') {
          final q = resolveQuality(store.s('glass.manualQuality', 'standard'));
          adaptiveConfig = GlassAdaptiveScopeConfig(
            minQuality: q,
            maxQuality: q,
            initialQuality: q,
            allowStepUp: false,
          );
        } else {
          final settled = store.s('glass.settledQuality', '');
          adaptiveConfig = GlassAdaptiveScopeConfig(
            initialQuality: settled.isEmpty ? null : resolveQuality(settled),
            onQualityChanged: (_, q) =>
                store.set('glass.settledQuality', q.name),
          );
        }
        final gyroOn = store.b('glass.gyroLight', false);
        Widget app = LiquidGlassWidgets.wrap(
          adaptiveQuality: glassOn,
          adaptiveConfig: adaptiveConfig,
          respectSystemAccessibility: true,
          theme: glassOn
              ? (style == 'ios26'
                    ? const GlassThemeData.ios26()
                    : const GlassThemeData.ios27())
              : const GlassThemeData.minimal(),
          child: const MeiloxApp(),
        );
        if (gyroOn) {
          app = GlassMotionScope(lightAngle: gyroLightAngleStream, child: app);
        }
        return app;
      },
    ),
  );
}

/// Restores the configured navigation tabs/order saved by 内容设置.
void applySavedNavigation() {
  final store = SettingsStore.I;
  const all = AppTab.values;
  const defaultVisible = {
    AppTab.home,
    AppTab.explore,
    AppTab.library,
    AppTab.settings,
    AppTab.search,
  };
  const routeOrder = [
    'home',
    'find_music',
    'library',
    'podcasts',
    'setting',
    'search',
  ];
  AppTab? tabFor(String key) => switch (key) {
    'home' => AppTab.home,
    'find_music' => AppTab.explore,
    'library' => AppTab.library,
    'podcasts' => AppTab.podcasts,
    'setting' => AppTab.settings,
    'search' => AppTab.search,
    _ => null,
  };
  final raw = store.s('nav.order', '');
  final ordered = <AppTab>[];
  for (final k in raw.isEmpty ? const <String>[] : raw.split(',')) {
    final t = tabFor(k);
    if (t != null && !ordered.contains(t)) ordered.add(t);
  }
  if (ordered.isEmpty) {
    for (final k in routeOrder) {
      final t = tabFor(k)!;
      ordered.add(t);
    }
  }
  for (final t in all) {
    if (!ordered.contains(t)) ordered.add(t);
  }
  final visible = <AppTab>{
    AppTab.home,
    AppTab.search,
    if (store.b('tab.find_music', true)) AppTab.explore,
    if (store.b('tab.library', true)) AppTab.library,
    if (store.b('tab.podcasts', false)) AppTab.podcasts,
    AppTab.settings,
  };
  // keep the default behaviour when nothing has been customised yet
  final untouched =
      raw.isEmpty &&
      !store.b('tab.podcasts', false) &&
      store.b('tab.find_music', true) &&
      store.b('tab.library', true);
  navigationConfig.apply(ordered, untouched ? defaultVisible : visible);
}

/// Light angle stream (radians) derived from the accelerometer, used only
/// when the opt-in 陀螺仪光照 setting is enabled.
final Stream<double> gyroLightAngleStream = accelerometerEventStream()
    .map((e) => _angleFromAccel(e.x, e.y))
    .handleError((_) {});
double _angleFromAccel(double x, double y) {
  // Map device tilt to the glass light angle.
  return (x == 0 && y == 0)
      ? 0
      : (x < 0 ? -1 : 1) * (y.abs() / (x.abs() + y.abs())) * 3.14159;
}
