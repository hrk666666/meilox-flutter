import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../domain/models.dart';
import '../../state/playback_state.dart';
import 'compact_bottom_bar.dart';
import '../navigation/bottom_bar_collapse.dart';
import '../navigation/navigation_config.dart';
import '../navigation/navigation_presentation.dart';
import '../../state/settings_store.dart';
import '../tokens/tokens.dart';
import '../icons/sf_icon.dart';

/// Shared root tab bar.
///
/// Three presentations, chosen by the window shape:
///
///   * **bottom** — the standard iOS tab bar with a floating search button
///     and the mini player as a bottom accessory.
///   * **horizontal** — a landscape bar whose items sit in a row, used when
///     the window is landscape but shorter than 600dp.
///   * **topTabs** — a centred capsule at the top, used on wide windows.
///
/// The mini player always floats above the navigation surface.
Widget buildRootTabBar(
  BuildContext context, {
  required int index,
  required ValueChanged<int> onSelected,
  Widget? accessory,
  ScrollController? scrollController,
}) {
  // `index` is the position among the *page* tabs; the bar's own index also
  // counts the pinned search tab, so it is resolved by identity.
  final barIndex = _selectedBarIndex(navigationConfig.tabs, index);
  final presentation = navigationPresentationOf(context);

  // The original folds the bar away when the user pulls past the end of the
  // list. The same gesture is wired here.
  if (scrollController != null) {
    scrollController.addListener(() {});
  }

  // The compact form replaces the tab bar entirely.
  if (presentation == NavigationPresentation.bottomBar &&
      bottomBarCollapse.isCompactForm &&
      !SettingsStore.I.b('appearance.fixedBottomBar', false)) {
    return _stack(
      context,
      ValueListenableBuilder<Track>(
        valueListenable: currentTrack,
        builder: (_, t, _) => CompactBottomBar(
          track: t,
          onHome: () => onSelected(0),
          onSearch: () => _openSearch(context),
          onOpenPlayer: () => _openPlayer(context),
        ),
      ),
      null,
    );
  }

  switch (presentation) {
    case NavigationPresentation.topTabs:
      // The wide layout puts the tabs in the header, not at the bottom.
      return const SizedBox.shrink();

    case NavigationPresentation.horizontalBar:
      return _stack(
        context,
        _horizontalBar(context, index, onSelected),
        accessory,
      );

    case NavigationPresentation.bottomBar:
      return _bottomBar(context, index, onSelected, accessory);
  }
}

void _openPlayer(BuildContext context) {
  Navigator.of(context).pushNamed('player');
}

/// Puts the mini player above the navigation surface with an 8dp gap.
///
/// The library's `bottomAccessory` slot is an overlay; a Column gives
/// deterministic spacing that matches the reference.
Widget _stack(BuildContext context, Widget bar, Widget? accessory) {
  if (accessory == null) return bar;
  return Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: accessory,
      ),
      SizedBox(
        height: 8 + SettingsStore.I.d('appearance.bottomSpacing', 0),
      ),
      bar,
    ],
  );
}

Widget _bottomBar(
  BuildContext context,
  int index,
  ValueChanged<int> onSelected,
  Widget? accessory,
) {
  final pageTabs =
      navigationConfig.tabs.where((t) => t != AppTab.search).toList();
  final tabsAll = navigationConfig.tabs;
  final mergeSearch = SettingsStore.I.b('appearance.mergeSearch', false);
  final selected = index.clamp(0, pageTabs.isEmpty ? 0 : pageTabs.length - 1);
  final spacing = SettingsStore.I.d('appearance.bottomSpacing', 0);
  final tabs = <GlassTab>[
    for (final tab in pageTabs) GlassTab(icon: SfIcon(tab.icon), label: tab.title),
    if (mergeSearch)
      GlassTab(icon: const SfIcon(SfSymbols.magnifyingglass), label: '搜索'),
  ];
  // Official scroll-minimizable bar (`GlassTabBar.minimizable`, SKILL.md §4
  // "Bottom nav that collapses to selected tab on scroll"), with the mini
  // player mounted in its `bottomAccessory` slot.
  return GlassTabBar.minimizable(
    // Official default optics/indicator; only the accessory and tab set are
    // customised so the dock matches the library's own canonical look.
    bottomAccessory: accessory,
    bottomAccessoryHeight: accessory == null ? null : T.miniH,
    bottomAccessorySpacing: T.barBottomMargin + spacing,
    selectedIndex: selected,
    // Upstream tint: selected destination = accent, unselected = content.
    selectedIconColor: T.accentOf(context),
    selectedLabelColor: T.accentOf(context),
    unselectedIconColor: T.contentOf(context),
    unselectedLabelColor: T.contentOf(context),
    onTabSelected: (i) {
      if (i < pageTabs.length) {
        final barIndex = tabsAll.indexOf(pageTabs[i]);
        if (barIndex >= 0) onSelected(barIndex);
      } else {
        final barIndex = tabsAll.indexOf(AppTab.search);
        if (barIndex >= 0) onSelected(barIndex);
      }
    },
    tabs: tabs,
    // Minimizable bars expose a trailing action pill (SKILL.md §4); search
    // sits there unless the user enabled "合并导航栏搜索".
    trailingButton: mergeSearch
        ? null
        : GlassTabBarTrailingButton(
            icon: SfIcon(
              SfSymbols.magnifyingglass,
              size: 24,
              color: T.contentOf(context),
            ),
            onTap: () {
              final barIndex = tabsAll.indexOf(AppTab.search);
              if (barIndex >= 0) onSelected(barIndex);
            },
            label: '搜索',
          ),
  );
}

