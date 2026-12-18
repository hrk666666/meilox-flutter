import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../navigation/bottom_bar_collapse.dart';
import '../tokens/tokens.dart';
import 'springs.dart';

/// Lets a widget passed through [CollapsingGlassPage.appBarActions] declare
/// how it maps onto the official pinning data model ([GlassBarItem]).
///
/// Widgets that do not implement this contract are wrapped as passive
/// [GlassBarItem.custom] slots.
abstract interface class PinnedBarActionConvertible {
  GlassBarItem toGlassBarItem();
}

/// A glass page whose large title collapses into the navigation bar, the way
/// iOS 26/27 large titles behave.
///
/// The same [ValueNotifier] drives both the navigation-bar title and the
/// large title, so the two can never disagree.
class CollapsingGlassPage extends StatefulWidget {
  const CollapsingGlassPage({
    super.key,
    required this.title,
    required this.bodyBuilder,
    this.appBarActions = const [],
    this.bottomBar,
    this.background,
    this.showsLargeTitle = true,
    this.showBack = true,
  });

  final String title;
  final Widget Function(
    BuildContext context,
    ScrollController controller,
    ValueListenable<double> collapse,
  )
  bodyBuilder;
  final List<Widget> appBarActions;
  final Widget? bottomBar;
  final Widget? background;

  /// MeiloX passes `showsLargeTitle = !device.usesWideLayout` — the wide
  /// layout drops the large title entirely.
  final bool showsLargeTitle;

  /// Root tab pages have no back button even when pushed directly by the
  /// screenshot launcher.
  final bool showBack;

  @override
  State<CollapsingGlassPage> createState() => _CollapsingGlassPageState();
}

