import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../domain/models.dart';
import '../../state/playback_state.dart';
import '../tokens/tokens.dart';
import 'artwork.dart';
import '../icons/sf_icon.dart';
import '../../features/player/pages/more_actions_sheet.dart';

/// The floating glass mini player.
///
/// Two presentations:
///
///   * **compact** — a 44dp capsule carrying the artwork, the title and the
///     artist, plus play and next. This is the portrait presentation.
///   * **wide** — a 64dp horizontal bar carrying the transport controls on
///     the left, the artwork and metadata in the middle, and the menu,
///     comment and queue buttons on the right. This is the wide-layout
///     presentation, matching the original tablet screenshots.
///
/// The height comes from `Dimensions.kt`: `MiniPlayerHeight = 44`,
/// `LandscapeMiniPlayerHeight = 64`.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({
    super.key,
    required this.track,
    this.onTap,
    this.playing = true,
    this.wide = false,
  });

  final Track track;
  final VoidCallback? onTap;
  final bool playing;

  /// Whether to use the wide-layout presentation.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    // No traffic in the bar until the user selects a song.
    if (track.title.isEmpty && track.id == 0) return const SizedBox.shrink();
    return GestureDetector(
      onTap: onTap,
      child: GlassContainer(
        height: wide ? T.miniHWide : T.miniH,
        shape: LiquidRoundedSuperellipse(borderRadius: wide ? 32 : 28),
        padding: EdgeInsets.symmetric(horizontal: wide ? 12 : 4),
        quality: GlassQuality.standard,
        child: wide ? _wide(context) : _compact(context),
      ),
    );
  }

  Widget _compact(BuildContext context) {
    // Upstream `MiniPlayerContent`: a 44dp capsule with 4dp padding, 28dp
    // artwork (radius 5dp, 4dp inset), 13sp/11sp metadata and only the
    // 40dp play/pause (18/16dp glyph, play nudged 1dp) + 40dp next
    // (26dp two-triangle skip glyph) buttons.
    return Row(
      children: [
        const SizedBox(width: 4),
        Padding(
          padding: const EdgeInsets.all(4),
          child: SizedBox(
            width: 28,
            height: 28,
            child: Artwork(
              palette: track.palette,
              glyph: '',
              radius: 5,
              showGlyph: false,
              imageUrl: track.artworkUrl,
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(left: 4, right: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  track.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: T.font,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: T.contentOf(context),
                  ),
                ),
                Text(
                  track.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: T.font,
                    fontSize: 11,
                    color: T.contentOf(context),
                  ),
                ),
              ],
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(-4, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ValueListenableBuilder<bool>(
                valueListenable: isPlaying,
                builder: (_, on, _) => _iconButton(
                  context,
                  on ? SfSymbols.pauseFill : SfSymbols.playFill,
                  size: on ? 18 : 16,
                  offsetX: on ? 0 : 1,
                  onPressed: togglePlayback,
                ),
              ),
              _iconButton(
                context,
                SfSymbols.forwardFill,
                size: 26,
                onPressed: nextTrack,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _wide(BuildContext context) {
    return Row(
      children: [
        // Transport on the left.
        ValueListenableBuilder<PlayMode>(
          valueListenable: playMode,
          builder: (_, mode, _) {
            final on = mode == PlayMode.shuffle;
            return _iconButton(
              context,
              SfSymbols.shuffle,
              size: 18,
              active: on,
              onPressed: () => setPlayMode(
                on ? PlayMode.repeatAll : PlayMode.shuffle,
              ),
            );
          },
        ),
        _iconButton(
          context,
          SfSymbols.backwardFill,
          size: 18,
          onPressed: previousTrack,
        ),
        ValueListenableBuilder<bool>(
          valueListenable: isPlaying,
          builder: (_, on, _) => _iconButton(
            context,
            on ? SfSymbols.pauseFill : SfSymbols.playFill,
            size: 22,
            offsetX: on ? 0 : 1,
            onPressed: togglePlayback,
          ),
        ),
        _iconButton(
          context,
          SfSymbols.forwardFill,
          size: 18,
          onPressed: nextTrack,
        ),
        ValueListenableBuilder<bool>(
          valueListenable: repeatEnabled,
          builder: (_, on, _) => _iconButton(
            context,
            SfSymbols.repeat,
            size: 18,
            active: on,
            onPressed: () => repeatEnabled.value = !repeatEnabled.value,
          ),
        ),
        const SizedBox(width: 12),
        // Artwork and metadata in the middle.
        SizedBox(
          width: 48,
          height: 48,
          child: Artwork(
            palette: track.palette,
            glyph: '',
            radius: T.rMiniArtwork,
            showGlyph: false,
            imageUrl: track.artworkUrl,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: _meta(context)),
        // Secondary actions on the right.
        _iconButton(
          context,
          SfSymbols.ellipsis,
          size: 18,
          onPressed: () => showMoreActionsSheet(context, track: track),
        ),
        _iconButton(
          context,
          SfSymbols.bubbleLeftAndBubbleRight,
          size: 18,
          onPressed: () => Navigator.of(context).pushNamed('comment', arguments: (type: 'track', id: track.id)),
        ),
        _iconButton(
          context,
          SfSymbols.listBullet,
          size: 18,
          onPressed: () => showPlayerQueueSheet(context),
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _meta(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          track.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: T.miniTitleOf(context),
        ),
        const SizedBox(height: 1),
        Text(
          track.artist,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: T.miniSubOf(context),
        ),
      ],
    );
  }

  Widget _iconButton(
    BuildContext context,
    SfSymbol icon, {
    double size = 20,
    bool active = false,
    double offsetX = 0,
    required VoidCallback onPressed,
  }) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      minimumSize: const Size(40, 40),
      onPressed: onPressed,
      child: Transform.translate(
        offset: Offset(offsetX, 0),
        child: SfIcon(
          icon,
          size: size,
          color: active ? T.accentOf(context) : T.contentOf(context),
        ),
      ),
    );
  }



}
