import 'package:cupertino_ui/cupertino_ui.dart';
import 'page_utils.dart';
import '../state/playback_state.dart';

import '../design_system/design_system.dart';
import '../domain/models.dart';
import 'track_actions.dart';
import '../design_system/icons/sf_icon.dart';

/// The wide (tablet) presentation of a song list.
///
/// Mirrors MeiloX's `SongListLandscapeLayout.Split`: two equal columns that
/// scroll independently — the left pane holds the cover and the metadata,
/// the right pane holds the track list.
///
/// Reference: `screen/playlist/CommonSongListScreen.kt`.
class SplitSongList extends StatelessWidget {
  const SplitSongList({
    super.key,
    required this.title,
    required this.subtitle,
    required this.tracks,
    this.cover,
    this.coverUrl,
    this.countLabel,
    this.onTrackTap,
  });

  final String title;
  final String subtitle;
  final List<Track> tracks;

  /// The cover art shown in the left pane.
  final Widget? cover;
  final String? coverUrl;

  /// The track count under the title.
  final String? countLabel;
  final void Function(Track track)? onTrackTap;

  @override
  Widget build(BuildContext context) {
    final panePadding = EdgeInsets.only(
      top: MediaQuery.paddingOf(context).top + T.toolbarH,
      bottom: T.miniHWide + T.barBottomMargin * 2,
      left: T.horizontalSideMargin,
      right: T.horizontalSideMargin,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The hero pane — its own scroll.
        Expanded(
          child: SingleChildScrollView(
            padding: panePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ?cover,
                const SizedBox(height: 20),
                Text(title, style: T.sectionOf(context)),
                const SizedBox(height: 4),
                Text(subtitle, style: T.bodyOf(context)),
                if (countLabel != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    countLabel!,
                    style: T.bodyOf(context).copyWith(
                      color: T.secondaryContentOf(context),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                _WideActionRow(),
              ],
            ),
          ),
        ),
        // The track pane — its own scroll.
        Expanded(
          child: ListView.separated(
            padding: panePadding,
            itemCount: tracks.length,
            separatorBuilder: (_, _) => const SizedBox(height: 4),
            itemBuilder: (context, i) => SongTile(
              track: tracks[i],
              onTap: onTrackTap == null ? null : () => onTrackTap!(tracks[i]),
              trailing: TrackMenuButton(track: tracks[i]),
            ),
          ),
        ),
      ],
    );
  }
}

/// The action row under the metadata — shuffle, play, add.
///
/// The original renders these as glass buttons in the hero pane.
class _WideActionRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GlassIconButton(
          icon: const SfIcon(SfSymbols.shuffle, size: 20),
          onPressed: () {
            final list = playHistory.isEmpty ? <Track>[currentTrack.value] : playHistory;
            playTrack(list[DateTime.now().millisecond % list.length]);
          },
          semanticLabel: '随机播放',
        ),
        const SizedBox(width: 12),
        MeiButton(
          icon: const SfIcon(SfSymbols.playFill, size: 16),
          label: '播放',
          onTap: () => playTrack(currentTrack.value),
        ),
        const SizedBox(width: 12),
        GlassIconButton(
          icon: const SfIcon(SfSymbols.plus, size: 20),
          onPressed: () {
            addToQueue(currentTrack.value);
            showInfoDialog(context, title: '添加到播放队列', message: currentTrack.value.title);
          },
          semanticLabel: '添加到歌单',
        ),
      ],
    );
  }
}