class _CollapsingGlassPageState extends State<CollapsingGlassPage>
    with SingleTickerProviderStateMixin {
  final _controller = ScrollController();
  final _collapse = ValueNotifier<double>(0);

  /// Continuous scroll-edge progress, matching Glasmio's
  /// `rememberGlasmioHeaderScrollEdge`: offset / 56dp clamped to 0..1. The
  /// top bar blur fades in with the finger instead of pulsing on the title
  /// breakpoint.
  final _edge = ValueNotifier<double>(0);

  late final AnimationController _collapseAnimation =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 420),
      )..addListener(() {
        final v = _collapseAnimation.value;
        if ((v - _collapse.value).abs() > 0.0005) _collapse.value = v;
      });

  bool _collapsed = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  /// Updates the collapse state from the scroll position.
  ///
  /// The state machine mirrors Glasmio's `nextCollapsed`: the title stays
  /// collapsed while anything below the first screen is visible, and the
  /// hysteresis between the enter and exit breakpoints keeps it stable near
  /// the boundary.
  void _onScroll() {
    if (!_controller.hasClients) return;

    final offset = _controller.offset;
    // The scroll-edge material fades in with the finger on every layout,
    // including wide layouts that have no large title (upstream keeps
    // `rememberGlasmioHeaderScrollEdge` independent of `showsLargeTitle`).
    final edge = (offset / CollapseMotion.enterBreakpoint).clamp(0.0, 1.0);
    if ((edge - _edge.value).abs() > 0.001) _edge.value = edge;
    if (!widget.showsLargeTitle) return;
    final collapsed = CollapseMotion.isCollapsed(
      collapsed: _collapsed,
      firstVisibleItemIndex: offset > CollapseMotion.enterBreakpoint ? 1 : 0,
      firstVisibleItemScrollOffset: offset,
    );
    if (collapsed == _collapsed) return;

    _collapsed = collapsed;
    // The curve matches Glasmio's `HeaderSprings.geometry`
    // (Spring(duration: 0.416, bounce: 0.25)).
    _collapseAnimation.animateTo(
      collapsed ? 1 : 0,
      curve: Curves.easeOutCubic,
      duration: const Duration(milliseconds: 420),
    );
  }

  /// Reports the end-pull distance so the bottom bar can fold.
  ///
  /// The original folds the navigation bar when the user pulls past the end
  /// of the list (`setEndpoint(compact = ...)` in
  /// `MeiloXNavigationScrollState`).
  bool _onScrollEnd(ScrollEndNotification notification) {
    final metrics = notification.metrics;
    if (metrics.extentBefore <= 0) return false;
    final overscroll = metrics.pixels - metrics.maxScrollExtent;
    if (overscroll > 0) {
      bottomBarCollapse.updateOverscroll(overscroll);
    }
    return false;
  }

  /// Converts the page's widget actions into declarative [GlassBarItem]s.
  ///
  /// Wrapping spacer-only widgets are dropped; known actions expose their
  /// icon/callback through [PinnedBarActionConvertible].
  List<GlassBarItem> _pinnedBarItems() {
    final items = <GlassBarItem>[];
    for (final action in widget.appBarActions) {
      if (action is SizedBox || action is Spacer) continue;
      if (action is PinnedBarActionConvertible) {
        items.add((action as PinnedBarActionConvertible).toGlassBarItem());
      } else if (action is GlassIconButton) {
        items.add(
          GlassBarItem.icon(
            icon: action.icon,
            onTap: action.onPressed ?? () {},
            enabled: action.onPressed != null,
            label: action.semanticLabel,
          ),
        );
      } else {
        items.add(GlassBarItem.custom(child: action));
      }
    }
    return items;
  }

  @override
  void dispose() {
    _controller.dispose();
    _collapse.dispose();
    _edge.dispose();
    _collapseAnimation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      // Upstream `GlasmioPageBody` owns the top scroll-edge treatment itself
      // (`scrollEdgeContentFade` + `progressiveBlurBackdrop`); the scaffold
      // must not add its own soft edge fade or the pinned bar its iOS 27
      // full-width blur + hairline (that produced two stacked blurs and a
      // visible divider on the home page).
      edgeFade: false,
      background:
          widget.background ??
          ColoredBox(color: T.groupedBackgroundOf(context)),
      // Official pinned bar: inside the app's GlassNavigationShell the back
      // button and action capsules stay fixed above the Navigator and morph
      // across routes (iOS 26/27 gel-morph navigation).
      appBar: GlassAppBar.pinned(
        routeTitle: widget.title,
        surfaceStyle: GlassAppBarSurfaceStyle.transparent,
        backButton: widget.showBack,
        onBack: widget.showBack ? () => Navigator.of(context).maybePop() : null,
        actions: _pinnedBarItems(),
        title: ValueListenableBuilder<double>(
          valueListenable: _collapse,
          builder: (_, v, _) => Opacity(
            opacity: v,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(widget.title, style: T.navTitleOf(context)),
            ),
          ),
        ),
      ),
      bottomBar: widget.bottomBar,
      body: NotificationListener<ScrollEndNotification>(
        onNotification: _onScrollEnd,
        child: Stack(
          fit: StackFit.expand,
          children: [
            widget.bodyBuilder(context, _controller, _collapse),
            // Scroll-edge material — upstream GlasmioPageBody.
            ValueListenableBuilder<double>(
              valueListenable: _edge,
              builder: (context, edge, _) {
                final base = widget.background is ColoredBox
                    ? (widget.background! as ColoredBox).color
                    : T.bgOf(context);
                return GlasmioScrollEdgeMaterial(progress: edge, base: base);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Large title that collapses away as the page scrolls.
///
/// Mirrors MeiloX's `meiloxLargeTitleMotion`:
///   alpha = 1 - collapse
///   scale = 1 - 0.04 * collapse, origin (0, .5)
///   blur  = 6dp * collapse
class FadingLargeTitle extends StatelessWidget {
  const FadingLargeTitle({
    super.key,
    required this.text,
    required this.collapse,
    this.padding = const EdgeInsets.fromLTRB(T.pageH, 6, T.pageH, 0),
  });

  final String text;
  final ValueListenable<double> collapse;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: ValueListenableBuilder<double>(
        valueListenable: collapse,
        builder: (_, v, _) {
          final c = v.clamp(0.0, 1.0);
          return Transform(
            alignment: Alignment.centerLeft,
            transform: Matrix4.identity()
              ..scaleByDouble(1 - 0.04 * c, 1 - 0.04 * c, 1.0, 1.0),
            child: Opacity(
              opacity: 1 - c,
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: 6 * c, sigmaY: 6 * c),
                child: Text(text, style: T.largeTitleOf(context)),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Upstream `GlasmioPageBody` top scroll-edge treatment, shared by every
/// page that draws its own scroll view (large-title pages and the playlist
/// detail page):
///
/// - `progressiveBlurBackdrop(maxRadius = 10dp)`: Gaussian sigma = radius/2,
///   linear falloff from 1 at the top edge to 0 at the band bottom
///   (`headerHeight + 34dp`), no tint;
/// - `scrollEdgeContentFade(progress, headerHeight = top + 62dp)`: solid
///   background veil at `0.75` alpha from the safe-area top to the toolbar
///   bottom, then transparent. The veil reaches zero before the blur band
///   ends, so there is no opaque edge or divider line.
///
/// [progress] is the continuous scroll-edge progress (0 = at rest, 1 = the
/// header material fully shown); the whole material fades in with it.
class GlasmioScrollEdgeMaterial extends StatelessWidget {
  const GlasmioScrollEdgeMaterial({
    super.key,
    required this.progress,
    required this.base,
  });

  final double progress;
  final Color base;

  @override
  Widget build(BuildContext context) {
    final e = progress.clamp(0.0, 1.0);
    if (e <= 0.001) return const SizedBox.shrink();
    final top = MediaQuery.paddingOf(context).top;
    final header = top + T.toolbarH;
    final band = header + 34;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: band,
      child: IgnorePointer(
        child: Opacity(
          opacity: e,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ProgressiveBlur(
                maxSigma: 5,
                falloff: 1.0,
                direction: ProgressiveBlurDirection.topToBottom,
              ),
              // `scrollEdgeContentFade` veil: 0.75 solid up to the safe-area
              // top, linear to 0 at the toolbar bottom. Painted as horizontal
              // strips with explicit colour interpolation because the
              // Impeller GLES software path renders an alpha-interpolating
              // LinearGradient as a hard step (same issue as the player
              // scrim).
              CustomPaint(
                painter: _ScrollEdgeVeilPainter(
                  base: base,
                  top: top,
                  header: header,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScrollEdgeVeilPainter extends CustomPainter {
  const _ScrollEdgeVeilPainter({
    required this.base,
    required this.top,
    required this.header,
  });

  final Color base;
  final double top;
  final double header;

  static const _alpha = 0.75;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    if (h <= 0) return;
    final fadeEnd = header.clamp(top + 1.0, h);
    final paint = Paint();
    const step = 1.0;
    for (double y = 0; y < h; y += step) {
      final mid = y + step / 2;
      double a;
      if (mid <= top) {
        a = _alpha;
      } else if (mid < fadeEnd) {
        a = _alpha * (1 - (mid - top) / (fadeEnd - top));
      } else {
        a = 0;
      }
      if (a <= 0) break;
      paint.color = base.withValues(alpha: a);
      final y1 = (mid + step / 2).clamp(0.0, h);
      canvas.drawRect(Rect.fromLTRB(0, y, size.width, y1), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ScrollEdgeVeilPainter old) =>
      old.base != base || old.top != top || old.header != header;
}
