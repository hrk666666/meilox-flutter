part of '../library_extra_pages.dart';

class LocalSongListPage extends StatelessWidget {
  const LocalSongListPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Local scanning is not wired yet; never fall back to demo data.
    const songs = <Track>[];
    return GlassListPage(
      title: '全部歌曲',
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
          child: Column(
            children: [
              Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  color: T.systemGray5Of(context),
                  borderRadius: BorderRadius.circular(22),
                ),
                alignment: Alignment.center,
                child: SfIcon(SfSymbols.musicNote,
                    size: 56, color: T.tertiaryOf(context)),
              ),
              const SizedBox(height: 16),
              Text('全部歌曲', style: T.sectionOf(context).copyWith(fontSize: 22)),
              const SizedBox(height: 4),
              Text('共 ${songs.length} 首', style: T.rowSubtitleOf(context)),
              const SizedBox(height: 12),
              MeiButton(
                icon: SfIcon(SfSymbols.playFill, size: 18, color: T.contentOf(context)),
                label: '播放全部',
                onTap: () {
                  if (songs.isEmpty) {
                    showInfoDialog(context, title: '播放全部', message: '本地还没有歌曲。');
                  } else {
                    playTrack(songs.first, autoplay: true);
                    openPlayer(context);
                  }
                },
              ),
            ],
          ),
        ),
        if (songs.isEmpty)
          const MeiStateView(kind: MeiStateKind.empty, message: '还没有本地歌曲')
        else
          Column(
            children: [
              for (final t in songs)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: T.pageH),
                  child: SongTile(
                    track: t,
                    trailing: TrackMenuButton(track: t),
                    onTap: () {
                      playTrack(t, autoplay: true);
                      openPlayer(context);
                    },
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// podcasts — 播客
// ---------------------------------------------------------------------------
