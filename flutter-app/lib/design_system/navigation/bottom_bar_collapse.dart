import 'package:cupertino_ui/cupertino_ui.dart';

import '../tokens/tokens.dart';

/// The bottom-navigation collapse state.
///
/// The original folds the tab bar away when the user pulls past the end of
/// the list (`setEndpoint(compact = ...)` in `MeiloXNavigationScrollState`),
/// leaving the compact bar: a circular home button, the mini player and a
/// circular search button.
///
/// This controller reproduces that gesture: the progress runs 0 (expanded)
/// to 1 (compact), and the spring matches the original's
/// `nativeNavigationSpring(response = .3f)` — damping ratio 0.8, stiffness
/// `(2π / 0.3)²`.
class BottomBarCollapse extends ChangeNotifier {
  BottomBarCollapse();

  /// `nativeNavigationSpring(response = .3f)`.
  static final SpringDescription spring = SpringDescription(
    mass: 1,
    stiffness: 438.9,
    damping: 33.5,
  );

  /// How far past the end of the list the user must pull to fold the bar.
  static const double triggerDistance = 48;

  bool _compact = false;
  double _progress = 0;

  bool get isCompact => _compact;

  /// 0 = fully expanded, 1 = fully compact.
  double get progress => _progress;

  /// Whether the compact form is currently shown.
  bool get isCompactForm => _compact;

  /// Called by the scroll listener with the overscroll distance.
  void updateOverscroll(double overscroll) {
    final target = overscroll >= triggerDistance;
    if (target == _compact) return;
    _compact = target;
    _progress = target ? 1 : 0;
    notifyListeners();
  }

  /// Folds or unfolds the bar directly.
  void setCompact(bool compact) {
    if (compact == _compact) return;
    _compact = compact;
    _progress = compact ? 1 : 0;
    notifyListeners();
  }

  /// The height the navigation surface reserves.
  double reservation({bool topTabs = false}) {
    if (topTabs) {
      return T.miniHWide + T.barBottomMargin * 2;
    }
    return 58 + T.barBottomMargin;
  }
}

/// The shared collapse controller.
final BottomBarCollapse bottomBarCollapse = BottomBarCollapse();
