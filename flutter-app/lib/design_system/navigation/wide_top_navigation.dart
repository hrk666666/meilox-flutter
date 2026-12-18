import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../tokens/device_info.dart';
import '../tokens/tokens.dart';
import 'navigation_config.dart';
import '../icons/sf_icon.dart';

/// The navigation chrome for the wide (tablet / landscape) layout.
///
/// Glasmio renders wide landscape windows with a *top* capsule instead of a
/// bottom bar (`adaptiveNavigationLayout` returns `TopTabs`), and MeiloX
/// drops the large title entirely (`showsLargeTitle = !device.usesWideLayout`).
///
/// The reference layout, from the original 2520x1680 tablet screenshots:
///   * a circular glass back button pinned to the top-left,
///   * one centred glass capsule holding sidebar-toggle + tabs + search,
///   * a small glass capsule of trailing actions at the top-right,
///   * content underneath, full width.
///
/// References:
///   io/github/neoruaa/glasmio/scaffold/GlasmioAdaptiveNavigation.kt
///   com/ljyh/mei/MainActivity.kt (`topBarMode`)
class WideTopNavigation extends StatelessWidget {
  const WideTopNavigation({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onTabSelected,
    this.onBack,
    this.onSearch,
    this.onSidebarToggle,
    this.trailingActions = const [],
  });

  /// Tab titles, in order.
  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback? onBack;
  final VoidCallback? onSearch;
  final VoidCallback? onSidebarToggle;
  final List<Widget> trailingActions;

  @override
  Widget build(BuildContext context) {
    final device = deviceInfoOf(context);
    final topInset = MediaQuery.paddingOf(context).top;

    return SizedBox(
      height: T.toolbarH + topInset,
      child: Stack(
        children: [
          // Leading back button — a standalone circular glass button. The
          // root shell has no back action, so it is omitted there.
          if (onBack != null)
            Positioned(
              left: T.portraitSideMargin,
              top: topInset + (T.toolbarH - T.iconButtonSize) / 2,
              child: _CircleButton(
                icon: SfSymbols.chevronLeft,
                onPressed: onBack,
                semanticLabel: '返回',
              ),
            ),

          // The centred capsule: sidebar toggle, tabs, search.
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: EdgeInsets.only(top: topInset + (T.toolbarH - 44) / 2),
              child: _TabCapsule(
                tabs: tabs,
                selectedIndex: selectedIndex,
                onTabSelected: onTabSelected,
                onSearch: onSearch,
                onSidebarToggle: onSidebarToggle,
              ),
            ),
          ),

          // Trailing actions, right-aligned in their own capsule.
          if (trailingActions.isNotEmpty)
            Positioned(
              right: T.portraitSideMargin,
              top: topInset + (T.toolbarH - 44) / 2,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: trailingActions,
              ),
            ),
        ],
      ),
    );
  }
}

/// The centred glass capsule that carries the tab strip.
class _TabCapsule extends StatelessWidget {
  const _TabCapsule({
    required this.tabs,
    required this.selectedIndex,
    required this.onTabSelected,
    this.onSearch,
    this.onSidebarToggle,
  });

  final List<String> tabs;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback? onSearch;
  final VoidCallback? onSidebarToggle;

  @override
  Widget build(BuildContext context) {
    // One continuous glass capsule holding sidebar toggle + tabs + search,
    // matching the original top-bar screenshot. Nested glass is avoided by
    // keeping the inner icons/labels as plain tappable controls.
    final content = T.contentOf(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 600),
      child: GlassContainer(
        shape: const LiquidRoundedSuperellipse(borderRadius: 100),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: SizedBox(
          height: 44,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _CapsuleIconButton(
                icon: SfSymbols.sidebarLeft,
                semanticLabel: '侧边栏',
                onTap: onSidebarToggle ?? () {},
              ),
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < tabs.length; i++)
                      _CapsuleTab(
                        label: tabs[i],
                        selected: i == selectedIndex,
                        onTap: () => onTabSelected(i),
                        color: content,
                      ),
                  ],
                ),
              ),
              _CapsuleIconButton(
                icon: SfSymbols.magnifyingglass,
                semanticLabel: '搜索',
                onTap: onSearch ?? () {},
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CapsuleIconButton extends StatelessWidget {
  const _CapsuleIconButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  final SfSymbol icon;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 44,
          child: Center(
            child: SfIcon(
              icon,
              size: 19,
              color: T.contentOf(context).withValues(alpha: 0.82),
            ),
          ),
        ),
      ),
    );
  }
}

class _CapsuleTab extends StatelessWidget {
  const _CapsuleTab({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.color,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 5),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? color.withValues(alpha: 0.10)
                : const Color(0x00000000),
            borderRadius: BorderRadius.circular(17),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: T.font,
              fontSize: 15,
              height: 1.2,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              color: selected ? color : color.withValues(alpha: 0.72),
            ),
          ),
        ),
      ),
    );
  }
}

/// A circular glass button, used for the wide-layout back affordance.
class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
  });

  final SfSymbol icon;
  final VoidCallback? onPressed;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      button: true,
      child: GlassIconButton(
        icon: SfIcon(icon, size: 20, color: T.contentOf(context)),
        size: T.iconButtonSize,
        onPressed: onPressed ?? () {},
      ),
    );
  }
}
