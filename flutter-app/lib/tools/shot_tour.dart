import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../api/music_repository.dart';
import '../app.dart';
import '../design_system/icons/sf_icon.dart';
import '../design_system/surfaces/lyrics_view.dart';
import '../routes.dart';
import '../state/playback_state.dart';

/// Automated screenshot tour: one release process renders every route at every
/// viewport form through a root [RepaintBoundary], using live network data.
///
/// Enabled by `MEILOX_TOUR_DIR=<output dir>`; viewport forms come from
/// `MEILOX_TOUR_FORMS` (e.g. `390x844,844x390,...`), routes from the route
/// table. This replaces per-shot process launches and shell screenshots.
class ShotTour extends StatefulWidget {
  const ShotTour({super.key, required this.outDir, required this.forms});

  final String outDir;
  final List<(int, int)> forms;

  @override
  State<ShotTour> createState() => _ShotTourState();
}

class _ShotTourState extends State<ShotTour> {
  final _boundary = GlobalKey();
  final _nav = GlobalKey<NavigatorState>();
  Size _size = const Size(390, 844);
  bool _started = false;
  String _status = 'starting';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _capture(String path) async {
    final boundary =
        _boundary.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return;
    final image = await boundary.toImage(pixelRatio: 1.0);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data != null) {
      await File(path).writeAsBytes(data.buffer.asUint8List());
    }
    image.dispose();
  }

  List<Element> _findElements(Element root, bool Function(Widget) test) {
    final out = <Element>[];
    void visit(Element e) {
      if (test(e.widget)) out.add(e);
      e.visitChildren(visit);
    }

    visit(root);
    return out;
  }

  Element? _findElement(Element root, bool Function(Widget) test) {
    // Last match wins: the root shell's IndexedStack keeps every tab built,
    // and pushed routes sit later in tree order, so the visible page comes
    // last while hidden shell tabs come first.
    final all = _findElements(root, test);
    return all.isEmpty ? null : all.last;
  }

  Offset? _centerOf(Element? element) {
    if (element == null) return null;
    final box = element.renderObject;
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(box.size.center(Offset.zero));
  }

  Offset? _centerOfText(String label) {
    final root = WidgetsBinding.instance.rootElement;
    if (root == null) return null;
    final el = _findElement(root, (w) => w is Text && w.data == label);
    return _centerOf(el);
  }

  Offset? _centerOfKey(Key key) {
    final root = WidgetsBinding.instance.rootElement;
    if (root == null) return null;
    final el = _findElement(root, (w) => w.key == key);
    return _centerOf(el);
  }

  Offset? _centerOfIcon(SfSymbol symbol, {bool last = false}) {
    final root = WidgetsBinding.instance.rootElement;
    if (root == null) return null;
    final matches = <Element>[];
    void visit(Element e) {
      if (e.widget is SfIcon && (e.widget as SfIcon).symbol == symbol) {
        matches.add(e);
      }
      e.visitChildren(visit);
    }

    visit(root);
    if (matches.isEmpty) return null;
    final el = last ? matches.last : matches.first;
    return _centerOf(el);
  }

  Future<void> _tapAt(Offset pos) async {
    final binding = GestureBinding.instance;
    const pointer = 7;
    final hit = HitTestResult();
    RendererBinding.instance.hitTestInView(
      hit,
      pos,
      WidgetsBinding.instance.platformDispatcher.views.first.viewId,
    );
    stderr.writeln(
      'SCENE tapAt ${pos.dx.toStringAsFixed(1)},${pos.dy.toStringAsFixed(1)} '
      'targets=${hit.path.take(8).map((e) => e.target.runtimeType).toList()}',
    );
    binding.handlePointerEvent(
      PointerDownEvent(
        pointer: pointer,
        position: pos,
        kind: PointerDeviceKind.touch,
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 60));
    binding.handlePointerEvent(
      PointerUpEvent(
        pointer: pointer,
        position: pos,
        kind: PointerDeviceKind.touch,
      ),
    );
  }

  Future<bool> _tapText(String label) async {
    final pos = _centerOfText(label);
    if (pos == null) {
      stderr.writeln('SCENE tapText miss: $label');
      return false;
    }
    await _tapAt(pos);
    return true;
  }

  Future<bool> _tapIcon(SfSymbol symbol) async {
    final pos = _centerOfIcon(symbol);
    if (pos == null) {
      stderr.writeln('SCENE tapIcon miss: ${symbol.name}');
      return false;
    }
    await _tapAt(pos);
    return true;
  }

  Future<bool> _tapKey(String keyName) async {
    // Prefer invoking the nearest tappable ancestor directly: coordinates
    // computed from an element inside a reparenting overlay (GlassMenu
    // trigger) can resolve to the wrong rect in release AOT builds.
    final rootEl = WidgetsBinding.instance.rootElement;
    final target = rootEl == null
        ? null
        : _findElement(rootEl, (w) => w.key == ValueKey(keyName));
    if (target != null) {
      var found = false;
      target.visitAncestorElements((ancestor) {
        final w = ancestor.widget;
        if (w is GestureDetector && w.onTap != null) {
          stderr.writeln('SCENE tapKey $keyName via GestureDetector');
          w.onTap!();
          found = true;
          return false;
        }
        return true;
      });
      if (found) return true;
    }
    final pos = _centerOfKey(ValueKey(keyName));
    if (pos == null) {
      stderr.writeln('SCENE tapKey miss: $keyName');
      final keys = <String>[];
      void visit(Element e) {
        final k = e.widget.key;
        if (k != null) keys.add(k.toString());
        e.visitChildren(visit);
      }

      final root = WidgetsBinding.instance.rootElement;
      if (root != null) visit(root);
      stderr.writeln('SCENE keys=${keys.take(40).toList()}');
      return false;
    }
    stderr.writeln('SCENE tapKey $keyName at $pos');
    await _tapAt(pos);
    return true;
  }

  (ScrollableState, double)? _pendingScroll; // (state, fraction)

  Future<bool> _scrollToFraction(double f) async {
    final root = WidgetsBinding.instance.rootElement;
    if (root == null) return false;
    final scrollables = <ScrollableState>[];
    void visit(Element e) {
      if (e is StatefulElement && e.state is ScrollableState) {
        scrollables.add(e.state as ScrollableState);
      }
      e.visitChildren(visit);
    }

    visit(root);
    // Pick the vertical scrollable that is actually under the finger: the
    // root shell keeps every tab built in an IndexedStack and Navigator keeps
    // earlier routes mounted below the current one, so tree order / extent
    // comparisons can pick a hidden list. Hit-testing the viewport centre
    // yields exactly the list the user would scroll.
    final hit = HitTestResult();
    try {
      RendererBinding.instance.hitTestInView(
        hit,
        const Offset(195, 422),
        WidgetsBinding.instance.platformDispatcher.views.first.viewId,
      );
    } catch (_) {}
    bool hitVisible(RenderObject ro) {
      for (final entry in hit.path) {
        final target = entry.target;
        RenderObject? cur = target is RenderObject ? target : null;
        while (cur != null) {
          if (identical(cur, ro)) return true;
          cur = cur.parent;
        }
      }
      return false;
    }

    ScrollableState? best;
    double bestExtent = 0;
    for (final s in scrollables) {
      final p = s.position;
      if (p.axis != Axis.vertical || !p.hasContentDimensions) continue;
      if (p.maxScrollExtent <= 0) continue;
      final ro = s.context.findRenderObject();
      if (ro is! RenderBox || !ro.hasSize || !ro.attached) continue;
      if (!hitVisible(ro)) continue;
      best = s;
      bestExtent = p.maxScrollExtent;
    }
    if (best != null) {
      stderr.writeln(
        'SCENE scroll pick ${best.widget.runtimeType} max=$bestExtent '
        'before=${best.position.pixels} viewport=${best.position.viewportDimension} '
        'id=#${identityHashCode(best)}',
      );
      // `ListView(children:)` builds a lazy SliverList whose maxScrollExtent
      // is an *estimate* that drifts while children are laid out, so jumping
      // to an offset lands in the wrong place. Drive the list with real
      // pointer drags instead — the same path a finger takes.
      const pointer = 11;
      const start = Offset(195, 560);
      final binding = GestureBinding.instance;
      for (var round = 0; round < 80; round++) {
        final pos = best.position;
        if (!best.mounted || !pos.hasContentDimensions) break;
        final maxExt = pos.maxScrollExtent;
        if (f >= 0.99) {
          if (pos.pixels >= maxExt - 1.0) break;
        } else if (pos.pixels >= maxExt * f) {
          break;
        }
        binding.handlePointerEvent(
          PointerDownEvent(
            pointer: pointer,
            position: start,
            kind: PointerDeviceKind.touch,
          ),
        );
        for (var i = 1; i <= 8; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 16));
          binding.handlePointerEvent(
            PointerMoveEvent(
              pointer: pointer,
              position: start + Offset(0, -40.0 * i),
              delta: const Offset(0, -40),
              kind: PointerDeviceKind.touch,
            ),
          );
        }
        binding.handlePointerEvent(
          PointerUpEvent(
            pointer: pointer,
            position: start + const Offset(0, -320),
            kind: PointerDeviceKind.touch,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 260));
      }
      stderr.writeln(
        'SCENE scroll after=${best.position.pixels} max=${best.position.maxScrollExtent}',
      );
      return true;
    }
    stderr.writeln('SCENE scroll no scrollable (n=${scrollables.length})');
    return false;
  }

  Future<void> _scene(
    String name,
    int w,
    int h,
    String route,
    Future<void> Function() action, {
    bool seedSongForPlayer = false,
    bool seedReferenceSong = false,
  }) async {
    final nav = _nav.currentState;
    if (nav == null) return;
    final file = '${widget.outDir}/scene_${name}_${w}x$h.png';
    if (File(file).existsSync() && File(file).lengthSync() > 3000) return;
    if (seedReferenceSong) {
      // Word-timed reference track: `海屿你` (马也_Crabbit, id 1973665667) has
      // NetEase YRC syllable timing and a playable stream, so the karaoke
      // sweep and the real audio clock both show up in the capture.
      // `III` (2156449786) still has translation + romanization for the
      // plain-LRC layers; override with MEILOX_TOUR_SONG_ID.
      final id =
          int.tryParse(Platform.environment['MEILOX_TOUR_SONG_ID'] ?? '') ??
              1973665667;
      var seeded = false;
      try {
        final tracks = await MusicRepository().client.songDetail([id]);
        if (tracks.isNotEmpty) {
          playTrack(tracks.first);
          seeded = true;
        }
      } catch (e) {
        stderr.writeln('SCENE refSong error $e');
      }
      if (!seeded) {
        final tracks = await MusicRepository().homeTracksOrSample();
        if (tracks.isNotEmpty) playTrack(tracks.first);
      }
      await Future<void>.delayed(const Duration(milliseconds: 300));
    } else if (seedSongForPlayer) {
      // Use the same reference track for every capture so screenshots are
      // comparable across pages (user requirement: one song everywhere).
      final id =
          int.tryParse(Platform.environment['MEILOX_TOUR_SONG_ID'] ?? '') ??
              1973665667;
      var seeded = false;
      try {
        final tracks = await MusicRepository().client.songDetail([id]);
        if (tracks.isNotEmpty) {
          playTrack(tracks.first);
          seeded = true;
        }
      } catch (e) {
        stderr.writeln('SCENE refSong(player) error $e');
      }
      if (!seeded) {
        final tracks = await MusicRepository().homeTracksOrSample();
        if (tracks.isNotEmpty) playTrack(tracks.first);
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    Future<Object?>? pushed;
    try {
      pushed = nav.pushNamed(route);
    } catch (e) {
      stderr.writeln('SCENE push error $route: $e');
    }
    await Future<void>.delayed(
      Duration(milliseconds: route == 'player' ? 1500 : 2400),
    );
    await action();
    await Future<void>.delayed(const Duration(milliseconds: 800));
    // Data loading may rebuild and grow the list while the scene settles;
    // re-apply the requested fraction against the *current* max scroll extent
    // right before capture so "scroll_end" really lands at the end.
    final pending = _pendingScroll;
    if (pending != null) {
      final (state, fraction) = pending;
      var lastMax = -1.0;
      var stable = 0;
      for (var i = 0; i < 60; i++) {
        if (!state.mounted || !state.position.hasContentDimensions) break;
        final maxExtent = state.position.maxScrollExtent;
        final target = maxExtent * fraction;
        state.position.jumpTo(target);
        stderr.writeln(
          'SCENE scroll reapply id=#${identityHashCode(state)} max=$maxExtent '
          'target=$target now=${state.position.pixels}',
        );
        if (lastMax >= 0 && (maxExtent - lastMax).abs() < 1.0) {
          stable++;
          if (stable >= 2) break;
        } else {
          stable = 0;
        }
        lastMax = maxExtent;
        await Future<void>.delayed(const Duration(milliseconds: 400));
      }
      _pendingScroll = null;
    }
    WidgetsBinding.instance.scheduleFrame();
    await Future<void>.delayed(const Duration(milliseconds: 120));
    await _capture(file);
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    stderr.writeln(
      'SCENE saved $file ${File(file).existsSync() ? File(file).lengthSync() : -1}',
    );
    // Dismiss any open pop-up menu / barrier (tap the left page gutter) so
    // its modal barrier never swallows the next scene's taps.
    await _tapAt(Offset(5, h * 0.45));
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final nav2 = _nav.currentState;
    if (nav2 != null) {
      while (nav2.canPop()) {
        nav2.pop();
      }
      try {
        await pushed?.timeout(const Duration(seconds: 3));
      } catch (_) {}
      stderr.writeln('SCENE done $name canPop=${nav2.canPop()} route=$route');
      await Future<void>.delayed(const Duration(milliseconds: 620));
    }
  }

  Future<void> _runScenes() async {
    final onlyScene = Platform.environment['MEILOX_TOUR_SCENE_ONLY'];
    bool want(String n) =>
        onlyScene == null || onlyScene.split(',').contains(n);
    for (final (w, h) in widget.forms) {
      if (!mounted) return;
      setState(() => _size = Size(w.toDouble(), h.toDouble()));
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (want('menu_theme')) {
        await _scene('menu_theme', w, h, 'setting/appearance', () async {
          await _tapText('跟随系统');
        });
      }
      if (want('menu_theme_color')) {
        await _scene('menu_theme_color', w, h, 'setting/appearance', () async {
          await _tapText('默认');
        });
      }
      if (want('logout_confirm')) {
        await _scene('logout_confirm', w, h, 'setting/general', () async {
          await _tapText('退出登录');
        });
      }
      if (want('info_dialog')) {
        await _scene('info_dialog', w, h, 'setting/general', () async {
          await _tapText('网易云音乐链接');
        });
      }
      if (want('login_sheet')) {
        await _scene('login_sheet', w, h, 'account/login', () async {
          await _tapText('手机号登录');
        });
      }
      if (want('player_plain')) {
        await _scene(
          'player_plain',
          w,
          h,
          'player',
          () async {},
          seedSongForPlayer: true,
        );
      }
      if (want('home_plain')) {
        await _scene('home_plain', w, h, 'home', () async {});
      }
      if (want('wide_sidebar_open')) {
        await _scene('wide_sidebar_open', w, h, 'home', () async {
          await Future<void>.delayed(const Duration(milliseconds: 1400));
          await _tapIcon(SfSymbols.sidebarLeft);
          await Future<void>.delayed(const Duration(milliseconds: 420));
        });
      }
      if (want('setting_plain')) {
        await _scene('setting_plain', w, h, 'setting', () async {});
      }
      if (want('library_plain')) {
        await _scene('library_plain', w, h, 'library', () async {
          await Future<void>.delayed(const Duration(seconds: 3));
        });
      }
      if (want('playlist_plain')) {
        await _scene('playlist_plain', w, h, 'playlist', () async {
          await Future<void>.delayed(const Duration(seconds: 5));
        });
      }
      if (want('player_lyrics_mid')) {
        await _scene(
          'player_lyrics_mid',
          w,
          h,
          'player',
          () async {
            // Wait for the real lyric request + mid-scroll hook to signal
            // readiness instead of sleeping a fixed few seconds. The hook
            // resets itself in LyricsView.initState, so do not clear it here
            // after it may have already fired during the route animation.
            final deadline = DateTime.now().add(const Duration(seconds: 8));
            while (!LyricsMidHook.ready.value &&
                DateTime.now().isBefore(deadline)) {
              await Future<void>.delayed(const Duration(milliseconds: 80));
            }
            stderr.writeln(
              'SCENE lyricsReady=${LyricsMidHook.ready.value} '
              't=${DateTime.now().millisecondsSinceEpoch}',
            );
            await Future<void>.delayed(const Duration(milliseconds: 250));
          },
          seedSongForPlayer: true,
          seedReferenceSong: true,
        );
      }
      if (want('player_more')) {
        await _scene('player_more', w, h, 'player', () async {
          await _tapKey('tour_player_more');
        }, seedSongForPlayer: true);
      }
      if (want('player_queue')) {
        await _scene('player_queue', w, h, 'player', () async {
          await _tapKey('tour_player_queue');
        }, seedSongForPlayer: true);
      }
      if (want('track_album')) {
        await _scene('track_album', w, h, 'library', () async {
          await Future<void>.delayed(const Duration(milliseconds: 1500));
          await _tapKey('tour_track_menu');
          await Future<void>.delayed(const Duration(milliseconds: 700));
          await _tapText('查看专辑');
        });
      }
      if (want('track_actions')) {
        await _scene('track_actions', w, h, 'library', () async {
          await Future<void>.delayed(const Duration(milliseconds: 1500));
          final ok = await _tapKey('tour_track_menu');
          await Future<void>.delayed(const Duration(milliseconds: 700));
          final root = WidgetsBinding.instance.rootElement;
          final el = root == null
              ? null
              : _findElement(
                  root,
                  (w) => w is Text && w.data == '下一首播放',
                );
          stderr.writeln(
            'SCENE track_actions ok=$ok menuText=${el != null} '
            'menuBox=${_centerOf(el)}',
          );
          if (el == null) {
            final pos = _centerOfKey(const ValueKey('tour_track_menu'));
            stderr.writeln('SCENE track_actions fallback pos=$pos');
            if (pos != null) await _tapAt(pos);
          }
        });
      }
      for (final (name, route) in [
        ('appearance', 'setting/appearance'),
        ('home', 'home'),
        ('library', 'library'),
        ('explore', 'find_music'),
        ('setting', 'setting'),
        ('playlist', 'playlist'),
      ]) {
        if (want('scroll_half_$name')) {
          await _scene('scroll_half_$name', w, h, route, () async {
            if (name == 'playlist') {
              await Future<void>.delayed(const Duration(seconds: 5));
            } else if (name == 'library') {
              await Future<void>.delayed(const Duration(seconds: 3));
            }
            final ok = await _scrollToFraction(0.5);
            stderr.writeln('SCENE scroll_half_$name ok=$ok');
          });
        }
        if (want('scroll_end_$name')) {
          await _scene('scroll_end_$name', w, h, route, () async {
            if (name == 'library') {
              await Future<void>.delayed(const Duration(seconds: 3));
            }
            final ok = await _scrollToFraction(1.0);
            stderr.writeln('SCENE scroll_end_$name ok=$ok');
          });
        }
      }
    }
    await File('${widget.outDir}/.scenes_done').writeAsString('done');
  }

  Future<void> _run() async {
    if (_started) return;
    _started = true;
    if (Platform.environment['MEILOX_TOUR_SCENES'] == '1') {
      await _runScenes();
      return;
    }
    var routes = appRoutes.map((r) => r.route).toList();
    final only = Platform.environment['MEILOX_TOUR_ONLY'];
    if (only != null && only.isNotEmpty) {
      final wanted = only.split(',').toSet();
      routes = routes.where(wanted.contains).toList();
    }
    // Optional sharding for parallel capture: MEILOX_TOUR_PART=i/n.
    final part = Platform.environment['MEILOX_TOUR_PART'];
    if (part != null && part.contains('/')) {
      final bits = part.split('/');
      final idx = int.tryParse(bits[0]) ?? 0;
      final n = int.tryParse(bits[1]) ?? 1;
      routes = [
        for (var i = 0; i < routes.length; i++)
          if (i % n == idx) routes[i],
      ];
    }
    final isPlayerOnly = Platform.environment['MEILOX_TOUR_PLAYER'] == '1';
    final limit =
        int.tryParse(Platform.environment['MEILOX_TOUR_LIMIT'] ?? '') ??
        routes.length;
    // A screenshot of the player with an empty track is only a placeholder.
    // For visual comparison, MEILOX_TOUR_SONG=1 loads one real song into the
    // player *without* starting playback. Normal launches never do this.
    final seedSong = Platform.environment['MEILOX_TOUR_SONG'] == '1';
    for (final (w, h) in widget.forms) {
      if (!mounted) return;
      setState(() => _size = Size(w.toDouble(), h.toDouble()));
      await Future<void>.delayed(const Duration(milliseconds: 400));
      // First frame is the initial home shell; capture it as `home`.
      {
        final file = '${widget.outDir}/home_${w}x$h.png';
        if (!(File(file).existsSync() && File(file).lengthSync() > 3000)) {
          await Future<void>.delayed(const Duration(milliseconds: 1600));
          await _capture(file);
        }
      }
      for (final route in routes.take(limit)) {
        if (route == 'home') continue;
        if (isPlayerOnly && route != 'player') continue;
        final slug = route.replaceAll('/', '_');
        final file = '${widget.outDir}/${slug}_${w}x$h.png';
        if (File(file).existsSync() && File(file).lengthSync() > 3000) {
          continue;
        }
        final nav = _nav.currentState;
        stderr.writeln('TOUR route=$route nav=${nav != null} size=$_size');
        if (nav == null) continue;
        if (seedSong && route == 'player' && !hasCurrentTrack) {
          final tracks = await MusicRepository().homeTracksOrSample();
          if (tracks.isNotEmpty) playTrack(tracks.first);
          await Future<void>.delayed(const Duration(milliseconds: 600));
        }
        _status = '$route $w x $h';
        Future<Object?>? pushed;
        try {
          pushed = nav.pushNamed(route);
        } catch (_) {}
        await Future<void>.delayed(
          Duration(milliseconds: route == 'player' ? 1800 : 1500),
        );
        WidgetsBinding.instance.scheduleFrame();
        await Future<void>.delayed(const Duration(milliseconds: 120));
        await _capture(file);
        // Long tours decode hundreds of covers; release the image cache every
        // frame so the process does not OOM in software rendering.
        PaintingBinding.instance.imageCache.clear();
        PaintingBinding.instance.imageCache.clearLiveImages();
        stderr.writeln(
          'TOUR saved $file ${File(file).existsSync() ? File(file).lengthSync() : -1}',
        );
        final nav2 = _nav.currentState;
        if (nav2 != null) {
          while (nav2.canPop()) {
            nav2.pop();
          }
          try {
            await pushed?.timeout(const Duration(seconds: 3));
          } catch (_) {}
          await Future<void>.delayed(const Duration(milliseconds: 620));
        }
      }
    }
    _status = 'done';
    await File('${widget.outDir}/.tour_done').writeAsString('done');
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF000000),
      child: Align(
        alignment: Alignment.topLeft,
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: _size.width,
          maxWidth: _size.width,
          minHeight: _size.height,
          maxHeight: _size.height,
          // The desktop window is typically 1280x720. A plain SizedBox would
          // be clamped by that viewport and yield 720px-tall "tablet"
          // screenshots. OverflowBox hands the boundary tight constraints at
          // the requested form so toImage() captures the real viewport size.
          child: RepaintBoundary(
            key: _boundary,
            child: SizedBox(
              width: _size.width,
              height: _size.height,
              child: ClipRect(
                child: MeiloxApp(navigatorKey: _nav, forcedSize: _size),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
