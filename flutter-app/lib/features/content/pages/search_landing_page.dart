part of '../content_pages.dart';

class SearchLandingPage extends StatefulWidget {
  const SearchLandingPage({super.key});

  @override
  State<SearchLandingPage> createState() => _SearchLandingPageState();
}

class _SearchLandingPageState extends State<SearchLandingPage> {
  final _controller = TextEditingController();
  late final Future<LoadState<List<Playlist>>> _charts = _repo.playlists();
  late final Future<LoadState<List<String>>> _hot = _repo.hotSearch();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _search(String q) {
    final query = q.trim();
    if (query.isEmpty) return;
    lastSearchQuery.value = query;
    final history = _store.s('search.history', '');
    final list = history.isEmpty ? <String>[] : history.split('\u0001');
    list.remove(query);
    list.insert(0, query);
    _store.set('search.history', list.take(10).join('\u0001'));
    Navigator.of(context).pushNamed('search_result');
  }

  @override
  Widget build(BuildContext context) {
    final historyRaw = _store.s('search.history', '');
    final history = historyRaw.isEmpty
        ? <String>[]
        : historyRaw.split('\u0001');
    return PrefBuilder(
      builder: (context) => GlassListPage(
        title: '搜索',
        children: (context, collapse) => [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: T.pageH),
            child: MeiSearchBar(
              controller: _controller,
              placeholder: '搜索',
              onSubmitted: _search,
            ),
          ),
          if (history.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(T.pageH, 16, T.pageH, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('最近搜索', style: T.sectionHintOf(context)),
                      ),
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(44, 28),
                        onPressed: () => _store.set('search.history', ''),
                        child: Text('清空', style: T.rowSubtitleOf(context)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  GlassGroupedSection(
                    surfaceStyle: GlassSurfaceStyle.solid,
                    children: [
                      for (final q in history)
                        GlassListTile(
                          title: Text(q, style: T.bodyOf(context)),
                          leading: SfIcon(
                            SfSymbols.clock,
                            size: 18,
                            color: T.tertiaryOf(context),
                          ),
                          trailing: CupertinoButton(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(36, 36),
                            onPressed: () {
                              final next = history
                                  .where((e) => e != q)
                                  .toList();
                              _store.set('search.history', next.join('\u0001'));
                            },
                            child: SfIcon(
                              SfSymbols.xmark,
                              size: 14,
                              color: T.tertiaryOf(context),
                            ),
                          ),
                          onTap: () => _search(q),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(T.pageH, 16, T.pageH, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('热搜', style: T.sectionOf(context).copyWith(fontSize: 20)),
                const SizedBox(height: 8),
                FutureBuilder<LoadState<List<String>>>(
                  future: _hot,
                  builder: (context, snap) {
                    final state = snap.data;
                    final words = state is LoadData<List<String>>
                        ? state.value
                        : const <String>[];
                    if (words.isEmpty) return const SizedBox.shrink();
                    return SizedBox(
                      height: 44,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: words.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, i) => GestureDetector(
                          onTap: () => _search(words[i]),
                          child: MeiCard(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Center(
                              child: Text(
                                words[i],
                                style: T
                                    .rowSubtitleOf(context)
                                    .copyWith(
                                      color: T.contentOf(context),
                                      fontSize: 15,
                                    ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(T.pageH, 18, T.pageH, 4),
            child: Text(
              '推荐歌单',
              style: T.sectionOf(context).copyWith(fontSize: 20),
            ),
          ),
          SizedBox(
            height: 200,
            child: FutureBuilder<LoadState<List<Playlist>>>(
              future: _charts,
              builder: (context, snap) {
                final state = snap.data;
                final playlists = state is LoadData<List<Playlist>>
                    ? state.value
                    : <Playlist>[];
                if (playlists.isEmpty) {
                  return const Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CupertinoActivityIndicator(radius: 10),
                    ),
                  );
                }
                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: T.pageH),
                  itemCount: playlists.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: T.playlistSpacing),
                  itemBuilder: (_, i) => PlaylistTile(
                    playlist: playlists[i],
                    onTap: () =>
                        goWith(context, 'playlist', playlists[i].id),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(T.pageH, 14, T.pageH, 8),
            child: Text(
              '分类',
              style: T.sectionOf(context).copyWith(fontSize: 20),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: T.pageH),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: searchCategories.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.55,
              ),
              itemBuilder: (context, i) {
                final (title, icon, a, b) = searchCategories[i];
                return GestureDetector(
                  onTap: () {
                    if (title == '播客') {
                      go(context, 'podcasts');
                    } else {
                      _store.set('playlist.category', title);
                      go(context, 'playlist_category');
                    }
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [a, b],
                      ),
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Stack(
                      children: [
                        Positioned(
                          right: 2,
                          top: 0,
                          child: Transform.rotate(
                            angle: -0.14,
                            child: SfIcon(
                              icon,
                              size: 52,
                              color: const Color(0xFFFFFFFF)
                                  .withValues(alpha: 0.22),
                            ),
                          ),
                        ),
                        Align(
                          alignment: Alignment.bottomLeft,
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: T.font,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFFFFFFF),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// search_result — 搜索结果
// ---------------------------------------------------------------------------
