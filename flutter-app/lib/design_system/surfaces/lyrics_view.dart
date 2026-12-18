import 'dart:async';
import 'dart:io' show Platform;
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/widgets.dart';

import '../../domain/lyrics.dart';
import '../../state/settings_store.dart';
import '../tokens/tokens.dart';

/// Apple Music-style synchronized lyrics surface, ported 1:1 from MeiloX
/// Android's `LyricScreen` + `PlayerLyricsView` (com.mocharealm.accompanist
/// `SyncedLineText`):
/// - focused line: white, full brightness, scale 1.0, optional soft glow;
/// - inactive lines: white dimmed to 40% RGB brightness, scale 0.98, blurred
///   by distance (distance capped at 4, 3px per step);
/// - translation 18sp bold white at 40% alpha, romanization 50% of primary at
///   normal weight white 60%;
/// - row padding 8dp vertical / 16dp horizontal, 1dp row separation,
///   line height 1.2em, 2dp gap between primary / translation / romanization;
/// - top edge fade (60dp in portrait, 20dp landscape), no bottom fade;
/// - list auto-follows playback but stops while the user is browsing.
///
/// Screenshot automation signal: set to true once the mid-song hook has
/// parked the list and picked the focused line, so the tour can capture right
/// away instead of sleeping a fixed number of seconds.
class LyricsMidHook {
  static final ValueNotifier<bool> ready = ValueNotifier<bool>(false);
}

/// No glass widgets are used here — this is content over the player wash.
class LyricsView extends StatefulWidget {
  const LyricsView({
    super.key,
    required this.sheet,
    required this.position,
    required this.duration,
    this.onSeek,
    this.focusRatio = 0.30,
    this.horizontalPadding = 12,
    this.showHeader = false,
    this.header,
    this.bottomOverlayHeight = 0,
    this.compact = false,
    this.topFadeHeight = 60,
    this.bottomFadeHeight = 0,
  });

  final LyricSheet sheet;
  final Duration position;
  final Duration duration;
  final ValueChanged<Duration>? onSeek;

  /// Where the active line sits in the viewport (0 = top, 1 = bottom).
  final double focusRatio;

  /// Horizontal inset of the lyric text inside the viewport. The original
  /// reserves 28dp portrait and 16dp landscape (12dp container + 16dp row).
  final double horizontalPadding;
  final bool showHeader;
  final Widget? header;
  final double bottomOverlayHeight;
  final bool compact;
  final double topFadeHeight;
  final double bottomFadeHeight;

  @override
  State<LyricsView> createState() => _LyricsViewState();
}

class _LyricsViewState extends State<LyricsView> {
  final ScrollController _scroll = ScrollController();
  Timer? _settle;
  bool _userScrolling = false;
  int _lastFollowedIndex = -2;
  Timer? _midTimer;
  int? _hookActive;
  final Map<int, GlobalKey> _rowKeys = {};

  /// Screenshot hook: park the list in the middle of the lyrics so the
  /// capture shows mid-song lines instead of the opening lines.
  bool get _midHook => Platform.environment['MEILOX_LYRICS_MID'] == '1';

  // Measured row heights keep the follow target accurate when a translation
  // appears on the focused line.
  final Map<int, double> _heights = {};

  bool get _translationOn => SettingsStore.I.b('lyrics.translation', true);
  bool get _romanizationOn => SettingsStore.I.b('lyrics.romanization', true);
  bool get _glowOn => SettingsStore.I.b('lyrics.glow', true);

  // Original defaults: NormalLyricTextSize Size28 / Translation Size18.
  double get _primarySize => SettingsStore.I.d('lyrics.primarySize', 28);
  double get _secondarySize => SettingsStore.I.d('lyrics.secondarySize', 18);

