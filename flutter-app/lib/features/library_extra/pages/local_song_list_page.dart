part of '../library_extra_pages.dart';

class LocalSongListPage extends StatefulWidget {
  const LocalSongListPage({super.key});

  @override
  State<LocalSongListPage> createState() => _LocalSongListPageState();
}

class _LocalSongListPageState extends State<LocalSongListPage> {
  String _query = '';
  bool _search = false;

  @override
  Widget build(BuildContext context) {
    final songs = LocalAudioLibrary.tracks;
    final shown = songs
        .where(
          (song) => [
            song.title,
            song.artist,
            song.album,
          ].any((value) => value.toLowerCase().contains(_query)),
        )
        .toList();
    return GlassListPage(
      title: '全部歌曲',
      actions: [
        MeiIconAction(
          icon: const SfIcon(SfSymbols.magnifyingglass, size: 18),
          label: '搜索本地歌曲',
          onTap: () => setState(() {
            _search = !_search;
            if (!_search) _query = '';
          }),
        ),
      ],
      children: (context, collapse) => [
        Center(
          child: Container(
            width: 180,
            height: 180,
            decoration: BoxDecoration(
              color: T.systemGray5Of(context),
              borderRadius: BorderRadius.circular(22),
            ),
            alignment: Alignment.center,
            child: SfIcon(
              SfSymbols.musicNote,
              size: 56,
              color: T.tertiaryOf(context),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              Text('共 ${songs.length} 首', style: T.rowSubtitleOf(context)),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  MeiIconAction(
                    icon: const SfIcon(SfSymbols.shuffle, size: 18),
                    label: '随机播放',
                    onTap: shown.isEmpty
                        ? null
                        : () {
                            final shuffled = List<Track>.of(shown)..shuffle();
                            playCollection(shuffled, shuffled.first);
                          },
                  ),
                  const SizedBox(width: 8),
                  MeiButton(
                    icon: const SfIcon(SfSymbols.playFill, size: 18),
                    label: '播放全部',
                    onTap: shown.isEmpty
                        ? null
                        : () => playCollection(shown, shown.first),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_search)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: MeiSearchBar(
              placeholder: '搜索本地歌曲',
              onChanged: (value) =>
                  setState(() => _query = value.trim().toLowerCase()),
            ),
          ),
        if (shown.isEmpty)
          MeiStateView(
            kind: MeiStateKind.empty,
            message: songs.isEmpty ? '还没有本地歌曲' : '没有找到歌曲',
          )
        else
          MeiGroup(
            children: [
              for (final song in shown)
                SongTile(
                  track: song,
                  onTap: () => playCollection(shown, song),
                  trailing: GlassPullDownButton(
                    icon: const SfIcon(SfSymbols.ellipsis, size: 16),
                    semanticLabel: '更多',
                    buttonWidth: 36,
                    buttonHeight: 36,
                    items: [
                      GlassMenuItem(
                        title: '下一首播放',
                        onTap: () => playNext(song),
                      ),
                      GlassMenuItem(
                        title: '添加到播放队列',
                        onTap: () => addToQueue(song),
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
