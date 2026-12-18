import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';

import '../design_system/navigation/player_route.dart';
import '../state/playback_state.dart';
import '../design_system/design_system.dart';
import '../domain/models.dart';
import '../state/settings_store.dart';
import 'explore_page.dart';
import 'home_page.dart';
import 'library_page.dart';
import 'player_page.dart';
import 'setting/settings_pages.dart';
import 'library_extra/library_pages.dart';

void openPlayer(BuildContext context) {
  Navigator.of(context).push(PlayerRoute<void>(
    settings: const RouteSettings(name: 'player'),
    builder: (_) => const PlayerPage(),
  ));
}

/// The root shell.
///
/// The tab set is configurable — the original lets the user show, hide and
/// reorder the pages between the pinned home and search tabs
/// (`NavigationLayout` in `MeloXNavigation.kt`). The search destination is a
/// route, not a page of the stack.
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.initialTab = 0});

  /// The index into [navigationConfig]'s *page* tabs (search excluded).
  final int initialTab;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late int _tab = widget.initialTab;

  /// The tabs that hold a page; the search tab is a route.
  List<AppTab> get _pageTabs =>
      navigationConfig.tabs.where((t) => t != AppTab.search).toList();

  void _select(int i) {
    final tabs = navigationConfig.tabs;
    if (i < tabs.length && tabs[i] == AppTab.search) {
      Navigator.of(context).pushNamed('search');
      return;
    }
    final pages = _pageTabs;
    final target = i < tabs.length ? pages.indexOf(_tabFor(i)) : -1;
    if (target < 0 || target == _tab) return;
    setState(() => _tab = target);
  }

  AppTab _tabFor(int barIndex) {
    final tabs = navigationConfig.tabs;
    return barIndex < tabs.length ? tabs[barIndex] : AppTab.home;
  }

  /// The configured tab's position, which is what the bar highlights.
  int get _barIndex {
    final tabs = navigationConfig.tabs;
    final index = tabs.indexWhere((t) => _pageTabs.contains(t) && t == _currentTab);
    return index < 0 ? 0 : index;
  }

  AppTab get _currentTab =>
      _pageTabs.isEmpty ? AppTab.home : _pageTabs[_tab.clamp(0, _pageTabs.length - 1)];

  /// Maps the configured tab onto the page that implements it.
  Widget _pageFor(AppTab tab) {
    final index = navigationConfig.tabs.indexOf(tab);
    switch (tab) {
      case AppTab.explore:
        return ExplorePage(
          tabIndex: index,
          onTabSelected: _select,
          onOpenPlayer: () => openPlayer(context),
        );
      case AppTab.library:
        return LibraryPage(
          tabIndex: index,
          onTabSelected: _select,
          onOpenPlayer: () => openPlayer(context),
        );
      case AppTab.search:
      case AppTab.settings:
        return SettingsRootPage(tabIndex: index, onTabSelected: _select);
      case AppTab.podcasts:
        return PodcastsPage();
      case AppTab.home:
        return HomePage(
          tabIndex: index,
          onTabSelected: _select,
          onOpenPlayer: () => openPlayer(context),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final presentation = navigationPresentationOf(context);

    if (presentation == NavigationPresentation.topTabs) {
      return _WideShell(
        tabs: navigationConfig.tabs,
        selected: _pageTabs.isEmpty ? AppTab.home : _pageTabs[_tab],
        onSelect: _select,
        pageFor: _pageFor,
      );
    }

    final pages = _pageTabs.map(_pageFor).toList();
    if (pages.isEmpty) {
      return const SizedBox.shrink();
    }

    return IndexedStack(
      index: _tab.clamp(0, pages.length - 1),
      children: pages,
    );
  }
}

/// The wide-layout shell: a glass sidebar on the left (GlasmioSidebar) and
/// the selected page on the right, with the floating mini player above it.
class _WideShell extends StatelessWidget {
  const _WideShell({
    required this.tabs,
    required this.selected,
    required this.onSelect,
    required this.pageFor,
  });

  final List<AppTab> tabs;
  final AppTab selected;
  final ValueChanged<int> onSelect;
  final Widget Function(AppTab tab) pageFor;

  static String _routeFor(AppTab tab) => switch (tab) {
        AppTab.home => 'home',
        AppTab.explore => 'find_music',
        AppTab.library => 'library',
        AppTab.podcasts => 'podcasts',
        AppTab.settings => 'setting',
        AppTab.search => 'search',
      };

  @override
  Widget build(BuildContext context) {
    if (navigationPresentationOf(context) != NavigationPresentation.topTabs) {
      return pageFor(selected);
    }
    final selectedRoute = _routeFor(selected);
    final navTabs = tabs.where((t) => t != AppTab.search).toList();
    final selectedIndex = navTabs.indexOf(selected);
    return ValueListenableBuilder<bool>(
      valueListenable: sidebarCollapsed,
      builder: (context, collapsed, _) {
        return Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(color: T.bgOf(context), child: pageFor(selected)),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: WideTopNavigation(
                tabs: navTabs.map((t) => t.title).toList(),
                selectedIndex: selectedIndex < 0 ? 0 : selectedIndex,
                onTabSelected: (i) {
                  sidebarCollapsed.value = true;
                  final idx = tabs.indexOf(navTabs[i]);
                  if (idx >= 0) onSelect(idx);
                },
                onSearch: () {
                  sidebarCollapsed.value = true;
                  final idx = tabs.indexOf(AppTab.search);
                  if (idx >= 0) onSelect(idx);
                },
                onSidebarToggle: () => sidebarCollapsed.value = false,
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 10,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 940),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: ValueListenableBuilder<Track>(
                      valueListenable: currentTrack,
                      builder: (_, t, _) => MiniPlayer(
                        track: t,
                        wide: true,
                        onTap: () => openPlayer(context),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: WideSidebarDrawer(
                expanded: !collapsed,
                onDismiss: () => sidebarCollapsed.value = true,
                sidebar: WideSidebar(
                  selectedRoute: selectedRoute,
                  onTabSelected: (tab) {
                    sidebarCollapsed.value = true;
                    final idx = tabs.indexOf(tab);
                    if (idx >= 0) onSelect(idx);
                  },
                  onLibraryPageSelected: (i) {
                    sidebarCollapsed.value = true;
                    SettingsStore.I.set('library.tab', i);
                    Navigator.of(context).pushNamed('library_category');
                  },
                  onSearchTap: () {
                    sidebarCollapsed.value = true;
                    Navigator.of(context).pushNamed('search');
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
