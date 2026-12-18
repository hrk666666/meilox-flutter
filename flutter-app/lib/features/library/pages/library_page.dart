import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../api/music_repository.dart';
import '../../../domain/models.dart';
import '../../../state/playback_state.dart';
import '../../../state/settings_store.dart';
import '../../../design_system/design_system.dart';
import '../../../pages/shell.dart';
import '../../../pages/track_actions.dart';
import '../../../design_system/icons/sf_icon.dart';

const _libraryFilters = ['歌曲', '歌单', '专辑', '播客', '下载', '云盘', '历史'];
final _libraryRepo = MusicRepository();

class LibraryPage extends StatefulWidget {
  const LibraryPage({
    super.key,
    required this.tabIndex,
    required this.onTabSelected,
    required this.onOpenPlayer,
  });

  final int tabIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onOpenPlayer;

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  late final Set<int> _filter = {
    switch (SettingsStore.I.s('appearance.libraryPage', 'default')) {
      'songs' => 0,
      'playlists' => 1,
      'albums' => 2,
      'artists' => 3,
      _ => 0,
    },
  };
  late Future<LoadState<(Map<String, dynamic>, List<Track>)>> _songs =
      _libraryRepo.playlistDetail(3778678);

  @override
  Widget build(BuildContext context) {
    return CollapsingGlassPage(
      title: '媒体库',
      // MeiloX: `showsLargeTitle = !device.usesWideLayout`.
      showsLargeTitle: !deviceInfoOf(context).usesWideLayout,
      showBack: false,
      appBarActions: const [AccountPill()],
      bottomBar: buildRootTabBar(
        context,
        index: widget.tabIndex,
        onSelected: widget.onTabSelected,
        accessory: MiniPlayer(
          track: currentTrack.value,
          onTap: widget.onOpenPlayer,
          playing: false,
        ),
      ),
      bodyBuilder: (context, controller, collapse) => Stack(
        children: [
          ListView(
            controller: controller,
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top +
                  (deviceInfoOf(context).usesWideLayout ? T.toolbarH : 44),
              bottom: bottomChromeReservation(context) +
                  MediaQuery.paddingOf(context).bottom +
                  16,
            ),
            children: [
              FadingLargeTitle(text: '媒体库', collapse: collapse),
              const SizedBox(height: 18),
              SearchField(onTap: () => Navigator.of(context).pushNamed('search')),
              const SizedBox(height: 14),
              FilterChips(
                items: _libraryFilters,
                selected: _filter,
                onSelected: (s) => setState(
                  () => _filter
                    ..clear()
                    ..addAll(s),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: T.pageH),
                child: SettingsStore.I.s('appearance.libraryStyle', 'default') ==
                        'apple'
                    ? const SizedBox.shrink()
                    : _QuickActions(onOpenPlayer: widget.onOpenPlayer),
              ),
              const SizedBox(height: 18),
              FutureBuilder<LoadState<(Map<String, dynamic>, List<Track>)>>(
                future: _songs,
                builder: (context, snap) {
                  final state = snap.data;
                  if (state == null || state is LoadLoading) {
                    return const MeiStateView(kind: MeiStateKind.loading);
                  }
                  if (state is LoadError<(Map<String, dynamic>, List<Track>)>) {
                    return MeiStateView(
                      kind: MeiStateKind.error,
                      message: state.message,
                      onRetry: () => setState(() {
                        _songs = _libraryRepo.playlistDetail(3778678);
                      }),
                    );
                  }
                  final tracks = state is LoadData<(Map<String, dynamic>, List<Track>)>
                      ? state.value.$2
                      : <Track>[];
                  if (tracks.isEmpty) {
                    return const MeiStateView(kind: MeiStateKind.empty, message: '还没有歌曲');
                  }
                  return Column(
                    children: [
                      for (var i = 0; i < tracks.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: T.pageH),
                          child: SongTile(
                            track: tracks[i],
                            trailing: TrackMenuButton(
                              track: tracks[i],
                              triggerKey: i == 0
                                  ? const ValueKey('tour_track_menu')
                                  : null,
                            ),
                            onTap: () {
                              playTrack(tracks[i], autoplay: true);
                              widget.onOpenPlayer();
                            },
                            showSeparator: i != tracks.length - 1,
                            leading: const Padding(
                              padding: EdgeInsets.only(right: 8),
                              child: SfIcon(
                                SfSymbols.star,
                                size: 15,
                                color: Color(0xFFB0B0B5),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
          Positioned(right: 16, bottom: 132, child: _RadarButton()),
        ],
      ),
    );
  }
}

/// The "播放全部 / 心动模式" card block from the reference library page.
class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onOpenPlayer});
  final VoidCallback onOpenPlayer;

  @override
  Widget build(BuildContext context) {
    Widget row(SfSymbol icon, String label, Color color) {
      return GestureDetector(
        onTap: onOpenPlayer,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 58,
          child: Row(
            children: [
              SfIcon(icon, size: 22, color: color),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontFamily: T.font,
                    fontSize: 17,
                    color: T.labelOf(context),
                  ),
                ),
              ),
              const SfIcon(
                SfSymbols.chevronRight,
                size: 16,
                color: Color(0xFFC7C7CC),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: T.cardOf(context),
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          row(SfSymbols.playFill, '播放全部', T.red),
          Padding(
            padding: EdgeInsets.only(left: 36),
            child: SizedBox(
              height: 0.5,
              child: ColoredBox(color: T.separatorOf(context)),
            ),
          ),
          row(SfSymbols.heartFill, '心动模式', T.red),
        ],
      ),
    );
  }
}

/// Floating "private radar" entry point, bottom-right above the tab bar.
class _RadarButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      width: 52,
      height: 52,
      shape: const LiquidRoundedSuperellipse(borderRadius: 26),
      quality: GlassQuality.standard,
      alignment: Alignment.center,
      child: SfIcon(SfSymbols.scope, size: 24, color: T.labelOf(context)),
    );
  }
}
