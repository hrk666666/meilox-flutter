import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../domain/models.dart';
import '../../state/playback_state.dart';
import '../surfaces/mini_player.dart';
import '../tokens/tokens.dart';
import 'navigation_config.dart';
import 'wide_top_navigation.dart';
import '../icons/sf_icon.dart';

/// Global sidebar collapse state (the toolbar toggle hides/shows it).
final ValueNotifier<bool> sidebarCollapsed = ValueNotifier<bool>(true);

/// UIKit sidebar width rule from Glasmio `adaptiveSidebarWidth`:
/// `width * 0.3125` clamped to 280..400 (320 max on narrow windows).
double adaptiveSidebarWidth(double width, double height) {
  final narrow = width < height;
  final maximum = narrow ? 320.0 : 400.0;
  return (width * .3125).clamp(280.0, maximum);
}

const sidebarLibraryPages = <(String, SfSymbol)>[
  ('歌曲', SfSymbols.heartFill),
  ('歌单', SfSymbols.musicNoteList),
  ('专辑', SfSymbols.musicNote),
  ('播客', SfSymbols.microphone),
  ('下载', SfSymbols.arrowDownCircleFill),
  ('云盘', SfSymbols.icloudFill),
  ('历史', SfSymbols.clockFill),
];

/// Glasmio `GlasmioSidebar` for wide windows.
///
/// Material: the sidebar uses the sidebar glass material (Navigation glass)
/// over the full height, with flat capsule rows. Selected row background is
/// `content @ 10%`, icon is accent-tinted at 20dp.
class WideSidebar extends StatefulWidget {
  const WideSidebar({
    super.key,
    required this.selectedRoute,
    required this.onTabSelected,
    required this.onLibraryPageSelected,
    required this.onSearchTap,
    this.selectedLibraryPage,
  });

  final String selectedRoute;
  final ValueChanged<AppTab> onTabSelected;
  final ValueChanged<int> onLibraryPageSelected;
  final VoidCallback onSearchTap;
  final int? selectedLibraryPage;

  @override
  State<WideSidebar> createState() => _WideSidebarState();
}