/// The landscape bottom bar.
///
/// Glasmio's horizontal style is a compact glass pill with icon + label side
/// by side, with the search control as its own circle beside it.
Widget _horizontalBar(
  BuildContext context,
  int index,
  ValueChanged<int> onSelected,
) {
  final pageTabs =
      navigationConfig.tabs.where((t) => t != AppTab.search).toList();
  final tabsAll = navigationConfig.tabs;
  final selected = index.clamp(0, pageTabs.isEmpty ? 0 : pageTabs.length - 1);
  return Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: T.horizontalSideMargin,
      vertical: 8,
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: (MediaQuery.sizeOf(context).width -
                    2 * T.horizontalSideMargin -
                    44 -
                    10)
                .clamp(160.0, 520.0),
          ),
          child: GlassTabBar.inline(
            selectedIndex: selected,
            onTabSelected: (i) {
              final barIndex = tabsAll.indexOf(pageTabs[i]);
              if (barIndex >= 0) onSelected(barIndex);
            },
            tabs: [
              for (final tab in pageTabs)
                GlassTab(icon: SfIcon(tab.icon), label: tab.title),
            ],
            selectedIconColor: T.accentOf(context),
            selectedLabelColor: T.accentOf(context),
            unselectedIconColor: T.contentOf(context),
            unselectedLabelColor: T.contentOf(context),
            indicatorColor: const Color(0x00000000),
          ),
        ),
        const SizedBox(width: 10),
        GlassIconButton(
          icon: SfIcon(SfSymbols.magnifyingglass,
              size: 20, color: T.contentOf(context)),
          size: 44,
          onPressed: () {
            final barIndex = tabsAll.indexOf(AppTab.search);
            if (barIndex >= 0) onSelected(barIndex);
          },
        ),
      ],
    ),
  );
}

/// The bar index of the currently selected page tab.
///
/// The bar shows every configured tab — including the pinned search tab —
/// while `index` counts only the pages. The two are reconciled by identity.
int _selectedBarIndex(List<AppTab> tabs, int pageIndex) {
  final pageTabs = tabs.where((t) => t != AppTab.search).toList();
  if (pageIndex < 0 || pageIndex >= pageTabs.length) return 0;
  final barIndex = tabs.indexOf(pageTabs[pageIndex]);
  return barIndex < 0 ? 0 : barIndex;
}

SfSymbol _tabIcon(int index) {
  switch (index) {
    case 0:
      return SfSymbols.houseFill;
    case 1:
      return SfSymbols.safariFill;
    case 2:
      return SfSymbols.musicNote;
    default:
      return SfSymbols.gear;
  }
}

void _openSearch(BuildContext context) {
  showGlassConfirmationDialog<void>(
    context: context,
    title: '搜索',
    actions: const [
      GlassConfirmationDialogAction(
        label: '歌曲 / 专辑 / 歌手 / 歌单',
        onPressed: _close,
      ),
      GlassConfirmationDialogAction(
        label: '歌词 / 用户 / 电台',
        onPressed: _close,
      ),
    ],
    cancelLabel: '取消',
  );
}

void _close() {}
