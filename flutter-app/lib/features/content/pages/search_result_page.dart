part of '../content_pages.dart';

class SearchResultPage extends StatefulWidget {
  const SearchResultPage({super.key});

  @override
  State<SearchResultPage> createState() => _SearchResultPageState();
}

class _SearchResultPageState extends State<SearchResultPage> {
  late final TextEditingController _controller = TextEditingController(
    text: lastSearchQuery.value,
  );
  late String _query = lastSearchQuery.value;
  int _tab = 0;
  Future<LoadState<List<Track>>>? _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = _repo.search(_query);
  }

  void _submit(String q) {
    final v = q.trim();
    if (v.isEmpty) return;
    setState(() {
      _query = v;
      lastSearchQuery.value = v;
      _load();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const tabs = ['歌曲', '专辑', '歌手', '歌单'];
    return GlassListPage(
      title: '搜索结果',
      verticalSpacing: 0,
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: T.pageH),
          child: MeiSearchBar(
            controller: _controller,
            placeholder: '搜索',
            onSubmitted: _submit,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH, 10, T.pageH, 0),
          child: GlassSegmentedControl(
            segments: [for (final t in tabs) GlassSegment(label: t)],
            selectedIndex: _tab,
            onSegmentSelected: (i) => setState(() => _tab = i),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH + 4, 12, T.pageH, 4),
          child: Text(
            '“$_query”的${tabs[_tab]}结果',
            style: T.footerHintOf(context),
          ),
        ),
        FutureBuilder<LoadState<List<Track>>>(
          future: _future,
          builder: (context, snap) {
            final state = snap.data;
            if (state == null || state is LoadLoading) {
              return const MeiStateView(kind: MeiStateKind.loading);
            }
            if (state is LoadError<List<Track>>) {
              return MeiStateView(
                kind: MeiStateKind.error,
                message: '加载失败：${state.message}',
                onRetry: () => setState(_load),
              );
            }
            final tracks = state is LoadData<List<Track>>
                ? state.value
                : <Track>[];
            if (tracks.isEmpty) {
              return MeiStateView(
                kind: MeiStateKind.empty,
                message: _query.isEmpty ? '输入关键词开始搜索' : '没有找到相关内容',
              );
            }
            if (_tab == 0) {
              return WeiGroupedTracks(tracks: tracks);
            }
            if (_tab == 1) {
              final albums = <String, Track>{};
              for (final t in tracks) {
                if (t.album.isNotEmpty) albums.putIfAbsent(t.album, () => t);
              }
              return MeiGroup(
                children: [
                  for (final e in albums.entries)
                    MeiRow(
                      title: e.key,
                      subtitle: e.value.artist,
                      leading: SizedBox(
                        width: 44,
                        height: 44,
                        child: Artwork(
                          palette: e.value.palette,
                          glyph: e.key,
                          imageUrl: e.value.artworkUrl,
                          radius: 8,
                        ),
                      ),
                      onTap: () => go(context, 'album'),
                    ),
                ],
              );
            }
            if (_tab == 2) {
              final artists = <String, Track>{};
              for (final t in tracks) {
                final name = t.artist.split(' / ').first;
                if (name.isNotEmpty) artists.putIfAbsent(name, () => t);
              }
              return MeiGroup(
                children: [
                  for (final name in artists.keys)
                    MeiRow(
                      title: name,
                      icon: SfSymbols.personCropCircleFill,
                      onTap: () {
                        _store.set('content.artistName', name);
                        go(context, 'artist');
                      },
                    ),
                ],
              );
            }
            return const MeiStateView(
              kind: MeiStateKind.empty,
              message: '该类型结果为空',
            );
          },
        ),
      ],
    );
  }
}

/// A grouped list of tracks showing real artwork and play action.
