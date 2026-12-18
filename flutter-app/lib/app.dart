import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:material_ui/material_ui.dart' show DefaultMaterialLocalizations;
import 'package:flutter/foundation.dart';

import 'pages/player_page.dart';
import 'pages/shell.dart';
import 'router.dart';
import 'state/settings_store.dart';
import 'design_system/design_system.dart';

/// The same-origin proxy prefix used by the browser build.
///
/// The NetEase endpoints send no `Access-Control-Allow-Origin` header, so a
/// browser cannot call them directly. `tools/proxy.py` forwards the request
/// from the app's own origin. Native builds leave this null.
String? proxyPrefix;

/// Global appearance switch. The reference app ships light and dark.
enum AppearanceMode { system, light, dark }

final ValueNotifier<AppearanceMode> appearance = ValueNotifier(
  AppearanceMode.system,
);

/// Pushes a route on the first frame — used by the screenshot tooling so every
/// page can be captured without driving the UI by hand.
class _RouteLauncher extends StatefulWidget {
  const _RouteLauncher({required this.route});
  final String route;

  @override
  State<_RouteLauncher> createState() => _RouteLauncherState();
}

class _RouteLauncherState extends State<_RouteLauncher> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final nav = Navigator.of(context);
      nav.pushNamed(widget.route);
    });
  }

  @override
  Widget build(BuildContext context) => const AppShell();
}

class MeiloxApp extends StatelessWidget {
  const MeiloxApp({super.key, this.navigatorKey, this.forcedSize});

  /// Navigator key used by the screenshot tour to drive routes.
  final GlobalKey<NavigatorState>? navigatorKey;

  /// Fixed logical size used by the screenshot tour (null = window size).
  final Size? forcedSize;

  /// The route passed on the desktop command line.
  static String? _commandLineRoute;

  /// The tab passed on the desktop command line.
  static int? _commandLineTab;

  /// The page passed on the desktop command line.
  static String? _commandLinePage;
  static bool _openLyrics = false;

  /// Reads the launch options from the environment.
  ///
  /// The desktop build uses these to open a specific screen on launch, which
  /// is what the screenshot tooling drives. Environment variables are used
  /// rather than command-line arguments because the Flutter Linux runner does
  /// not forward `argv` to the Dart side — `Platform.executableArguments`
  /// comes back empty.
  ///
  ///   MEILOX_ROUTE  the route to open
  ///   MEILOX_TAB    the root tab to select
  ///   MEILOX_PAGE   `player` for the full-screen player
  ///   MEILOX_LYRICS `1` to open the player on the synchronized-lyrics view
  ///   MEILOX_DARK   `1` for the dark appearance
  static void configureFromEnvironment(Map<String, String> environment) {
    final route = environment['MEILOX_ROUTE'];
    if (route != null && route.isNotEmpty) _commandLineRoute = route;

    final tab = int.tryParse(environment['MEILOX_TAB'] ?? '');
    if (tab != null) _commandLineTab = tab;

    final page = environment['MEILOX_PAGE'];
    if (page != null && page.isNotEmpty) _commandLinePage = page;
    if (environment['MEILOX_LYRICS'] == '1') _openLyrics = true;

    if (environment['MEILOX_DARK'] == '1') {
      appearance.value = AppearanceMode.dark;
    }
  }

  /// The entry screen.
  ///
  /// The desktop build accepts a route on the command line
  /// (`meilox --route setting`), and the web build accepts one in the query
  /// string (`?route=setting`). Both are used by the screenshot tooling to
  /// capture every page without driving the interface by hand.
  Widget _entry() {
    final q = Uri.base.queryParameters;
    final route = q['route'] ?? _commandLineRoute;
    if (route != null) {
      // Root tab destinations render through the shell so the selected tab
      // and the wide-layout top capsule are present.
      const rootTabs = {'home': 0, 'find_music': 1, 'library': 2, 'setting': 3};
      final tab = rootTabs[route];
      if (tab != null) return AppShell(initialTab: tab);
      return _RouteLauncher(route: route);
    }
    if (q['page'] == 'player' || _commandLinePage == 'player') {
      return PlayerPage(initialShowLyrics: _openLyrics || q['lyrics'] == '1');
    }
    final tab = int.tryParse(q['tab'] ?? '') ?? _commandLineTab ?? 0;
    return AppShell(initialTab: tab);
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoApp(
      navigatorKey: navigatorKey,
      title: 'MeiloX',
      localizationsDelegates: const [DefaultMaterialLocalizations.delegate],
      debugShowCheckedModeBanner: false,
      theme: CupertinoThemeData(
        brightness: Brightness.light,
        primaryColor: T.red,
        scaffoldBackgroundColor: T.bgOf(context),
        barBackgroundColor: CupertinoColors.transparent,
        textTheme: CupertinoTextThemeData(
          textStyle: TextStyle(
            fontFamily: T.font,
            fontSize: 17,
            color: T.labelOf(context),
          ),
        ),
      ),
      builder: (context, appChild) => ListenableBuilder(
        listenable: appearance,
        child: appChild,
        builder: (context, child) {
          var mq = MediaQuery.of(context);
          if (forcedSize != null) {
            mq = mq.copyWith(size: forcedSize);
          }
          final systemDark = mq.platformBrightness == Brightness.dark;
          final mode = appearance.value;
          final dark =
              mode == AppearanceMode.dark ||
              (mode == AppearanceMode.system && systemDark);
          // Desktop windows have no status bar / home indicator, so give the
          // glass chrome a device-like safe inset instead of letting it sit
          // flush against the window edges.
          final desktop =
              !kIsWeb &&
              (defaultTargetPlatform == TargetPlatform.linux ||
                  defaultTargetPlatform == TargetPlatform.macOS ||
                  defaultTargetPlatform == TargetPlatform.windows);
          final pad = kIsWeb
              ? const EdgeInsets.only(top: 24, bottom: 24)
              : (desktop && mq.padding == EdgeInsets.zero
                    ? const EdgeInsets.only(top: 18, bottom: 14)
                    : mq.padding);
          final horizontalSafe = SettingsStore.I.b(
            'appearance.horizontalSafeArea',
            true,
          );
          final effectivePad = horizontalSafe
              ? pad
              : EdgeInsets.only(top: pad.top, bottom: pad.bottom);
          return MediaQuery(
            data: mq.copyWith(
              platformBrightness: dark ? Brightness.dark : Brightness.light,
              padding: effectivePad,
              viewPadding: effectivePad,
            ),
            child: CupertinoTheme(
              data: CupertinoThemeData(
                brightness: dark ? Brightness.dark : Brightness.light,
                primaryColor: T.red,
                scaffoldBackgroundColor: dark
                    ? const Color(0xFF000000)
                    : const Color(0xFFF2F2F7),
                barBackgroundColor: CupertinoColors.transparent,
                textTheme: CupertinoTextThemeData(
                  textStyle: TextStyle(
                    fontFamily: T.font,
                    fontSize: 17,
                    color: dark
                        ? const Color(0xFFFFFFFF)
                        : const Color(0xFF000000),
                  ),
                ),
              ),
              child: GlassNavigationShell(
                // iOS 26/27 gel-morph navigation: pinned glass bars stay
                // above the Navigator and morph across pushes/pops.
                swipeCommitTransition: GlassSwipeCommitTransition.crossFade,
                child: child!,
              ),
            ),
          );
        },
      ),
      onGenerateRoute: appRouteGenerator,
      home: _entry(),
    );
  }
}
