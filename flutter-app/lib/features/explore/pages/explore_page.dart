import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show ValueListenable;

import '../../../api/bundled_netease_source.dart';
import '../../../api/music_repository.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models.dart';
import '../../../state/playback_state.dart';
import '../../../state/settings_store.dart';
import '../../home/model/feed_section.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({
    super.key,
    required this.tabIndex,
    required this.onTabSelected,
    required this.onOpenPlayer,
  });

  final int tabIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onOpenPlayer;

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final _repo = MusicRepository();
  final _cards = <FeedCard>[];
  List<({String id, String title})> _categories = [];
  String _category = '';
  String _source = '';
  String? _cursor;
  int _generation = 0;
  bool _loading = false;
  bool _failed = false;

  SettingsStore get _settings => SettingsStore.I;

  Map<String, String> get _sources => {
    if (_settings.b('source.local.enabled', true)) 'local': '本地音乐',
    if (_settings.b('source.netease.enabled', true)) 'netease': '网易云音乐',
  };

  @override
  void initState() {
    super.initState();
    _settings.addListener(_sourceChanged);
    _sourceChanged();
  }

  @override
  void dispose() {
    _settings.removeListener(_sourceChanged);
    super.dispose();
  }

  void _sourceChanged() {
    final sources = _sources;
    final preferred = _settings.s('source.browse', 'netease');
    final source = sources.containsKey(preferred)
        ? preferred
        : sources.keys.firstOrNull ?? 'none';
    if (source == _source) return;
    _source = source;
    _category = 'charts';
    _categories = [];
    _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
    if (!reset && (_cursor == null || _loading)) return;
    final generation = ++_generation;
    final cursor = reset ? null : _cursor;
    setState(() {
      if (reset) {
        _cards.clear();
        _cursor = null;
      }
      _loading = _source == 'netease';
      _failed = false;
    });
    if (!_loading) return;
    final category = _category;

    try {
      Map<String, dynamic> response;
      try {
        final value = await BundledNeteaseSource.invoke('feed.discover', {
          'categoryId': category,
          'cursor': ?cursor,
        });
        if (value is! Map<String, dynamic>) {
          throw const FormatException('发现数据格式无效');
        }
        response = value;
      } catch (_) {
        if (category != 'charts' || cursor != null) rethrow;
        final charts = await _repo.client.toplists();
        response = {
          'sections': [
            {
              'id': 'charts',
              'layout': 'PLAYLISTS',
              'items': [
                for (final chart in charts)
                  {
                    'type': 'playlist',
                    'playlist': {
                      'playlistId': chart['id'],
                      'title': chart['name'],
                      'artworkUrl': chart['coverImgUrl'],
                      'subtitle': chart['description'],
                      'playCount': chart['playCount'],
                    },
                  },
              ],
            },
          ],
        };
      }
      if (!mounted || generation != _generation) return;
      final feed = HomeFeed.fromSource(response);
      final categories = response['categories'];
      setState(() {
        final seen = _cards.map((card) => card.contentId).toSet();
        _cards.addAll(
          feed.sections
              .expand((section) => section.cards)
              .where(
                (card) => card.contentId != null && seen.add(card.contentId),
              ),
        );
        if (categories is List) {
          final choices = <String, String>{'charts': '排行榜'};
          for (final entry in categories.whereType<Map>()) {
            final id = entry['id'];
            final title = entry['title'];
            if (id is String && title is String) choices[id] = title;
          }
          _categories = [
            for (final entry in choices.entries)
              (id: entry.key, title: entry.value),
          ];
        }
        _cursor = feed.nextCursor == cursor ? null : feed.nextCursor;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  Widget _scrollBody(
    BuildContext context,
    ScrollController controller,
    ValueListenable<double> collapse,
  ) {
    final device = deviceInfoOf(context);
    final top =
        MediaQuery.paddingOf(context).top +
        (device.usesWideLayout ? T.toolbarH : 44);
    final featured = _cards.isNotEmpty && !device.usesWideLayout;
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.depth == 0 &&
            notification.metrics.axis == Axis.vertical &&
            notification.metrics.extentAfter < 350 &&
            _cursor != null &&
            !_failed &&
            !_loading) {
          final generation = _generation;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && generation == _generation) _load();
          });
        }
        return false;
      },
      child: CustomScrollView(
        controller: controller,
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(child: SizedBox(height: top)),
          CupertinoSliverRefreshControl(onRefresh: () => _load(reset: true)),
          if (!device.usesWideLayout)
            SliverToBoxAdapter(
              child: FadingLargeTitle(text: '发现', collapse: collapse),
            ),
          if (_categories.length > 1)
            SliverToBoxAdapter(
              child: FilterChips(
                items: _categories.map((item) => item.title).toList(),
                selected: {
                  _categories.indexWhere((item) => item.id == _category),
                },
                onSelected: (indices) {
                  if (indices.isEmpty) return;
                  final category = _categories[indices.last].id;
                  if (category == _category) return;
                  _category = category;
                  if (controller.hasClients) controller.jumpTo(0);
                  _load(reset: true);
                },
              ),
            ),
          if (featured)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              sliver: SliverToBoxAdapter(
                child: _DiscoverCard(card: _cards.first, featured: true),
              ),
            ),
          if (_cards.length > (featured ? 1 : 0))
            SliverLayoutBuilder(
              builder: (context, constraints) {
                final columns = device.usesWideLayout
                    ? ((constraints.crossAxisExtent - 20) / 176).floor().clamp(
                        2,
                        10,
                      )
                    : 2;
                final width =
                    (constraints.crossAxisExtent - 32 - (columns - 1) * 12) /
                    columns;
                return SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  sliver: SliverGrid.builder(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent: width + 52,
                    ),
                    itemCount: _cards.length - (featured ? 1 : 0),
                    itemBuilder: (_, index) =>
                        _DiscoverCard(card: _cards[index + (featured ? 1 : 0)]),
                  ),
                );
              },
            ),
          if (_loading)
            const SliverToBoxAdapter(
              child: MeiStateView(kind: MeiStateKind.loading),
            )
          else if (_failed)
            SliverToBoxAdapter(
              child: MeiStateView(
                kind: MeiStateKind.error,
                message: '加载失败',
                onRetry: () => _load(reset: _cards.isEmpty),
              ),
            )
          else if (_cards.isEmpty)
            const SliverToBoxAdapter(
              child: MeiStateView(kind: MeiStateKind.empty, message: '暂无发现内容'),
            ),
          SliverToBoxAdapter(
            child: SizedBox(height: bottomChromeReservation(context) + 24),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final device = deviceInfoOf(context);
    return CollapsingGlassPage(
      title: '发现',
      showsLargeTitle: !device.usesWideLayout,
      showBack: false,
      background: ColoredBox(
        color: CupertinoTheme.of(context).brightness == Brightness.dark
            ? T.bgOf(context)
            : const Color(0xFFFFFFFF),
      ),
      appBarActions: [
        GlassPullDownButton(
          icon: const SfIcon(SfSymbols.musicNoteList, size: 18),
          semanticLabel: '选择音源',
          menuWidth: 176,
          items: [
            for (final choice in _sources.entries)
              GlassMenuItem(
                title: choice.value,
                isSelected: choice.key == _source,
                onTap: () => _settings.set('source.browse', choice.key),
              ),
          ],
        ),
        const AccountPill(),
      ],
      bottomBar: buildRootTabBar(
        context,
        index: widget.tabIndex,
        onSelected: widget.onTabSelected,
        accessory: ValueListenableBuilder<Track>(
          valueListenable: currentTrack,
          builder: (_, track, _) => MiniPlayer(
            track: track,
            onTap: widget.onOpenPlayer,
            wide: device.topBarMode,
          ),
        ),
      ),
      bodyBuilder: _scrollBody,
    );
  }
}

