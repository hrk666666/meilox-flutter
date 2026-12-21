import 'package:cupertino_ui/cupertino_ui.dart';

import '../../api/bundled_netease_source.dart';
import '../../api/music_repository.dart';
import '../../api/plugin_backed_repository.dart';
import '../../design_system/design_system.dart';
import '../../domain/models.dart';
import '../../state/playback_state.dart';
import '../../state/settings_store.dart';
import 'model/feed_section.dart';
import 'sections/section_builder.dart';
import 'widgets/home_greeting.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.tabIndex,
    required this.onTabSelected,
    required this.onOpenPlayer,
    this.loadFeed,
  });

  final int tabIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onOpenPlayer;
  final Future<HomeFeed> Function(String? cursor, bool refresh)? loadFeed;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _repo = MusicRepository();
  final _sections = <FeedSection>[];
  String? _cursor;
  String _source = '';
  String _cookie = '';
  int _request = 0;
  int _action = 0;
  bool _loading = false;
  bool _failed = false;
  bool _actionLoading = false;

  SettingsStore get _settings => SettingsStore.I;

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

  Map<String, String> get _sources => {
    if (_settings.b('source.local.enabled', true)) 'local': '本地音乐',
    if (_settings.b('source.netease.enabled', true)) 'netease': '网易云音乐',
  };

  void _sourceChanged() {
    final choices = _sources;
    final preferred = _settings.s('source.browse', 'netease');
    final selected = choices.containsKey(preferred)
        ? preferred
        : choices.keys.firstOrNull ?? 'none';
    final cookie = _settings.s('account.cookie', '');
    if (selected == _source && cookie == _cookie) return;
    _source = selected;
    _cookie = cookie;
    ++_action;
    _actionLoading = false;
    _load(reset: true);
  }

  Future<HomeFeed> _loadSource(String? cursor, bool refresh) async {
    if (_source != 'netease') return const HomeFeed([]);
    final loader = widget.loadFeed;
    if (loader != null) return loader(cursor, refresh);
    try {
      return HomeFeed.fromSource(
        await BundledNeteaseSource.invoke('feed.home', {
          'cursor': ?cursor,
          if (refresh) 'refresh': true,
        }),
      );
    } catch (_) {
      if (cursor != null || _cookie.isNotEmpty) rethrow;
      // Anonymous browsing remains available when the personalized feed fails.
      final state = await _repo.playlists();
      if (state is LoadError<List<Playlist>>) throw StateError(state.message);
      if (state is! LoadData<List<Playlist>>) return const HomeFeed([]);
      return HomeFeed([
        FeedSection(
          id: 'recommend',
          title: '推荐歌单',
          cards: [
            for (final playlist in state.value)
              if (playlist.id > 0)
                FeedCard(
                  title: playlist.title,
                  artwork: playlist.coverUrl,
                  target: {
                    'kind': 'content',
                    'contentRef': {
                      'type': 'playlist',
                      'contentId': playlist.id,
                    },
                  },
                ),
          ],
        ),
      ]);
    }
  }

  Future<void> _load({bool reset = false, bool refresh = false}) async {
    if (!reset && (_loading || _cursor == null)) return;
    final request = ++_request;
    final cursor = reset ? null : _cursor;
    setState(() {
      _loading = true;
      _failed = false;
      if (reset && !refresh) {
        _sections.clear();
        _cursor = null;
      }
    });
    try {
      final feed = await _loadSource(cursor, refresh);
      if (!mounted || request != _request) return;
      setState(() {
        if (reset) _sections.clear();
        final known = _sections.map((section) => section.id).toSet();
        _sections.addAll(
          feed.sections.where((section) => known.add(section.id)),
        );
        _cursor = feed.nextCursor == cursor ? null : feed.nextCursor;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  void _play(List<Track> tracks, Track selected) {
    playbackQueue
      ..clear()
      ..addAll(tracks);
    playNextQueue.clear();
    playTrack(selected, autoplay: true);
  }

  Future<void> _openCard(FeedCard card, List<Track> tracks) async {
    final target = card.target;
    final kind = target['kind'];
    if (kind == 'route' && target['route'] == 'everyday') {
      Navigator.of(context).pushNamed('everyday');
      return;
    }

    final ref = target['contentRef'];
    final id = ref is Map ? int.tryParse(ref['contentId'].toString()) : null;
    final type = ref is Map ? ref['type'] : null;
    if (kind == 'content' &&
        id != null &&
        const {'album', 'artist', 'playlist'}.contains(type)) {
      Navigator.of(context).pushNamed(type as String, arguments: id);
      return;
    }
    if (kind == 'content' && id != null && type == 'track') {
      final track = tracks.where((track) => track.id == id).firstOrNull;
      if (track != null) {
        _play(tracks, track);
        return;
      }
    }

    final action = ++_action;
    setState(() => _actionLoading = true);
    try {
      final retrieved = switch (kind) {
        'queue' => tracksFromPluginResult(
          await BundledNeteaseSource.feature(
            'discovery',
            'homePlayback',
            Map<String, dynamic>.from(target['parameters'] as Map),
          ),
        ),
        'radio' => tracksFromPluginResult(
          await BundledNeteaseSource.feature('discovery', 'personalRadio', {
            'similar': target['similar'] == true,
            'seedTrackIds': target['seedIds'],
            'recentTrackIds': playHistory
                .take(50)
                .map((track) => track.id)
                .where((id) => id > 0)
                .toList(),
          }),
        ),
        'content' when type == 'track' && id != null =>
          await _repo.client.songDetail([id]),
        _ => <Track>[],
      };
      if (!mounted || action != _action) return;
      if (retrieved.isEmpty) throw StateError('没有可播放的歌曲');
      _play(retrieved, retrieved.first);
    } catch (_) {
      if (!mounted || action != _action) return;
      GlassToast.show(context, message: '加载失败');
    } finally {
      if (mounted && action == _action) setState(() => _actionLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final device = deviceInfoOf(context);
    final showsLargeTitle = !device.usesWideLayout;
    final choices = _sources;
    return CollapsingGlassPage(
      title: '首页',
      showsLargeTitle: showsLargeTitle,
      showBack: false,
      background: ColoredBox(
        color: CupertinoTheme.of(context).brightness == Brightness.dark
            ? T.bgOf(context)
            : const Color(0xFFFFFFFF),
      ),
      appBarActions: [
        if (choices.isNotEmpty)
          GlassPullDownButton(
            icon: const SfIcon(SfSymbols.musicNoteList, size: 18),
            semanticLabel: '选择音源',
            menuWidth: 176,
            items: [
              for (final choice in choices.entries)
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
      bodyBuilder: (context, controller, collapse) {
        final top =
            MediaQuery.paddingOf(context).top +
            (showsLargeTitle ? 44 : T.toolbarH);
        return NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification.depth == 0 &&
                notification.metrics.axis == Axis.vertical &&
                notification.metrics.extentAfter < 400 &&
                _cursor != null &&
                !_loading &&
                !_failed) {
              final request = _request;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && _request == request) _load();
              });
            }
            return false;
          },
          child: CustomScrollView(
            key: ValueKey(_source),
            controller: controller,
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(child: SizedBox(height: top)),
              CupertinoSliverRefreshControl(
                onRefresh: () => _load(reset: true, refresh: true),
              ),
              if (showsLargeTitle)
                SliverToBoxAdapter(
                  child: FadingLargeTitle(text: '首页', collapse: collapse),
                ),
              SliverList.builder(
                itemCount: _sections.length,
                itemBuilder: (context, index) {
                  final section = _sections[index];
                  return HomeFeedSection(
                    key: ValueKey(section.id),
                    section: section,
                    title: index == 0 && section.hero
                        ? HomeGreeting.greetingFor(DateTime.now().hour)
                        : section.title,
                    onCard: (card) => _openCard(card, section.tracks),
                    onPlay: (track) => _play(section.tracks, track),
                  );
                },
              ),
              if (_loading || _actionLoading)
                const SliverToBoxAdapter(
                  child: MeiStateView(kind: MeiStateKind.loading),
                )
              else if (_failed)
                SliverToBoxAdapter(
                  child: MeiStateView(
                    kind: MeiStateKind.error,
                    message: '加载失败',
                    onRetry: () =>
                        _load(reset: _cursor == null || _sections.isEmpty),
                  ),
                )
              else if (_sections.isEmpty)
                SliverToBoxAdapter(
                  child: MeiStateView(
                    kind: MeiStateKind.empty,
                    message: _source == 'none' ? '请启用音源' : '暂无推荐内容',
                  ),
                ),
              SliverToBoxAdapter(
                child: SizedBox(height: bottomChromeReservation(context) + 24),
              ),
            ],
          ),
        );
      },
    );
  }
}
