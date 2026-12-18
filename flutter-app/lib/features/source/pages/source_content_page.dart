part of '../source_pages.dart';

class SourceContentPage extends StatefulWidget {
  const SourceContentPage({super.key, required this.id});

  /// Content id passed explicitly by the route.
  final int id;

  @override
  State<SourceContentPage> createState() => _SourceContentPageState();
}

class _SourceContentPageState extends State<SourceContentPage> {
  late Future<(Map<String, dynamic>, List<Track>)> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    final id = widget.id;
    _future = () async {
      try {
        final state = await _repo.playlistDetail(id);
        if (state is LoadData<(Map<String, dynamic>, List<Track>)>) {
          return state.value;
        }
        return (<String, dynamic>{}, <Track>[]);
      } catch (_) {
        return (<String, dynamic>{}, <Track>[]);
      }
    }();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<(Map<String, dynamic>, List<Track>)>(
      future: _future,
      builder: (context, snap) {
        final data = snap.data;
        if (data == null) {
          return GlassListPage(
            title: '音源内容',
            children: (context, collapse) => const [MeiStateView(kind: MeiStateKind.loading)],
          );
        }
        final (meta, tracks) = data;
        final name = (meta['name'] ?? '音源内容') as String;
        final cover = (meta['coverImgUrl'] ?? '') as String;
        final creator = ((meta['creator'] as Map?)?['nickname'] ?? '网易云音乐') as String;
        final count = (meta['trackCount'] as num?)?.toInt() ?? tracks.length;
        return GlassListPage(
          title: name,
          onRefresh: () async => setState(_load),
          verticalSpacing: 0,
          children: (context, collapse) => [
            Padding(
              padding: const EdgeInsets.fromLTRB(T.pageH, 8, T.pageH, 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 120,
                    height: 120,
                    child: Artwork(
                      palette: const Palette(Color(0xFF2E5A8C), Color(0xFF6E9FD0), Color(0xFF1B3A61)),
                      glyph: '歌单',
                      imageUrl: cover.isEmpty ? null : '$cover?param=300y300',
                      radius: 14,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: T.sectionOf(context).copyWith(fontSize: 20)),
                        const SizedBox(height: 4),
                        Text('$creator · $count 首', style: T.rowSubtitleOf(context)),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            MeiButton(
                              icon: SfIcon(SfSymbols.playFill,
                                  size: 16, color: T.contentOf(context)),
                              label: '播放全部',
                              onTap: () {
                                if (tracks.isEmpty) return;
                                playTrack(tracks.first, autoplay: true);
                                openPlayer(context);
                              },
                            ),
                            const SizedBox(width: 8),
                            MeiButton(
                              icon: SfIcon(SfSymbols.heart,
                                  size: 16, color: T.contentOf(context)),
                              label: '收藏',
                              onTap: () => showInfoDialog(context,
                                  title: '收藏', message: '已收藏「$name」。'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (tracks.isEmpty)
              const MeiStateView(kind: MeiStateKind.empty, message: '内容加载失败或暂不可用')
            else
              MeiGroup(
                children: [
                  for (var i = 0; i < tracks.length; i++)
                    MeiTrackRow(
                      track: tracks[i],
                      index: i + 1,
                      subtitleOverride:
                          '${tracks[i].artist} · ${formatDuration(tracks[i].duration)}',
                      onTap: () {
                        playTrack(tracks[i], autoplay: true);
                        openPlayer(context);
                      },
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// source/artist/songs — 音源歌手歌曲
// ---------------------------------------------------------------------------