class _WideSidebarState extends State<WideSidebar> {
  bool _libraryExpanded = true;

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
    final width = MediaQuery.sizeOf(context).width;
    final height = MediaQuery.sizeOf(context).height;
    final w = adaptiveSidebarWidth(width, height);
    final pad = MediaQuery.paddingOf(context);
    final tabs = navigationConfig.tabs.where((t) => t != AppTab.search).toList();
    final selected = widget.selectedRoute;
    return SizedBox(
      width: w,
      child: ClipRect(
        child: GlassContainer(
          shape: const LiquidRoundedSuperellipse(borderRadius: 0),
          padding: EdgeInsets.only(
            left: 10,
            right: 10,
            top: pad.top + 8,
            bottom: pad.bottom + 10,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // GlasmioSidebarToolbar: height 62, title headline + toggle.
              SizedBox(
                height: 54,
                child: Row(
                  children: [
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'MeiloX',
                        style: TextStyle(
                          fontFamily: T.font,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: T.contentOf(context),
                        ),
                      ),
                    ),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => sidebarCollapsed.value = true,
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(
                          child: SfIcon(
                            SfSymbols.sidebarLeft,
                            size: 20,
                            color: T.contentOf(context),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // GlasmioSidebarSearchField: 44dp flat capsule, segmented bg.
              GestureDetector(
                onTap: widget.onSearchTap,
                behavior: HitTestBehavior.opaque,
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 11),
                  decoration: BoxDecoration(
                    color: T.systemGray5Of(context),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(
                    children: [
                      SfIcon(SfSymbols.magnifyingglass,
                          size: 16, color: T.secondaryOf(context)),
                      const SizedBox(width: 8),
                      Text('搜索', style: T.bodyOf(context).copyWith(color: T.secondaryOf(context))),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    for (final tab in tabs)
                      _SidebarRow(
                        title: tab.title,
                        icon: tab.icon,
                        selected: selected == _routeFor(tab),
                        onTap: () => widget.onTabSelected(tab),
                      ),
                    _SidebarSectionHeader(
                      title: '媒体库',
                      expanded: _libraryExpanded,
                      onTap: () => setState(() => _libraryExpanded = !_libraryExpanded),
                    ),
                    if (_libraryExpanded)
                      for (var i = 0; i < sidebarLibraryPages.length; i++)
                        _SidebarRow(
                          title: sidebarLibraryPages[i].$1,
                          icon: sidebarLibraryPages[i].$2,
                          selected: widget.selectedLibraryPage == i,
                          onTap: () => widget.onLibraryPageSelected(i),
                        ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarRow extends StatelessWidget {
  const _SidebarRow({
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final SfSymbol icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.only(left: 10, right: 16),
          decoration: BoxDecoration(
            color: selected
                ? T.contentOf(context).withValues(alpha: 0.10)
                : const Color(0x00000000),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 34,
                child: Center(
                  child: SfIcon(
                    icon,
                    size: 20,
                    color: T.accentOf(context),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: T.bodyOf(context),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarSectionHeader extends StatelessWidget {
  const _SidebarSectionHeader({
    required this.title,
    required this.expanded,
    required this.onTap,
  });

  final String title;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        padding: const EdgeInsets.only(left: 12, right: 16, top: 16),
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: T.rowSubtitleOf(context).copyWith(fontSize: 13),
              ),
            ),
            SfIcon(
              expanded ? SfSymbols.chevronDown : SfSymbols.chevronRight,
              size: 12,
              color: T.contentOf(context),
            ),
          ],
        ),
      ),
    );
  }
}

/// Animated wide-layout sidebar drawer: 20% scrim fades in while the sidebar
/// slides in from the left (300ms ease-out) and reverses on close.
class WideSidebarDrawer extends StatefulWidget {
  const WideSidebarDrawer({
    super.key,
    required this.expanded,
    required this.sidebar,
    required this.onDismiss,
  });

  final bool expanded;
  final Widget sidebar;
  final VoidCallback onDismiss;

  @override
  State<WideSidebarDrawer> createState() => _WideSidebarDrawerState();
}

class _WideSidebarDrawerState extends State<WideSidebarDrawer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      reverseDuration: const Duration(milliseconds: 240),
      value: widget.expanded ? 1 : 0,
    );
  }

  @override
  void didUpdateWidget(covariant WideSidebarDrawer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.expanded && !oldWidget.expanded) {
      _controller.forward();
    } else if (!widget.expanded && oldWidget.expanded) {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        // Drop the glass sidebar subtree completely once closed: keeping an
        // offscreen GlassContainer mounted wastes GPU and can flash on pop.
        if (!widget.expanded && _controller.isDismissed) {
          return const SizedBox.shrink();
        }
        final t = Curves.easeOutCubic.transform(_controller.value);
        final ignore = !widget.expanded && _controller.value == 0;
        return IgnorePointer(
          ignoring: ignore,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Opacity(
                opacity: 0.20 * t,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onDismiss,
                  child: const ColoredBox(color: Color(0xFF000000)),
                ),
              ),
              Positioned.fill(
                child: FractionalTranslation(
                  translation: Offset(-(1 - t), 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      height: double.infinity,
                      child: widget.sidebar,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Floating restore button when the sidebar is collapsed.
class SidebarRestoreButton extends StatelessWidget {
  const SidebarRestoreButton({super.key});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: GlassIconButton(
        icon: SfIcon(SfSymbols.sidebarLeft,
            size: 20, color: T.contentOf(context)),
        size: 44,
        onPressed: () => sidebarCollapsed.value = false,
      ),
    );
  }
}

/// Wraps a pushed route with the wide-layout top capsule and the sidebar
/// drawer (closed by default, matching the original tablet screenshots).
class WideAwareRoute extends StatelessWidget {
  const WideAwareRoute({
    super.key,
    required this.routeName,
    required this.child,
    required this.onTabSelected,
    required this.onLibraryPageSelected,
    required this.onSearchTap,
  });

  final String routeName;
  final Widget child;
  final ValueChanged<AppTab> onTabSelected;
  final ValueChanged<int> onLibraryPageSelected;
  final VoidCallback onSearchTap;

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
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= 600 && size.width > size.height;
    if (!wide) return child;
    final navTabs =
        navigationConfig.tabs.where((t) => t != AppTab.search).toList();
    final selectedIndex = navTabs.indexWhere((t) => _routeFor(t) == routeName);
    return ValueListenableBuilder<bool>(
      valueListenable: sidebarCollapsed,
      builder: (context, collapsed, _) {
        return PopScope(
          canPop: collapsed,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) sidebarCollapsed.value = true;
          },
          child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(color: T.bgOf(context), child: child),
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
                  onTabSelected(navTabs[i]);
                },
                onSearch: () {
                  sidebarCollapsed.value = true;
                  onSearchTap();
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
                        onTap: () => Navigator.of(context).pushNamed('player'),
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
                  selectedRoute: routeName,
                  onTabSelected: (tab) {
                    sidebarCollapsed.value = true;
                    onTabSelected(tab);
                  },
                  onLibraryPageSelected: (i) {
                    sidebarCollapsed.value = true;
                    onLibraryPageSelected(i);
                  },
                  onSearchTap: () {
                    sidebarCollapsed.value = true;
                    onSearchTap();
                  },
                ),
              ),
            ),
          ],
          ),
        );
      },
    );
  }
}