  FontWeight get _primaryWeight =>
      FontWeight.values[(SettingsStore.I.i('lyrics.primaryWeight', 700) ~/ 100)
          .clamp(0, 8)];
  FontWeight get _secondaryWeight =>
      FontWeight.values[(SettingsStore.I.i('lyrics.secondaryWeight', 700) ~/
              100)
          .clamp(0, 8)];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    if (_midHook) LyricsMidHook.ready.value = false;
  }

  GlobalKey _rowKey(int i) => _rowKeys.putIfAbsent(i, () => GlobalKey());

  /// With the screenshot hook active, the focused row is whichever line sits
  /// nearest the focus anchor once the list has parked — exactly like a real
  /// playback frame, so no line can end up off-screen and unhighlighted.
  void _updateHookActive() {
    if (!mounted || !_midHook) return;
    final root = context.findRenderObject();
    if (root is! RenderBox || !root.hasSize) return;
    final anchor = root.size.height * widget.focusRatio;
    final lines = widget.sheet.lines;
    int? bestIdx;
    double? bestDist;
    int visualLength(String s) =>
        s.replaceAll(RegExp(r'\s+'), '').length;
    bool goodRow(int i) =>
        i < lines.length &&
        visualLength(lines[i].text) >= 5 &&
        (lines[i].hasTranslation || visualLength(lines[i].text) >= 8);
    for (final pass in [true, false]) {
      for (final entry in _rowKeys.entries) {
        if (pass && !goodRow(entry.key)) continue;
        final ro = entry.value.currentContext?.findRenderObject();
        if (ro is! RenderBox || !ro.attached || !ro.hasSize) continue;
        final top = ro.localToGlobal(Offset.zero, ancestor: root).dy;
        final center = top + ro.size.height * 0.5;
        final d = (center - anchor).abs();
        if (bestDist == null || d < bestDist) {
          bestDist = d;
          bestIdx = entry.key;
        }
      }
      if (bestIdx != null) break;
    }
    if (bestIdx != null && bestIdx != _hookActive) {
      setState(() => _hookActive = bestIdx);
    }
  }

  @override
  void dispose() {
    _midTimer?.cancel();
    _settle?.cancel();
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _scheduleMidScroll() {
    if (!_midHook) return;
    _midTimer?.cancel();
    LyricsMidHook.ready.value = false;
    var ticks = 0;
    var lastMax = -1.0;
    _midTimer = Timer.periodic(const Duration(milliseconds: 120), (timer) {
      if (!mounted || !_scroll.hasClients) return;
      final pos = _scroll.position;
      if (!pos.hasContentDimensions) return;
      final maxExt = pos.maxScrollExtent;
      if (maxExt <= 0) return;
      // `ListView.builder` only estimates maxScrollExtent until the tail rows
      // are laid out; walk to the bottom first so the real extent is known,
      // then park around the middle of the song.
      if (ticks < 6) {
        pos.jumpTo(maxExt);
      } else {
        pos.jumpTo((maxExt * 0.48).clamp(0.0, maxExt));
        if (lastMax >= 0 && (maxExt - lastMax).abs() < 1.0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _updateHookActive();
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              _updateHookActive();
              LyricsMidHook.ready.value = true;
            });
          });
          timer.cancel();
        }
      }
      ticks++;
      if (ticks >= 20) {
        timer.cancel();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _updateHookActive();
          LyricsMidHook.ready.value = true;
        });
      }
      lastMax = maxExt;
    });
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_midHook) return;
    if (!_userScrolling) return;
    _settle?.cancel();
    _settle = Timer(const Duration(milliseconds: 1100), () {
      if (!mounted) return;
      if (mounted) setState(() => _userScrolling = false);
      _lastFollowedIndex = -2; // force a re-follow after the idle delay
      _follow(animated: true);
    });
  }

  void _follow({required bool animated}) {
    if (!_scroll.hasClients || _userScrolling || _midHook) return;
    final sheet = widget.sheet;
    if (sheet.isEmpty) return;
    final idx = sheet
        .activeIndex(widget.position)
        .clamp(0, sheet.lines.length - 1);
    if (idx == _lastFollowedIndex) return;
    _lastFollowedIndex = idx;

    final viewport = _scroll.position.viewportDimension;
    final anchor = viewport * widget.focusRatio;
    double offset = -anchor;
    for (var i = 0; i < idx; i++) {
      offset += (_heights[i] ?? _estimatedRowHeight(i)) + _rowGap;
    }
    final target = offset.clamp(
      _scroll.position.minScrollExtent,
      _scroll.position.maxScrollExtent,
    );
    if (animated) {
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scroll.jumpTo(target);
    }
  }

  double _estimatedRowHeight(int i) {
    final line = widget.sheet.lines[i];
    // 1.2em line height, 8dp top + 8dp bottom padding, 1dp separation.
    var h = _primarySize * 1.2 + 17;
    if (_translationOn && line.hasTranslation) {
      h += 2 + _secondarySize * 1.2;
    }
    if (_romanizationOn && line.hasRomanization) {
      h += 2 + (_primarySize * 0.5).clamp(12.0, 99.0) * 1.2;
    }
    return h;
  }

  static const double _rowGap = 1;

  @override
  void didUpdateWidget(covariant LyricsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sheet != widget.sheet) {
      _heights.clear();
      _rowKeys.clear();
      _hookActive = null;
      _lastFollowedIndex = -2;
      if (widget.sheet.lines.isNotEmpty) _scheduleMidScroll();
    }
    if (oldWidget.position != widget.position) {
      _follow(animated: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sheet = widget.sheet;
    if (sheet.isEmpty) {
      return Center(
        child: Text(
          sheet.error ?? '暂无歌词',
          style: TextStyle(
            fontFamily: T.font,
            fontSize: 18,
            color: const Color(0xFFFFFFFF).withValues(alpha: 0.7),
          ),
        ),
      );
    }

    // The screenshot hook pretends playback is midway through the song so the
    // captured lines show a real focused row with dimmed/blurred neighbours.
    final active = _midHook
        ? (_hookActive ?? _midHookActiveIndex(sheet))
        : sheet.activeIndex(widget.position);

    final list = ListView.builder(
      controller: _scroll,
      padding: EdgeInsets.only(bottom: widget.bottomOverlayHeight + 24),
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      itemCount: sheet.lines.length,
      itemBuilder: (context, i) => _buildRow(context, i, active),
    );

    // Original `lyricEdgeFadeBrush`: opaque body with a transparent top edge
    // over `topFadeHeight`, no bottom fade unless explicitly requested.
    final masked = LayoutBuilder(
      builder: (context, constraints) {
        final h = constraints.maxHeight;
        final topFraction =
            h <= 0 ? 0.0 : (widget.topFadeHeight / h).clamp(0.0, 1.0);
        final bottomFraction = h <= 0
            ? 0.0
            : (widget.bottomFadeHeight / h).clamp(0.0, 1.0 - topFraction);
        return ShaderMask(
          shaderCallback: (Rect bounds) {
            return LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                const Color(0x00000000),
                const Color(0xFFFFFFFF),
                const Color(0xFFFFFFFF),
                if (widget.bottomFadeHeight > 0)
                  const Color(0x00000000)
                else
                  const Color(0xFFFFFFFF),
              ],
              stops: [
                0.0,
                topFraction,
                (1.0 - bottomFraction).clamp(0.0, 1.0),
                1.0,
              ],
            ).createShader(bounds);
          },
          blendMode: BlendMode.dstIn,
          child: list,
        );
      },
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        masked,
        if (widget.showHeader && widget.header != null) widget.header!,
      ],
    );
  }

  /// For the mid-scroll capture pick the nearest mid-song line with enough
  /// text to be representative of a real focused lyric row.
  int _midHookActiveIndex(LyricSheet sheet) {
    final n = sheet.lines.length;
    if (n == 0) return 0;
    final mid = (n * 0.5).floor().clamp(0, n - 1);
    for (var d = 0; d < n; d++) {
      final a = mid - d;
      final b = mid + d;
      if (a >= 0 && sheet.lines[a].text.length >= 8) return a;
      if (b < n && sheet.lines[b].text.length >= 8) return b;
    }
    return mid;
  }

  Widget _buildKaraokeLine(LyricLine line, List<Shadow>? glow) {
    var now = widget.position;
    // Screenshot hook: freeze the focused line mid-sweep so a still frame
    // shows the syllable-level highlight instead of a line at time zero.
    if (_midHook && line.hasWordTiming) {
      final first = line.syllables.first.start;
      final last = line.syllables.last.end;
      now = first + (last - first) * 0.55;
    }
    final spans = <InlineSpan>[];
    for (final sync in line.syllables) {
      double alpha;
      if (now >= sync.end) {
        alpha = 1.0;
      } else if (now <= sync.start) {
        alpha = 0.2;
      } else {
        final total = (sync.end - sync.start).inMicroseconds;
        final p = total <= 0
            ? 1.0
            : (now - sync.start).inMicroseconds / total;
        alpha = 0.2 + 0.8 * p.clamp(0.0, 1.0);
      }
      spans.add(
        TextSpan(
          text: sync.text,
          style: TextStyle(
            color: Color.fromRGBO(255, 255, 255, alpha),
            shadows: alpha > 0.55 ? glow : null,
          ),
        ),
      );
    }
    return Text.rich(
      TextSpan(children: spans),
      style: TextStyle(
        fontFamily: T.font,
        fontSize: _primarySize,
        height: 1.2,
        fontWeight: _primaryWeight,
      ),
    );
  }

  Widget _buildRow(BuildContext context, int i, int active) {
    final line = widget.sheet.lines[i];
    final isActive = i == active;
    final distance = (i - active).abs();
    final browsing = _userScrolling;

    // Original: inactive row scale 0.98, brightness 0.4 (0.72 while browsing),
    // blur = min(distance, 4) * 3px. Active row white + optional glow.
    final scale = isActive ? 1.0 : 0.98;
    final brightness = isActive ? 1.0 : (browsing ? 0.72 : 0.4);
    // Upstream blurDelta is 3px at ~3x density => ~1dp per distance step.
    final blurPx = (isActive || browsing) ? 0.0 : distance.clamp(0, 4) * 0.75;

    final glow = isActive && _glowOn
        ? [
            Shadow(
              color: const Color(0xFFFFFFFF).withValues(alpha: 0.26),
              blurRadius: 10,
            ),
          ]
        : null;

    // Word-timed (YRC) lines on the focused row render per syllable, matching
    // MeiloX `PlayerKaraokeLineText`: sung glyphs are full white, upcoming
    // glyphs sit at alpha 0.2 (`InactiveLyricAlpha`), and the syllable being
    // sung sweeps from 0.2 to 1.0 over its own duration. The `+4px` lift is
    // applied to sung glyphs as a raised baseline shadow-free offset via
    // span elevation (approximated with a 3dp upward shift).
    final karaoke = isActive && line.hasWordTiming;
    final primary = karaoke
        ? _buildKaraokeLine(line, glow)
        : Text(
            line.text,
            style: TextStyle(
              fontFamily: T.font,
              fontSize: _primarySize,
              height: 1.2,
              fontWeight: _primaryWeight,
              color: const Color(0xFFFFFFFF),
              shadows: glow,
            ),
          );

    final children = <Widget>[primary];
    if (_translationOn && line.hasTranslation) {
      children.add(const SizedBox(height: 2));
      children.add(
        Text(
          line.translation!,
          style: TextStyle(
            fontFamily: T.font,
            fontSize: _secondarySize,
            height: 1.2,
            fontWeight: _secondaryWeight,
            color: const Color(0xFFFFFFFF).withValues(alpha: 0.4),
          ),
        ),
      );
    }
    if (_romanizationOn && line.hasRomanization) {
      children.add(const SizedBox(height: 2));
      children.add(
        Text(
          line.romanization!,
          style: TextStyle(
            fontFamily: T.font,
            fontSize: (_primarySize * 0.5).clamp(12.0, 99.0),
            height: 1.2,
            fontWeight: FontWeight.w400,
            color: const Color(0xFFFFFFFF).withValues(alpha: 0.6),
          ),
        ),
      );
    }

    Widget row = Transform(
      alignment: Alignment.bottomLeft,
      transform: Matrix4.diagonal3Values(scale, scale, 1),
      child: Container(
        key: ValueKey<int>(i),
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: widget.horizontalPadding,
          vertical: 8,
        ),
        margin: const EdgeInsets.only(bottom: _rowGap),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );

    if (blurPx > 0) {
      row = ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: blurPx, sigmaY: blurPx),
        child: row,
      );
    }
    if (brightness < 0.999) {
      final s = brightness;
      row = ColorFiltered(
        colorFilter: ColorFilter.matrix(<double>[
          s, 0, 0, 0, 0,
          0, s, 0, 0, 0,
          0, 0, s, 0, 0,
          0, 0, 0, 1, 0,
        ]),
        child: row,
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _userScrolling = true),
      onTap: () {
        setState(() => _userScrolling = false);
        widget.onSeek?.call(line.time);
        _lastFollowedIndex = -2;
      },
      onLongPressStart: (_) => setState(() => _userScrolling = true),
      onLongPressEnd: (_) => setState(() => _userScrolling = false),
      child: KeyedSubtree(key: _rowKey(i), child: row),
    );
  }
}
