import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../../api/music_repository.dart';
import '../../../domain/lyrics.dart';
import '../../../state/playback_state.dart';
import '../../../playback/audio_engine.dart';
import '../../../domain/models.dart';
import '../../../design_system/design_system.dart';
import '../../../design_system/navigation/player_route.dart';
import '../../../design_system/surfaces/lyrics_view.dart';
import 'more_actions_sheet.dart';

class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key, this.initialShowLyrics = false});

  /// Screenshot/automation hook: open the synchronized-lyrics view directly.
  final bool initialShowLyrics;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> with TickerProviderStateMixin {
  final _repo = MusicRepository();

  double _dragOffset = 0;
  bool _playing = false;
  bool _favorite = false;
  late bool _showLyrics;
  late bool _tabletDetail;
  bool _lyricsControls = true;
  Timer? _lyricsHideTimer;
  double _progress = 0;
  LyricSheet _sheet = const LyricSheet();
  Color? _tint;
  String? _tintUrl;
  AnimationController? _dragAnim;
  late final AnimationController _flow;

  @override
  void initState() {
    super.initState();
    // Automation hook works regardless of which route constructed the page
    // (the shell route also builds PlayerPage without the constructor flag).
    final envLyrics = Platform.environment['MEILOX_LYRICS'] == '1';
    _showLyrics = widget.initialShowLyrics || envLyrics;
    _tabletDetail = _showLyrics;
    if (Platform.environment['MEILOX_LYRICS_HIDE_CONTROLS'] == '1') {
      _lyricsControls = false;
    }
    _loadLyrics();
    _loadTint();
    currentTrack.addListener(_onTrackChanged);
    isPlaying.addListener(_onPlayingChanged);
    AudioEngine.instance.position.addListener(_onAudioPosition);
    _playing = isPlaying.value;
    _flow = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();
  }

  @override
  void dispose() {
    currentTrack.removeListener(_onTrackChanged);
    isPlaying.removeListener(_onPlayingChanged);
    AudioEngine.instance.position.removeListener(_onAudioPosition);
    _lyricsHideTimer?.cancel();
    _dragAnim?.dispose();
    _flow.dispose();
    super.dispose();
  }

  bool get _detailOpen => _showLyrics || _tabletDetail;

  /// Upstream `AppleMusicPlayer` BackHandler: system back first closes the
  /// lyrics/queue detail page before dismissing the whole player sheet.
  bool _closeDetailIfOpen() {
    if (!_detailOpen) return false;
    setState(() {
      _showLyrics = false;
      _tabletDetail = false;
      _lyricsControls = true;
    });
    return true;
  }

  void _dismissPlayer() {
    if (_closeDetailIfOpen()) return;
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.maybePop();
    }
  }

  void _handleBackInvoked(bool didPop) {
    if (didPop) return;
    _closeDetailIfOpen();
  }

  void _onVerticalDragStart(DragStartDetails details) {
    _dragAnim?.stop();
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    final h = MediaQuery.sizeOf(context).height;
    final next = (_dragOffset + details.delta.dy).clamp(0.0, h);
    if (next != _dragOffset) setState(() => _dragOffset = next);
  }

  /// Vertical follow-drag for the player sheet. A downward drag must move and
  /// dismiss the page along the same axis (never the horizontal page route).
  void _onVerticalDragEnd(DragEndDetails details) {
    final h = MediaQuery.sizeOf(context).height;
    final velocity = details.primaryVelocity ?? 0;
    if (_dragOffset > h * 0.18 || (velocity > 550 && _dragOffset > 24)) {
      _finishDismiss();
    } else if (_dragOffset > 0) {
      _settleDrag(to: 0);
    }
  }

  void _settleDrag({required double to, VoidCallback? onDone}) {
    _dragAnim?.dispose();
    final from = _dragOffset;
    final ctrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: to == 0 ? 240 : 190),
    );
    _dragAnim = ctrl;
    final curve = CurvedAnimation(parent: ctrl, curve: Curves.easeOutCubic);
    ctrl.addListener(() {
      if (!mounted) return;
      setState(() => _dragOffset = from + (to - from) * curve.value);
    });
    ctrl.forward().whenComplete(() {
      if (!mounted) return;
      setState(() => _dragOffset = to);
      onDone?.call();
    });
  }

  void _finishDismiss() {
    final h = MediaQuery.sizeOf(context).height;
    final route = ModalRoute.of(context);
    final nav = Navigator.of(context);
    _settleDrag(
      to: h,
      onDone: () {
        if (!mounted) return;
        if (route is PlayerRoute) {
          nav.removeRoute(route);
        } else if (nav.canPop()) {
          nav.pop();
        } else {
          setState(() => _dragOffset = 0);
        }
      },
    );
  }

  void _onTrackChanged() {
    if (mounted) setState(() => _progress = 0);
    _loadLyrics();
    _loadTint();
  }

  void _onPlayingChanged() {
    if (mounted) setState(() => _playing = isPlaying.value);
    _scheduleLyricsAutoHide();
  }

  /// Real playback clock: the progress bar and word-timed lyrics follow mpv's
  /// reported `time-pos`, never a local timer.
  void _onAudioPosition() {
    if (!mounted || !_playing) return;
    final total = currentTrack.value.duration.inMilliseconds;
    if (total <= 0) return;
    final p = (AudioEngine.instance.position.value.inMilliseconds / total)
        .clamp(0.0, 1.0);
    if ((p - _progress).abs() < 0.0005) return;
    setState(() => _progress = p);
  }

  void _seekFraction(double p) {
    final clamped = p.clamp(0.0, 1.0).toDouble();
    setState(() => _progress = clamped);
    final total = currentTrack.value.duration.inMilliseconds;
    if (total > 0) {
      AudioEngine.instance.seek(
        Duration(milliseconds: (total * clamped).round()),
      );
    }
  }

  void _seekAbsolute(Duration target) {
    final total = currentTrack.value.duration.inMilliseconds;
    if (total <= 0) return;
    final p = (target.inMilliseconds / total).clamp(0.0, 1.0).toDouble();
    setState(() => _progress = p);
    AudioEngine.instance.seek(target);
  }

  /// Original `PlayerLyricsControlsAutoHide`: hide the controls after 5s of
  /// playback while the lyrics page is open; any tap brings them back.
  void _scheduleLyricsAutoHide() {
    _lyricsHideTimer?.cancel();
    if (!_showLyrics || !_playing || !_lyricsControls) return;
    _lyricsHideTimer = Timer(const Duration(seconds: 5), () {
      if (mounted && _showLyrics) setState(() => _lyricsControls = false);
    });
  }

  void _toggleLyricsControls() {
    setState(() => _lyricsControls = !_lyricsControls);
    if (_lyricsControls) _scheduleLyricsAutoHide();
  }

  /// Extracts the artwork's average colour for the backdrop wash, matching
  /// the Apple Music backdrop which tints the blurred cover by its own art.
  void _loadTint() {
    final url = currentTrack.value.artworkUrl;
    if (url == null || url.isEmpty || url == _tintUrl) return;
    _tintUrl = url;
    coverAverageColor('$url?param=100y100').then((c) {
      if (mounted && c != null) setState(() => _tint = c);
    });
  }

  Future<void> _loadLyrics() async {
    final track = currentTrack.value;
    if (track.id == 0) {
      if (mounted) setState(() => _sheet = const LyricSheet());
      return;
    }
    final state = await _repo.lyricSheet(track.id);
    if (!mounted) return;
    if (state is LoadData<LyricSheet>) {
      setState(() => _sheet = state.value);
    } else if (state is LoadError<LyricSheet>) {
      setState(() => _sheet = LyricSheet(error: '歌词加载失败：${state.message}'));
    } else {
      setState(() => _sheet = const LyricSheet(error: '暂无歌词'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = currentTrack.value;
    final size = MediaQuery.sizeOf(context);
    // Landscape: width > height (phone rotated) or a short window. Matches
    // MeloX's NowPlayingLandscapeView, which is selected by size class.
    final isLandscape = size.width > size.height && size.width >= 640;
    // Original `DeviceInfo.isTablet = smallestWidth >= 600dp`.
    final isTablet = size.shortestSide >= 600;
    // Original portrait artwork: min(screenWidth - 52, availableHeight), so a
    // tablet portrait fills the width with the cover instead of floating a
    // small square in a sea of background.
    // Upstream `AppleMusicPlayer`: `min(width - 52, height - controlsHeight -
    // topSafeArea - 16)` (controls are 300dp, compact 220dp under 600dp height).
    final topSafe = MediaQuery.paddingOf(context).top;
    final controlsHeight = size.height < 600 ? 220.0 : 300.0;
    final availableHeight =
        (size.height - controlsHeight - topSafe - 16).clamp(0.0, 9999.0);
    final cover = <double>[size.width - 52, availableHeight]
        .reduce((a, b) => a < b ? a : b)
        .clamp(200.0, 9999.0)
        .toDouble();

    void handleHorizontalSwipe(double v) {
      if (v.abs() < 350) return;
      final list = playHistory;
      if (list.length > 1) {
        final i = list.indexOf(currentTrack.value);
        final next = v < 0
            ? (i + 1) % list.length
            : (i - 1 + list.length) % list.length;
        playTrack(list[next]);
        setState(() => _progress = 0);
      } else {
        setState(() => _progress = v < 0 ? 0 : 0.99);
      }
    }

    final content = isLandscape
        ? (isTablet ? _tabletLandscapeContent(t) : _landscapeContent(t))
        : _content(t, cover, _progress);

    return Transform.translate(
      offset: Offset(0, _dragOffset),
      child: PopScope(
        canPop: !_detailOpen,
        onPopInvokedWithResult: (didPop, _) => _handleBackInvoked(didPop),
        child: SizedBox.expand(
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: Color(0xFF000000)),
              // One shared fluid background for every orientation, moving
              // with the sheet during drag-to-dismiss (`FluidBackground`).
              PlayerBackdrop(
                flow: _flow,
                palette: t.palette,
                tint: _tint,
                artworkUrl: t.artworkUrl,
              ),
              GestureDetector(
                behavior: HitTestBehavior.translucent,
                onVerticalDragStart: _onVerticalDragStart,
                onVerticalDragUpdate: _onVerticalDragUpdate,
                onVerticalDragEnd: _onVerticalDragEnd,
                onHorizontalDragEnd: (d) =>
                    handleHorizontalSwipe(d.primaryVelocity ?? 0),
                child: content,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content(Track t, double cover, double progress) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final topSafe = pad.top;
    final isCompact = size.height < 600;
    final gap = isCompact ? 8.0 : 34.0;
    // Measured height of the bottom PlayerControlsSection (progress 42dp,
    // controls 64dp, toolbar 48dp, two 34dp gaps, bottom inset + 16dp).
    final controlsHeight = 42.0 + gap + 64.0 + gap + 48.0 + pad.bottom + 16.0;
    // Upstream `appleMusicAlbumInfoTop`: viewport - controlsHeight - info
    // height (42dp) - albumInfoBottomGap (24dp). Compact height hides the
    // artwork-page album info block (showAlbumInfo = !isCompactHeight).
    final albumTop = isCompact
        ? size.height - controlsHeight - 16
        : (size.height - controlsHeight - 42.0 - 24.0).clamp(
            topSafe + 120,
            size.height - controlsHeight - 42.0,
          );
    // Upstream `appleMusicAlbumBounds`: fixed 300/220dp reservation plus
    // vertical centring in the real free height, then clamped above album info.
    final bottomReserve = isCompact ? 220.0 : 300.0;
    final realAvailable = size.height - bottomReserve - topSafe;
    final verticalBias = (realAvailable - cover) / 2;
    var coverTop = topSafe + math.max(verticalBias, 12.0);
    final coverBottomLimit = math.max(albumTop - 16.0, topSafe + 88.0);
    if (coverTop + cover > coverBottomLimit) {
      coverTop = math.max(topSafe + 88.0, coverBottomLimit - cover);
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          ignoring: _showLyrics,
          child: Opacity(
            opacity: _showLyrics ? 0 : 1,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Grabber: 58x4dp capsule at topSafeArea + 18dp (20dp hit box
                // centred on the 4dp bar).
                Positioned(
                  top: topSafe + 10,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _dismissPlayer,
                      child: SizedBox(
                        width: 58,
                        height: 20,
                        child: Center(
                          child: Container(
                            width: 58,
                            height: 4,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFFFF)
                                  .withValues(alpha: 0.30),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // Artwork at the exact upstream bounds; paused 0.75 scale is
                // centred (appleMusicArtworkFrame), not top-left anchored.
                Positioned(
                  left: (size.width - cover) / 2,
                  top: coverTop,
                  width: cover,
                  height: cover,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      setState(() {
                        _showLyrics = true;
                        _lyricsControls = true;
                      });
                      _scheduleLyricsAutoHide();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOut,
                      transformAlignment: Alignment.center,
                      transform: Matrix4.diagonal3Values(
                        _playing ? 1.0 : 0.75,
                        _playing ? 1.0 : 0.75,
                        1,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF000000).withValues(
                              alpha: _playing ? 0.34 : 0.18,
                            ),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Artwork(
                        palette: t.palette,
                        glyph: '',
                        radius: 12,
                        showGlyph: false,
                        imageUrl: t.artworkUrl,
                      ),
                    ),
                  ),
                ),
                if (!isCompact)
                  Positioned(
                    left: 28,
                    right: 28,
                    top: albumTop,
                    height: 42,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: T.font,
                                  fontSize: 18,
                                  height: 21 / 18,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFFFFFFF),
                                ),
                              ),
                              Text(
                                t.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: T.font,
                                  fontSize: 17,
                                  height: 21 / 17,
                                  fontWeight: FontWeight.w400,
                                  color: const Color(0xFFFFFFFF)
                                      .withValues(alpha: 0.40),
                                ),
                              ),
                            ],
                          ),
                        ),
                        _PlayerIconButton(
                          icon: _favorite ? SfSymbols.starFill : SfSymbols.star,
                          size: 24,
                          hitSize: 34,
                          color: const Color(0xFFFFFFFF).withValues(alpha: 0.8),
                          onTap: () => setState(() => _favorite = !_favorite),
                        ),
                        const SizedBox(width: 12),
                        _PlayerIconButton(
                          key: const ValueKey('tour_player_more'),
                          icon: SfSymbols.ellipsis,
                          size: 22,
                          hitSize: 34,
                          color: const Color(0xFFFFFFFF).withValues(alpha: 0.8),
                          onTap: () => showMoreActionsSheet(context, track: t),
                        ),
                      ],
                    ),
                  ),
                // Controls anchored to the bottom exactly like
                // PlayerControlsSection (progress → 34 → transport → 34 → toolbar).
                Positioned(
                  left: 26,
                  right: 26,
                  bottom: pad.bottom + 16,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _PlayerProgressSlider(
                        progress: progress,
                        duration: t.duration,
                        onSeekFraction: _seekFraction,
                      ),
                      SizedBox(height: gap),
                      Row(
                        children: [
                          const Spacer(flex: 4),
                          Expanded(
                            flex: 10,
                            child: Center(
                              child: _TransportButton(
                                icon: SfSymbols.backwardFill,
                                size: 44,
                                onTap: () {
                                  final list = playHistory;
                                  if (list.length > 1) {
                                    final i = list.indexOf(currentTrack.value);
                                    playTrack(
                                      list[(i - 1 + list.length) % list.length],
                                    );
                                    setState(() => _progress = 0);
                                  } else {
                                    setState(() => _progress = 0);
                                  }
                                },
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 10,
                            child: Center(
                              child: _TransportButton(
                                icon: _playing
                                    ? SfSymbols.pauseFill
                                    : SfSymbols.playFill,
                                size: 44,
                                iconOffsetX: _playing ? 0 : 2,
                                onTap: togglePlayback,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 10,
                            child: Center(
                              child: _TransportButton(
                                icon: SfSymbols.forwardFill,
                                size: 44,
                                onTap: () {
                                  final list = playHistory;
                                  if (list.length > 1) {
                                    final i = list.indexOf(currentTrack.value);
                                    playTrack(list[(i + 1) % list.length]);
                                    setState(() => _progress = 0);
                                  } else {
                                    setState(() => _progress = 0);
                                  }
                                },
                              ),
                            ),
                          ),
                          const Spacer(flex: 4),
                        ],
                      ),
                      SizedBox(height: gap),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _PlayerIconButton(
                            icon: SfSymbols.quoteBubble,
                            size: 24,
                            color: const Color(0xFFFFFFFF)
                                .withValues(alpha: 0.5),
                            onTap: () {
                              setState(() {
                                _showLyrics = true;
                                _lyricsControls = true;
                              });
                              _scheduleLyricsAutoHide();
                            },
                          ),
                          _playModeButton(
                            size: 24,
                            color: const Color(0xFFFFFFFF)
                                .withValues(alpha: 0.5),
                          ),
                          _PlayerIconButton(
                            key: const ValueKey('tour_player_queue'),
                            icon: SfSymbols.listBullet,
                            size: 22,
                            color: const Color(0xFFFFFFFF)
                                .withValues(alpha: 0.5),
                            onTap: () => showPlayerQueueSheet(context),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_showLyrics) Positioned.fill(child: _portraitLyricsLayer(t)),
      ],
    );
  }

  /// Full-bleed lyrics page, ported from MeiloX Android `AppleMusicPlayer` +
  /// `LyricScreen`: grabber (58x4, 18dp under the safe area), resident 68dp
  /// artwork header (radius 10) with 16/15sp title block and star / ellipsis
  /// actions, lyrics viewport starting 2dp before the header bottom, and the
  /// standard progress + transport + action toolbar stack at the bottom that
  /// auto-hides after 5s of playback.
  Widget _portraitLyricsLayer(Track t) {
    final current = Duration(
      seconds: (t.duration.inSeconds * _progress).round(),
    );
    final pad = MediaQuery.paddingOf(context);
    final safeTop = pad.top;
    final safeBottom = pad.bottom;

    Widget action(SfSymbol icon, double size, VoidCallback onTap) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Center(
            child: SfIcon(icon, size: size, color: const Color(0xFFFFFFFF)),
          ),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // Grabber: 58x4dp capsule, white 30%, 18dp below the safe area.
        Positioned(
          top: safeTop + 10,
          left: 0,
          right: 0,
          child: Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _closeDetailIfOpen,
              child: SizedBox(
                width: 58,
                height: 20,
                child: Center(
                  child: Container(
                    width: 58,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFFFF).withValues(alpha: 0.30),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        // Resident header: 68dp artwork + 12dp gap + title/artist + actions.
        Positioned(
          top: safeTop + 42,
          left: 28.5,
          right: 28.5,
          height: 68,
          child: Row(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _closeDetailIfOpen,
                child: SizedBox(
                  width: 68,
                  height: 68,
                  child: Artwork(
                    palette: t.palette,
                    glyph: '',
                    radius: 10,
                    showGlyph: false,
                    imageUrl: t.artworkUrl,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: T.font,
                        fontSize: 16,
                        height: 20 / 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFFFFFFF),
                      ),
                    ),
                    Text(
                      t.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: T.font,
                        fontSize: 15,
                        height: 19 / 15,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFFFFFFFF).withValues(alpha: 0.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              action(
                _favorite ? SfSymbols.starFill : SfSymbols.star,
                24,
                () => setState(() => _favorite = !_favorite),
              ),
              const SizedBox(width: 12),
              action(
                SfSymbols.ellipsis,
                22,
                () => showMoreActionsSheet(context, track: t),
              ),
            ],
          ),
        ),
        Positioned(
          top: safeTop + 108,
          left: 0,
          right: 0,
          bottom: 0,
          child: Column(
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: _toggleLyricsControls,
                  child: LyricsView(
                    sheet: _sheet,
                    position: current,
                    duration: t.duration,
                    focusRatio: 0.30,
                    horizontalPadding: 28,
                    topFadeHeight: 60,
                    bottomOverlayHeight: 0,
                    onSeek: (target) => _seekAbsolute(target),
                  ),
                ),
              ),
              if (_lyricsControls)
                Padding(
                  padding: EdgeInsets.only(
                    left: 26,
                    right: 26,
                    bottom: 16 + safeBottom,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _lyricsProgressRail(t, _progress),
                      const SizedBox(height: 34),
                      _transportRow(t, compact: false),
                      const SizedBox(height: 34),
                      _lyricsActionToolbar(),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// Progress rail + time labels + quality chip, identical to the artwork
  /// page (upstream `AppleMusicProgressSlider`).
  Widget _lyricsProgressRail(Track t, double progress) {
    return _PlayerProgressSlider(
      progress: progress,
      duration: t.duration,
      onSeekFraction: _seekFraction,
    );
  }

  /// Bottom action toolbar: lyrics (selected), play mode, queue — white 50%,
  /// spaceEvenly, matching upstream `PlayerActionToolbar`.
  Widget _lyricsActionToolbar() {
    return Opacity(
      opacity: 0.5,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _PlayerIconButton(
            icon: SfSymbols.quoteBubbleFill,
            size: 24,
            color: const Color(0xFFFFFFFF),
            selected: true,
            onTap: _closeDetailIfOpen,
          ),
          _playModeButton(
            size: 24,
            color: const Color(0xFFFFFFFF),
          ),
          _PlayerIconButton(
            icon: SfSymbols.listBullet,
            size: 22,
            color: const Color(0xFFFFFFFF),
            onTap: () => showPlayerQueueSheet(context),
          ),
        ],
      ),
    );
  }

  /// Single play-mode button used by the portrait cover page and the lyrics
  /// page toolbar. Upstream cycles repeat -> repeat.1 -> shuffle -> repeat
  /// (`MusicService.kt:1620-1636`), icon mapping at
  /// `PlayerActionToolbar.kt:254-258`.
  Widget _playModeButton({required double size, required Color color}) {
    return ValueListenableBuilder<PlayMode>(
      valueListenable: playMode,
      builder: (_, mode, _) {
        final icon = switch (mode) {
          PlayMode.repeatOne => SfSymbols.repeat1,
          PlayMode.shuffle => SfSymbols.shuffle,
          PlayMode.repeatAll => SfSymbols.repeat,
        };
        return _PlayerIconButton(
          icon: icon,
          size: size,
          color: color,
          onTap: cyclePlayMode,
        );
      },
    );
  }

  /// Shared transport row (prev / play / next) reused by portrait lyrics and
  /// the landscape layout.
  Widget _transportRow(Track t, {required bool compact}) {
    final iconSize = compact ? 26.0 : 44.0;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _TransportButton(
          icon: SfSymbols.backwardFill,
          size: iconSize,
          onTap: () {
            final list = playHistory;
            if (list.length > 1) {
              final i = list.indexOf(currentTrack.value);
              playTrack(list[(i - 1 + list.length) % list.length]);
              setState(() => _progress = 0);
            } else {
              setState(() => _progress = 0);
            }
          },
        ),
        SizedBox(width: compact ? 26 : 34),
        _TransportButton(
          icon: _playing
              ? SfSymbols.pauseFill
              : SfSymbols.playFill,
          size: compact ? 26 : 44,
          diameter: compact ? 48 : 64,
          iconOffsetX: _playing ? 0 : 2,
          onTap: togglePlayback,
        ),
        SizedBox(width: compact ? 26 : 34),
        _TransportButton(
          icon: SfSymbols.forwardFill,
          size: iconSize,
          onTap: () {
            final list = playHistory;
            if (list.length > 1) {
              final i = list.indexOf(currentTrack.value);
              playTrack(list[(i + 1) % list.length]);
              setState(() => _progress = 0);
            } else {
              setState(() => _progress = 0);
            }
          },
        ),
      ],
    );
  }

  /// Tablet landscape / desktop split layout, ported from MeiloX
  /// `AppleMusicTabletLayout`: square cover + album info + progress +
  /// transport in a left pane, synchronized lyrics filling the right pane,
  /// and the two detail buttons pinned bottom-right at white 50%.
  Widget _tabletLandscapeContent(Track t) {
    final size = MediaQuery.sizeOf(context);
    final pad = MediaQuery.paddingOf(context);
    final w = size.width;
    final lyricStart = w / 2 - 29;
    var margin = math.max(w / 16, 32.0);
    for (final v in [pad.top, pad.left, pad.right]) {
      if (v > margin) margin = v;
    }
    margin = margin.clamp(0.0, lyricStart / 2).toDouble();
    final paneWidth =
        (lyricStart - margin * 2).clamp(0.0, double.infinity).toDouble();
    final current = Duration(
      seconds: (t.duration.inSeconds * _progress).round(),
    );
    final left = _tabletDetail ? margin : (w - paneWidth) / 2;

    return Stack(
      children: [
        // Grabber: 58x4dp, white 30%, 18dp below the safe area.
        Positioned(
          top: pad.top + 10,
          left: 0,
          right: 0,
          child: Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _dismissPlayer,
              child: SizedBox(
                width: 58,
                height: 20,
                child: Center(
                  child: Container(
                    width: 58,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFFFF).withValues(alpha: 0.30),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        // Left control pane.
        AnimatedPositioned(
          duration: const Duration(milliseconds: 300),
          curve: Curves.fastOutSlowIn,
          left: left,
          top: margin,
          width: paneWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: () {
                  setState(() {
                    _showLyrics = true;
                    _tabletDetail = true;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 320),
                  width: paneWidth,
                  height: paneWidth,
                  transformAlignment: Alignment.center,
                  transform: Matrix4.diagonal3Values(
                    _playing ? 1.0 : 0.75,
                    _playing ? 1.0 : 0.75,
                    1,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF000000)
                            .withValues(alpha: _playing ? 0.34 : 0.18),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Artwork(
                    palette: t.palette,
                    glyph: '',
                    radius: 12,
                    showGlyph: false,
                    imageUrl: t.artworkUrl,
                  ),
                ),
              ),
              const SizedBox(height: 36),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: T.font,
                            fontSize: 18,
                            height: 21 / 18,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFFFFFFF),
                          ),
                        ),
                        Text(
                          t.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: T.font,
                            fontSize: 17,
                            height: 21 / 17,
                            fontWeight: FontWeight.w400,
                            color:
                                const Color(0xFFFFFFFF).withValues(alpha: 0.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _PlayerIconButton(
                    icon: _favorite ? SfSymbols.starFill : SfSymbols.star,
                    size: 24,
                    hitSize: 34,
                    color: const Color(0xFFFFFFFF).withValues(alpha: 0.8),
                    onTap: () => setState(() => _favorite = !_favorite),
                  ),
                  const SizedBox(width: 8),
                  _PlayerIconButton(
                    icon: SfSymbols.ellipsis,
                    size: 22,
                    hitSize: 34,
                    color: const Color(0xFFFFFFFF).withValues(alpha: 0.8),
                    onTap: () => showMoreActionsSheet(context, track: t),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _lyricsProgressRail(t, _progress),
              const SizedBox(height: 16),
              Row(
                children: [
                  // Landscape mirrors upstream LandscapeMiniPlayer.kt:133-187:
                  // independent shuffle toggle + repeat / repeat.1 two-state.
                  ValueListenableBuilder<bool>(
                    valueListenable: shuffleEnabled,
                    builder: (_, on, _) => Opacity(
                      opacity: on ? 0.5 : 0.2,
                      child: _PlayerIconButton(
                        icon: SfSymbols.shuffle,
                        size: 22,
                        color: const Color(0xFFFFFFFF),
                        onTap: () => setPlayMode(
                          on ? PlayMode.repeatAll : PlayMode.shuffle,
                        ),
                      ),
                    ),
                  ),
                  Expanded(child: _transportRow(t, compact: true)),
                  ValueListenableBuilder<PlayMode>(
                    valueListenable: playMode,
                    builder: (_, mode, _) => Opacity(
                      opacity: mode == PlayMode.repeatAll ||
                              mode == PlayMode.repeatOne
                          ? 0.5
                          : 0.2,
                      child: _PlayerIconButton(
                        icon: mode == PlayMode.repeatOne
                            ? SfSymbols.repeat1
                            : SfSymbols.repeat,
                        size: 22,
                        color: const Color(0xFFFFFFFF),
                        onTap: () => setPlayMode(
                          mode == PlayMode.repeatOne
                              ? PlayMode.repeatAll
                              : PlayMode.repeatOne,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // Right lyrics pane — full height, 16dp text inset, 100dp top fade.
        if (_tabletDetail)
          Positioned(
            top: 0,
            bottom: 0,
            left: left + paneWidth + margin,
            right: 0,
            child: Padding(
              padding: EdgeInsets.only(right: margin),
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () {
                  if (t.duration.inSeconds > 0) {
                    _seekAbsolute(Duration.zero);
                  }
                },
                child: LyricsView(
                  sheet: _sheet,
                  position: current,
                  duration: t.duration,
                  focusRatio: 0.5,
                  horizontalPadding: 16,
                  topFadeHeight: 100,
                  bottomOverlayHeight: 0,
                  onSeek: (target) => _seekAbsolute(target),
                ),
              ),
            ),
          ),
        // Bottom-right detail buttons: lyrics + queue at white 50%.
        Positioned(
          right: math.max(40.0, pad.right),
          bottom: math.max(24.0, pad.bottom),
          child: Opacity(
            opacity: 0.5,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _PlayerIconButton(
                  icon: _tabletDetail
                      ? SfSymbols.quoteBubbleFill
                      : SfSymbols.quoteBubble,
                  size: 22,
                  color: const Color(0xFFFFFFFF),
                  onTap: () => setState(() => _tabletDetail = !_tabletDetail),
                ),
                const SizedBox(width: 2),
                _PlayerIconButton(
                  icon: SfSymbols.listBullet,
                  size: 22,
                  color: const Color(0xFFFFFFFF),
                  onTap: () => showPlayerQueueSheet(context),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Landscape player — port of MeloX `NowPlayingLandscapeView`:
  /// left square artwork (side = min(h, w*0.43, 460), radius 12) and a
  /// right panel with song header + Apple Music lyrics + a page selector.
  Widget _landscapeContent(Track t) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final side = [h, w * 0.43, 460.0].reduce((a, b) => a < b ? a : b);
        final spacing = (w * 0.035).clamp(18.0, 38.0);
        final current = Duration(
          seconds: (t.duration.inSeconds * _progress).round(),
        );

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              // Dismissal handle: 58x4dp white 30% at topSafeArea + 18dp.
              Padding(
                padding: EdgeInsets.only(
                  top: MediaQuery.paddingOf(context).top + 10,
                ),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _dismissPlayer,
                  child: SizedBox(
                    width: 58,
                    height: 20,
                    child: Center(
                      child: Container(
                        width: 58,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFFFF)
                              .withValues(alpha: 0.30),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1100),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Left: square artwork with playing-state shadow.
                        SizedBox(
                          width: side,
                          height: side,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 450),
                            curve: Curves.easeOut,
                            transformAlignment: Alignment.center,
                            transform: Matrix4.diagonal3Values(
                              _playing ? 1.0 : 0.75,
                              _playing ? 1.0 : 0.75,
                              1,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF000000,
                                  ).withValues(alpha: _playing ? 0.32 : 0.18),
                                  blurRadius: _playing ? 24 : 14,
                                  offset: Offset(0, _playing ? 12 : 7),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Artwork(
                                palette: t.palette,
                                glyph: '',
                                radius: 12,
                                showGlyph: false,
                                imageUrl: t.artworkUrl,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: spacing),
                        // Right panel: header + Apple Music lyrics + selector.
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          t.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontFamily: T.font,
                                            fontSize: 16,
                                            height: 20 / 16,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFFFFFFFF),
                                          ),
                                        ),
                                        Text(
                                          t.artist,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily: T.font,
                                            fontSize: 15,
                                            height: 19 / 15,
                                            fontWeight: FontWeight.w400,
                                            color: const Color(0xFFFFFFFF)
                                                .withValues(alpha: 0.4),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () =>
                                        Navigator.of(context)
                                            .pushNamed('song_wiki'),
                                    child: const SfIcon(
                                      SfSymbols.arrowUpRight,
                                      size: 22,
                                      color: Color(0xFFFFFFFF),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Expanded(
                                child: LyricsView(
                                  sheet: _sheet,
                                  position: current,
                                  duration: t.duration,
                                  focusRatio: 0.30,
                                  horizontalPadding: 16,
                                  compact: true,
                                  topFadeHeight: 20,
                                  bottomOverlayHeight: 0,
                                  onSeek: (target) => _seekAbsolute(target),
                                ),
                              ),
                              const SizedBox(height: 6),
                              // Page selector + compact transport.
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  MeiMenuButton(
                                    semanticLabel: '播放队列',
                                    alignment: GlassMenuAlignment.bottomLeft,
                                    triggerBuilder: (context, open) =>
                                        GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: open,
                                      child: _landscapePageChip(
                                        icon: SfSymbols.musicNoteList,
                                        label: '队列',
                                        selected: false,
                                        onTap: () {},
                                      ),
                                    ),
                                    entries: [
                                      for (final item in (playHistory.isEmpty
                                          ? [t]
                                          : playHistory.take(8)))
                                        MeiMenuEntry(
                                          item.title,
                                          onTap: () => playTrack(item),
                                        ),
                                    ],
                                  ),
                                  _transportRow(t, compact: true),
                                  _landscapePageChip(
                                    icon: SfSymbols.quoteBubble,
                                    label: '歌词',
                                    selected: true,
                                    onTap: () {},
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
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

  Widget _landscapePageChip({
    required SfSymbol icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFFFF)
              .withValues(alpha: selected ? 0.22 : 0.08),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SfIcon(icon, size: 16, color: const Color(0xFFFFFFFF)),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontFamily: T.font,
                fontSize: 13,
                color: Color(0xFFFFFFFF),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _fmt(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

}

/// Apple-Music-style player backdrop: the artwork blurred and scaled to fill,
/// tinted by its own dominant colour, under a dark legibility veil, with a
/// slow drifting light. Mirrors `NowPlayingBackground` (blurred-artwork
/// backdrop + black scrim 0.35/0.5).
class PlayerBackdrop extends StatefulWidget {
  const PlayerBackdrop({
    super.key,
    required this.flow,
    required this.palette,
    required this.tint,
    required this.artworkUrl,
  });

  final Animation<double> flow;
  final Palette palette;
  final Color? tint;
  final String? artworkUrl;

  @override
  State<PlayerBackdrop> createState() => _PlayerBackdropState();
}

/// Port of the upstream `AmbientBackground`: the cover's four vibrant colours
/// painted as slow drifting fields over a dark base, with a bottom legibility
/// scrim.
///
/// The wash is rasterised into a tiny RGBA bitmap in Dart and stretched with
/// bilinear filtering instead of using gradient shaders: on the Impeller GLES
/// software backend shaders band or flatten into hard-edged disks, while a
/// bitmap looks identical on every renderer.
class _PlayerBackdropState extends State<PlayerBackdrop>
    with TickerProviderStateMixin {
  static const _defaults = <Color>[
    Color(0xFF2C1E4A),
    Color(0xFF52154E),
    Color(0xFF111135),
    Color(0xFF0F0F1A),
  ];

  late final AnimationController _t1 = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 15),
  )..repeat(reverse: true);
  late final AnimationController _t2 = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 23),
  )..repeat(reverse: true);
  late final AnimationController _t3 = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  )..repeat(reverse: true);
  late final AnimationController _blend = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  List<Color> _from = _defaults;
  List<Color> _to = _defaults;
  String? _loadedUrl;
  ui.Image? _image;
  Timer? _paintTimer;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _repaint();
    _paintTimer = Timer.periodic(
      const Duration(milliseconds: 320),
      (_) => _repaint(),
    );
  }

  @override
  void didUpdateWidget(covariant PlayerBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.artworkUrl != widget.artworkUrl) _load();
  }

  @override
  void dispose() {
    _paintTimer?.cancel();
    _image?.dispose();
    _t1.dispose();
    _t2.dispose();
    _t3.dispose();
    _blend.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final url = widget.artworkUrl;
    if (url == null || url.isEmpty) {
      if (_loadedUrl != null) {
        setState(() {
          _loadedUrl = null;
          _from = _currentColors();
          _to = _defaults;
          _blend.forward(from: 0);
        });
      }
      return;
    }
    if (url == _loadedUrl) return;
    _loadedUrl = url;
    final sep = url.contains('?') ? '&' : '?';
    final palette = await coverVibrantPalette('$url${sep}param=200y200');
    if (!mounted || _loadedUrl != url) return;
    if (palette == null || palette.length < 4) return;
    setState(() {
      _from = _currentColors();
      _to = palette;
      _blend.forward(from: 0);
    });
  }

  List<Color> _currentColors() {
    final t = Curves.easeOutCubic.transform(_blend.value);
    return [
      for (var i = 0; i < 4; i++) Color.lerp(_from[i], _to[i], t)!,
    ];
  }

  static Color _deep(Color c) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness * 0.52).clamp(0.06, 0.44))
        .withSaturation((hsl.saturation * 0.92).clamp(0.0, 1.0))
        .toColor();
  }

  void _repaint() {
    if (!mounted) return;
    const w = 48;
    const h = 96;
    final raw = _currentColors().map(_deep).toList();
    var c0 = raw[0];
    final c1 = raw[1];
    var c2 = raw[2];
    final c3 = raw[3];
    // Fold the cover's average colour in so the wash keeps the artwork's
    // overall hue (e.g. the pink/violet cast) instead of only its buckets.
    final tint = widget.tint;
    if (tint != null) {
      final t = _deep(tint);
      c0 = Color.lerp(c0, t, 0.62)!;
      c2 = Color.lerp(c2, t, 0.36)!;
    }
    final base = Color.lerp(c1, const Color(0xFF000000), 0.62)!;
    final t1 = _t1.value, t2 = _t2.value, t3 = _t3.value;

    double gauss(double u, double v, double cx, double cy, double s) {
      final dx = u - cx;
      final dy = v - cy;
      final d2 = dx * dx + dy * dy;
      return math.exp(-d2 / (2 * s * s));
    }

    // Field centres/radii follow the original drifting circles, but with a
    // wide sigma so the screen sees only smooth colour, never an edge.
    final fs = <List<double>>[
      [0.18 + 0.10 * t1, 0.08 - 0.06 * t2, 0.62],
      [0.90 - 0.10 * t2, 0.62 + 0.08 * t1, 0.58],
      [0.40 + 0.08 * t3, 0.98 - 0.06 * t3, 0.52],
      [0.72 - 0.08 * t1, 0.30 + 0.08 * t3, 0.48],
    ];
    final fieldColors = [c0, c1, c2, c3];
    final pixels = Uint8List(w * h * 4);
    for (var y = 0; y < h; y++) {
      final v = y / (h - 1);
      final double scrim;
      if (v < 0.42) {
        scrim = 0.10 * (v / 0.42);
      } else {
        scrim = 0.10 + 0.50 * ((v - 0.42) / 0.58);
      }
      for (var x = 0; x < w; x++) {
        final u = x / (w - 1);
        var r = base.r * 1.05;
        var g = base.g * 1.05;
        var b = base.b * 1.05;
        var total = 1.05;
        for (var i = 0; i < 4; i++) {
          final f = fs[i];
          final wgt = gauss(u, v, f[0], f[1], f[2]) * 1.15;
          if (wgt < 0.002) continue;
          final col = fieldColors[i];
          r += col.r * wgt;
          g += col.g * wgt;
          b += col.b * wgt;
          total += wgt;
        }
        final veil = 1.0 - scrim;
        final o = (y * w + x) * 4;
        pixels[o] = ((r / total) * veil * 255).round().clamp(0, 255);
        pixels[o + 1] = ((g / total) * veil * 255).round().clamp(0, 255);
        pixels[o + 2] = ((b / total) * veil * 255).round().clamp(0, 255);
        pixels[o + 3] = 255;
      }
    }
    final gen = ++_generation;
    ui.decodeImageFromPixels(pixels, w, h, ui.PixelFormat.rgba8888, (img) {
      if (!mounted || gen != _generation) {
        img.dispose();
        return;
      }
      final old = _image;
      setState(() => _image = img);
      old?.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final img = _image;
    if (img == null) {
      return const ColoredBox(color: Color(0xFF0F0F1A));
    }
    return RawImage(
      image: img,
      fit: BoxFit.fill,
      filterQuality: FilterQuality.medium,
      width: double.infinity,
      height: double.infinity,
      isAntiAlias: false,
    );
  }
}

/// Interactive progress rail matching `AppleMusicProgressSlider.kt`.
///
/// Rest: 7dp rail, track alpha 0.6, labels alpha 0.45. Pressed/dragging:
/// 12dp rail, scale 1.05, track alpha 0.8, labels alpha 0.62 — all animated
/// with `spring(dampingRatio = 0.6, stiffness = 200)`.
class _PlayerProgressSlider extends StatefulWidget {
  const _PlayerProgressSlider({
    required this.progress,
    required this.duration,
    required this.onSeekFraction,
  });

  final double progress;
  final Duration duration;
  final ValueChanged<double> onSeekFraction;

  @override
  State<_PlayerProgressSlider> createState() => _PlayerProgressSliderState();
}

class _PlayerProgressSliderState extends State<_PlayerProgressSlider>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spring;
  bool _pressed = false;
  double _value = 0;

  @override
  void initState() {
    super.initState();
    _spring = AnimationController.unbounded(vsync: this, value: 0)
      ..addListener(() {
        if (mounted) setState(() => _value = _spring.value.clamp(0.0, 1.0));
      });
  }

  @override
  void dispose() {
    _spring.dispose();
    super.dispose();
  }

  void _setPressed(bool pressed) {
    if (_pressed == pressed) return;
    _pressed = pressed;
    _spring.animateWith(
      SpringSimulation(
        SpringDescription.withDampingRatio(
          mass: 1,
          stiffness: 200,
          ratio: 0.6,
        ),
        _spring.value,
        pressed ? 1.0 : 0.0,
        0,
      ),
    );
  }

  void _seek(Offset local, double width) {
    if (width <= 0) return;
    widget.onSeekFraction((local.dx / width).clamp(0.0, 1.0));
  }

  String _fmt(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final fraction = widget.progress.clamp(0.0, 1.0).toDouble();
    final scale = 1 + 0.05 * _value;
    final timeOpacity = 0.45 + 0.17 * _value;
    final trackOpacity = 0.6 + 0.2 * _value;
    final thickness = 7 + 5 * _value;
    final totalSeconds = widget.duration.inSeconds;
    final current = Duration(seconds: (totalSeconds * fraction).round());
    final remaining = Duration(seconds: (totalSeconds * (1 - fraction)).round());

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) {
                _setPressed(true);
                _seek(d.localPosition, width);
              },
              onTapUp: (_) => _setPressed(false),
              onTapCancel: () => _setPressed(false),
              onHorizontalDragStart: (d) {
                _setPressed(true);
                _seek(d.localPosition, width);
              },
              onHorizontalDragUpdate: (d) => _seek(d.localPosition, width),
              onHorizontalDragEnd: (_) => _setPressed(false),
              onHorizontalDragCancel: () => _setPressed(false),
              child: SizedBox(
                height: 20,
                child: Center(
                  child: Transform.scale(
                    scale: scale,
                    child: Opacity(
                      opacity: trackOpacity.clamp(0.0, 1.0),
                      child: SizedBox(
                        width: width,
                        height: 14,
                        child: Stack(
                          alignment: Alignment.centerLeft,
                          children: [
                            Container(
                              height: thickness,
                              width: width,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFFFF)
                                    .withValues(alpha: 0.5),
                                borderRadius:
                                    BorderRadius.circular(thickness / 2),
                              ),
                            ),
                            Container(
                              height: thickness,
                              width: width * fraction,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFFFF),
                                borderRadius:
                                    BorderRadius.circular(thickness / 2),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        SizedBox(
          height: 22,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: Transform.scale(
                  scale: scale,
                  child: Opacity(
                    opacity: timeOpacity.clamp(0.0, 1.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _fmt(current),
                          style: TextStyle(
                            fontFamily: T.font,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: const Color(0xFFFFFFFF),
                          ),
                        ),
                        Text(
                          '-${_fmt(remaining)}',
                          style: TextStyle(
                            fontFamily: T.font,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: const Color(0xFFFFFFFF),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0x14FFFFFF),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Original PlayerQualityDropdown.kt:209-215.
                    SfIcon(
                      SfSymbols.waveform,
                      size: 10,
                      color: const Color(0xFFFFFFFF).withValues(alpha: 0.45),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '无损',
                      style: TextStyle(
                        fontFamily: T.font,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFFFFFFFF).withValues(alpha: 0.45),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Transport button matching `PlayerControls.kt` (`PlayerTransportButton`):
/// only a white 10% circular wash appears while pressed, 40ms in / 300ms out,
/// with no disc or scale change. A quick tap keeps the wash visible for 40ms.
class _TransportButton extends StatefulWidget {
  const _TransportButton({
    required this.icon,
    required this.size,
    required this.onTap,
    this.diameter = 64,
    this.iconOffsetX = 0,
  });

  final SfSymbol icon;
  final double size;
  final VoidCallback onTap;
  final double diameter;
  final double iconOffsetX;

  @override
  State<_TransportButton> createState() => _TransportButtonState();
}

class _TransportButtonState extends State<_TransportButton> {
  bool _pressed = false;
  bool _clickFeedback = false;
  Timer? _feedbackTimer;

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    super.dispose();
  }

  bool get _active => _pressed || _clickFeedback;

  void _handleTap() {
    _feedbackTimer?.cancel();
    setState(() => _clickFeedback = true);
    _feedbackTimer = Timer(const Duration(milliseconds: 40), () {
      if (mounted) setState(() => _clickFeedback = false);
    });
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: _handleTap,
      child: SizedBox(
        width: widget.diameter,
        height: widget.diameter,
        child: Center(
          child: AnimatedContainer(
            duration: Duration(milliseconds: _active ? 40 : 300),
            curve: Curves.easeOutQuad,
            width: widget.diameter,
            height: widget.diameter,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFFFFFFF).withValues(
                alpha: _active ? 0.10 : 0.0,
              ),
            ),
            child: Center(
              child: Transform.translate(
                offset: Offset(widget.iconOffsetX, 0),
                child: SfIcon(
                  widget.icon,
                  size: widget.size,
                  color: const Color(0xFFFFFFFF),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Action button matching `ShadowedIconButton` / `PlayerPageActionButton`:
/// 48dp hit target, press alpha 0.6 (unselected only), and a 36dp white
/// selected disc with the glyph cut out (`BlendMode.DstOut` upstream).
class _PlayerIconButton extends StatefulWidget {
  const _PlayerIconButton({
    super.key,
    required this.icon,
    required this.size,
    required this.onTap,
    this.color = const Color(0xFFFFFFFF),
    this.hitSize = 48,
    this.pressedAlpha = 0.6,
    this.selected = false,
  });

  final SfSymbol icon;
  final double size;
  final VoidCallback onTap;
  final Color color;
  final double hitSize;
  final double pressedAlpha;
  final bool selected;

  @override
  State<_PlayerIconButton> createState() => _PlayerIconButtonState();
}

class _PlayerIconButtonState extends State<_PlayerIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final visual = selected
        ? _CutoutDiscIcon(
            symbol: widget.icon,
            iconSize: widget.size,
            diameter: 36,
          )
        : SfIcon(widget.icon, size: widget.size, color: widget.color);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: SizedBox(
        width: widget.hitSize,
        height: widget.hitSize,
        child: Center(
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 80),
            opacity: (_pressed && !selected) ? widget.pressedAlpha : 1.0,
            child: visual,
          ),
        ),
      ),
    );
  }
}

/// White disc with an SF Symbol shape knocked out, reproducing upstream
/// `PlayerPageActionButton`'s `BlendMode.DstOut` selected state.
class _CutoutDiscIcon extends StatefulWidget {
  const _CutoutDiscIcon({
    required this.symbol,
    required this.iconSize,
    required this.diameter,
  });

  final SfSymbol symbol;
  final double iconSize;
  final double diameter;

  @override
  State<_CutoutDiscIcon> createState() => _CutoutDiscIconState();
}

class _CutoutDiscIconState extends State<_CutoutDiscIcon> {
  static final Map<String, Future<_ParsedGlyph?>> _cache = {};
  _ParsedGlyph? _glyph;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _CutoutDiscIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.symbol != widget.symbol) _load();
  }

  void _load() {
    final symbol = widget.symbol;
    _cache
        .putIfAbsent(
          symbol.name,
          () async => _ParsedGlyph.load('assets/icons/sf/${symbol.name}.svg'),
        )
        .then((glyph) {
      if (mounted && widget.symbol == symbol) {
        setState(() => _glyph = glyph);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.diameter,
      height: widget.diameter,
      child: CustomPaint(
        painter: _CutoutDiscPainter(
          glyph: _glyph,
          iconSize: widget.iconSize,
        ),
      ),
    );
  }
}

class _ParsedGlyph {
  _ParsedGlyph(this.path, this.translateX, this.translateY);

  final Path path;
  final double translateX;
  final double translateY;

  static Future<_ParsedGlyph?> load(String asset) async {
    try {
      final svg = await rootBundle.loadString(asset);
      final dMatch = RegExp(r'<path[^>]*\sd="([^"]+)"').firstMatch(svg);
      if (dMatch == null) return null;
      final tMatch =
          RegExp(r'translate\(\s*([-0-9.]+)[ ,]+([-0-9.]+)\s*\)')
              .firstMatch(svg);
      final tx = double.tryParse(tMatch?.group(1) ?? '') ?? 0;
      final ty = double.tryParse(tMatch?.group(2) ?? '') ?? 0;
      return _ParsedGlyph(_parsePath(dMatch.group(1)!), tx, ty);
    } catch (_) {
      return null;
    }
  }

  static Path _parsePath(String d) {
    final tokens = RegExp(r'[MLCZmlcz]|-?\d*\.?\d+')
        .allMatches(d)
        .map((m) => m.group(0)!)
        .toList();
    final path = Path();
    var i = 0;
    var cmd = '';
    while (i < tokens.length) {
      final t = tokens[i];
      if (RegExp(r'^[A-Za-z]$').hasMatch(t)) {
        cmd = t;
        i++;
        if (cmd == 'Z' || cmd == 'z') {
          path.close();
          continue;
        }
      }
      if (i >= tokens.length) break;
      switch (cmd) {
        case 'M':
        case 'm':
          final x = double.parse(tokens[i++]);
          final y = double.parse(tokens[i++]);
          path.moveTo(x, y);
          cmd = cmd == 'm' ? 'l' : 'L';
          break;
        case 'L':
        case 'l':
          final x = double.parse(tokens[i++]);
          final y = double.parse(tokens[i++]);
          path.lineTo(x, y);
          break;
        case 'C':
        case 'c':
          final x1 = double.parse(tokens[i++]);
          final y1 = double.parse(tokens[i++]);
          final x2 = double.parse(tokens[i++]);
          final y2 = double.parse(tokens[i++]);
          final x = double.parse(tokens[i++]);
          final y = double.parse(tokens[i++]);
          path.cubicTo(x1, y1, x2, y2, x, y);
          break;
        default:
          i++;
      }
    }
    return path;
  }
}

class _CutoutDiscPainter extends CustomPainter {
  _CutoutDiscPainter({required this.glyph, required this.iconSize});

  final _ParsedGlyph? glyph;
  final double iconSize;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.saveLayer(bounds, Paint());
    canvas.drawCircle(
      bounds.center,
      size.shortestSide / 2,
      Paint()..color = const Color(0xFFFFFFFF),
    );
    final g = glyph;
    if (g != null) {
      final scale = iconSize / 2048;
      canvas.save();
      canvas.translate((size.width - iconSize) / 2, (size.height - iconSize) / 2);
      canvas.scale(scale);
      canvas.translate(g.translateX, g.translateY);
      canvas.drawPath(
        g.path,
        Paint()..blendMode = BlendMode.clear,
      );
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CutoutDiscPainter oldDelegate) {
    return oldDelegate.glyph != glyph || oldDelegate.iconSize != iconSize;
  }
}
