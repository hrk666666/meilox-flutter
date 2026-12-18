part of '../content_pages.dart';

class PlaylistCategoryPage extends StatefulWidget {
  const PlaylistCategoryPage({super.key});

  @override
  State<PlaylistCategoryPage> createState() => _PlaylistCategoryPageState();
}

class _PlaylistCategoryPageState extends State<PlaylistCategoryPage> {
  late String _cat;
  late Future<LoadState<List<Playlist>>> _future;

  static final List<String> _cats = [
    '全部',
    for (final c in searchCategories)
      if (c.$1 != '播客') c.$1,
  ];

  @override
  void initState() {
    super.initState();
    final stored = _store.s('playlist.category', '');
    _cat = _cats.contains(stored) ? stored : '全部';
    _future = _repo.categoryPlaylists(_cat);
  }

  void _select(String cat) {
    if (cat == _cat) return;
    setState(() {
      _cat = cat;
      _future = _repo.categoryPlaylists(cat);
    });
    _store.set('playlist.category', cat);
  }

  static String _compactCount(num value) {
    if (value >= 100000000) return '${(value / 100000000).toStringAsFixed(1)}亿';
    if (value >= 10000) return '${(value / 10000).toStringAsFixed(1)}万';
    return value.toInt().toString();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 600
        ? ((width - 32 + 12) / (164 + 12)).floor().clamp(2, 5)
        : 2;
    return GlassListPage(
      title: _cat == '全部' ? '歌单分类' : _cat,
      children: (context, collapse) => [
        // Category chips, matching SourceFeedScreen's DISCOVER row.
        SizedBox(
          height: 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _cats.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final cat = _cats[i];
              final selected = cat == _cat;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _select(cat),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? T.accentOf(context)
                        : T.systemGray5Of(context),
                    borderRadius: BorderRadius.circular(50),
                  ),
                  child: Text(
                    cat,
                    style: TextStyle(
                      fontFamily: T.font,
                      fontSize: 15,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: selected
                          ? const Color(0xFFFFFFFF)
                          : T.contentOf(context),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        FutureBuilder<LoadState<List<Playlist>>>(
          future: _future,
          builder: (context, snap) {
            final state = snap.data;
            if (state == null || state is LoadLoading) {
              return const MeiStateView(kind: MeiStateKind.loading);
            }
            if (state is LoadError<List<Playlist>>) {
              return MeiStateView(
                kind: MeiStateKind.error,
                message: '加载失败：${state.message}',
                onRetry: () => setState(() {
                  _future = _repo.categoryPlaylists(_cat);
                }),
              );
            }
            final list = state is LoadData<List<Playlist>>
                ? state.value
                : <Playlist>[];
            if (list.isEmpty) {
              return const MeiStateView(
                kind: MeiStateKind.empty,
                message: '该分类下暂无歌单',
              );
            }
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: list.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 12,
                  mainAxisExtent:
                      ((width - 32 - (columns - 1) * 12) / columns) + 52,
                ),
                itemBuilder: (_, i) {
                  final p = list[i];
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => goWith(context, 'playlist', p.id),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AspectRatio(
                          aspectRatio: 1,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Artwork(
                                palette: p.palette,
                                glyph: '',
                                imageUrl: p.coverUrl == null
                                    ? null
                                    : '${p.coverUrl}?param=300y300',
                                radius: 12,
                              ),
                              if (p.playCount > 0)
                                Positioned(
                                  right: 6,
                                  top: 6,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0x59000000),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const SfIcon(
                                          SfSymbols.playFill,
                                          size: 10,
                                          color: Color(0xFFFFFFFF),
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          _compactCount(p.playCount),
                                          style: const TextStyle(
                                            fontFamily: T.font,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: Color(0xFFFFFFFF),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 7),
                        Expanded(
                          child: Text(
                            p.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: T
                                .rowSubtitleOf(context)
                                .copyWith(color: T.contentOf(context)),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// library_category — 媒体库分类
// ---------------------------------------------------------------------------