class _DiscoverCard extends StatelessWidget {
  const _DiscoverCard({required this.card, this.featured = false});

  final FeedCard card;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    const white = Color(0xFFFFFFFF);
    final count = card.playCount;
    final countLabel = count == null
        ? null
        : switch (count) {
            >= 100000000 => '${(count / 100000000).toStringAsFixed(1)}亿',
            >= 10000 => '${(count / 10000).toStringAsFixed(1)}万',
            _ => count.toString(),
          };
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context)
          .pushNamed(card.contentType ?? 'playlist', arguments: card.contentId),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: featured ? 1.12 : 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(featured ? 22 : 16),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Artwork(
                    palette: const Palette(
                      Color(0xFF5F6882),
                      Color(0xFF8997B6),
                    ),
                    glyph: '',
                    imageUrl: card.artwork,
                  ),
                  if (featured) ...[
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00000000), Color(0xB8000000)],
                          stops: [0.35, 1],
                        ),
                      ),
                    ),
                    const Positioned(
                      top: 18,
                      left: 18,
                      child: SfIcon(
                        SfSymbols.musicNote,
                        size: 38,
                        color: white,
                      ),
                    ),
                    Positioned(
                      bottom: 18,
                      left: 18,
                      right: 18,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            card.subtitle.isEmpty ? '发现' : card.subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xD1FFFFFF),
                              fontSize: 12,
                            ),
                          ),
                          Text(
                            card.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: white,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (countLabel != null)
                            _CountLabel(value: countLabel),
                        ],
                      ),
                    ),
                  ] else if (countLabel != null)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0x6B000000),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          child: _CountLabel(value: countLabel),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (!featured)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Text(
                card.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: T.coverTitleOf(context),
              ),
            ),
        ],
      ),
    );
  }
}

class _CountLabel extends StatelessWidget {
  const _CountLabel({required this.value});
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const SfIcon(SfSymbols.playFill, size: 11, color: Color(0xFFFFFFFF)),
      const SizedBox(width: 3),
      Text(
        value,
        style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 12),
      ),
    ],
  );
}
