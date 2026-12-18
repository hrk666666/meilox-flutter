part of '../content_pages.dart';

class LibraryCategoryPage extends StatefulWidget {
  const LibraryCategoryPage({super.key});

  @override
  State<LibraryCategoryPage> createState() => _LibraryCategoryPageState();
}

class _LibraryCategoryPageState extends State<LibraryCategoryPage> {
  late int _tab = _store.i('library.tab', 0).clamp(0, 6);
  late final Future<LoadState<(Map<String, dynamic>, List<Track>)>> _songs =
      _repo.playlistDetail(3778678);

  void _select(int i) {
    setState(() => _tab = i);
    _store.set('library.tab', i);
  }

  @override
  Widget build(BuildContext context) {
    const tabs = ['歌曲', '歌单', '专辑', '播客', '下载', '云盘', '历史'];
    return GlassListPage(
      title: '媒体库',
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH, 8, T.pageH, 4),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < tabs.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: MeiChip(
                      label: tabs[i],
                      selected: _tab == i,
                      onTap: () => _select(i),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (_tab == 0) ...[
          MeiGroup(
            title: '全部歌曲',
            children: [
              MeiRow(
                title: '本地歌曲',
                subtitle: '扫描并管理设备上的音乐文件',
                icon: SfSymbols.folder,
                onTap: () => go(context, 'local_music'),
              ),
              MeiRow(
                title: '最近添加',
                subtitle: '按添加时间排序',
                icon: SfSymbols.clockFill,
                onTap: () => go(context, 'local_songs'),
              ),
            ],
          ),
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
                  message: '加载失败：${state.message}',
                  onRetry: () => setState(() {}),
                );
              }
              final tracks =
                  state is LoadData<(Map<String, dynamic>, List<Track>)>
                  ? state.value.$2
                  : <Track>[];
              if (tracks.isEmpty) {
                return const MeiStateView(
                  kind: MeiStateKind.empty,
                  message: '还没有歌曲',
                );
              }
              return WeiGroupedTracks(tracks: tracks, numbered: true);
            },
          ),
        ] else if (_tab == 1) ...[
          MeiGroup(
            children: [
              MeiRow(
                title: '我喜欢的音乐',
                subtitle: '网易云音乐账号歌单',
                icon: SfSymbols.heartFill,
                onTap: () => goWith(context, 'playlist', 3778678),
              ),
              MeiRow(
                title: '创建的歌单',
                icon: SfSymbols.musicNoteList,
                onTap: () => go(context, 'source/playlist/create'),
              ),
              MeiRow(
                title: '歌单广场',
                icon: SfSymbols.squareGrid2x2,
                onTap: () => go(context, 'playlist_category'),
              ),
            ],
          ),
        ] else if (_tab == 2) ...[
          MeiGroup(
            title: '专辑',
            children: [
              MeiRow(
                title: '每日推荐',
                icon: SfSymbols.starFill,
                onTap: () => go(context, 'everyday'),
              ),
              MeiRow(
                title: '查看专辑',
                icon: SfSymbols.rectangleStack,
                onTap: () => go(context, 'album'),
              ),
            ],
          ),
        ] else if (_tab == 3) ...[
          MeiGroup(
            title: '播客',
            children: [
              MeiRow(
                title: '播客发现',
                icon: SfSymbols.microphone,
                onTap: () => go(context, 'podcasts'),
              ),
            ],
          ),
        ] else if (_tab == 4) ...[
          MeiGroup(
            title: '下载',
            children: [
              MeiRow(
                title: '下载管理',
                icon: SfSymbols.arrowDownCircleFill,
                onTap: () => go(context, 'download_manage'),
              ),
              MeiRow(
                title: '下载设置',
                icon: SfSymbols.gear,
                onTap: () => go(context, 'setting/download'),
              ),
            ],
          ),
        ] else if (_tab == 5) ...[
          MeiGroup(
            title: '云盘',
            children: [
              MeiRow(
                title: '音乐云盘',
                icon: SfSymbols.icloudFill,
                onTap: () => go(context, 'cloud_music'),
              ),
            ],
          ),
        ] else ...[
          MeiGroup(
            title: '历史',
            children: [
              MeiRow(
                title: '最近播放',
                icon: SfSymbols.clockFill,
                onTap: () => go(context, 'history'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// playlist — 歌单
// ---------------------------------------------------------------------------
