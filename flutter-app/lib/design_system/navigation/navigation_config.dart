import 'package:cupertino_ui/cupertino_ui.dart';
import '../icons/sf_icon.dart';

/// The tab destinations, mirroring MeiloX's `AppTab` enum.
///
/// The original makes the tab bar *configurable*: `Home` is always first,
/// `Search` is always last, and the pages in between can be shown, hidden
/// and reordered from the settings screen (`NavigationLayout` in
/// `MeloXNavigation.kt`).
enum AppTab {
  home('首页', SfSymbols.houseFill),
  explore('发现', SfSymbols.safariFill),
  library('媒体库', SfSymbols.musicNoteList),
  podcasts('播客', SfSymbols.dotRadiowavesLeftAndRight),
  settings('设置', SfSymbols.gear),
  search('搜索', SfSymbols.magnifyingglass);

  const AppTab(this.title, this.icon);

  final String title;
  final SfSymbol icon;

  /// `Home` and `Search` are pinned to the ends of the bar.
  bool get isPinned => this == AppTab.home || this == AppTab.search;
}

/// The user's tab configuration.
///
/// Mirrors `NavigationLayout`: an ordered list of visible tabs, with the
/// home page first and the search page last.
class NavigationConfig extends ChangeNotifier {
  NavigationConfig({
    List<AppTab>? visible,
    List<AppTab>? order,
  }) : _visible = visible ?? _defaultVisible,
        _order = order ?? _defaultOrder;

  /// The tabs shown when nothing has been customised.
  ///
  /// `normalizeVisibleTabs` in the original builds the default as
  /// Home, the movable primary pages, then Search.
  static final List<AppTab> _defaultVisible = [
    AppTab.home,
    AppTab.explore,
    AppTab.library,
    AppTab.settings,
    AppTab.search,
  ];

  static final List<AppTab> _defaultOrder = List<AppTab>.from(_defaultVisible);

  List<AppTab> _visible;
  List<AppTab> _order;

  /// The visible tabs, in display order.
  List<AppTab> get tabs {
    final ordered = _order.where(_visible.contains).toList();
    // Home first, Search last — the original enforces both.
    ordered.remove(AppTab.home);
    ordered.remove(AppTab.search);
    return [AppTab.home, ...ordered, AppTab.search];
  }

  bool isVisible(AppTab tab) => _visible.contains(tab);

  /// Toggles a tab's visibility. The pinned tabs cannot be hidden.
  void setVisible(AppTab tab, bool visible) {
    if (tab.isPinned) return;
    if (visible) {
      if (!_visible.contains(tab)) _visible = [..._visible, tab];
    } else {
      _visible = _visible.where((t) => t != tab).toList();
    }
    _syncOrder();
    notifyListeners();
  }

  /// Moves a tab to a new position.
  void move(AppTab tab, int index) {
    if (tab.isPinned) return;
    _order = [..._order]..remove(tab);
    final clamped = index.clamp(0, _order.length);
    _order.insert(clamped, tab);
    _syncOrder();
    notifyListeners();
  }

  /// Restores the default configuration.
  void reset() {
    _visible = List<AppTab>.from(_defaultVisible);
    _order = List<AppTab>.from(_defaultOrder);
    notifyListeners();
  }

  /// Applies an explicit visible set + order (used by 内容设置).
  void apply(List<AppTab> ordered, Set<AppTab> visible) {
    _visible = visible.toList();
    _order = ordered.toList();
    _syncOrder();
    notifyListeners();
  }

  void _syncOrder() {
    final next = <AppTab>[];
    for (final t in _order) {
      if (_visible.contains(t)) next.add(t);
    }
    for (final t in _visible) {
      if (!next.contains(t)) next.add(t);
    }
    _order = next;
  }
}

/// The shared configuration instance.
final NavigationConfig navigationConfig = NavigationConfig();
