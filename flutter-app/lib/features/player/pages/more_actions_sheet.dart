import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart' show ReorderableListView;

import '../../../api/netease_client.dart';
import '../../../design_system/design_system.dart';
import '../../../domain/models.dart';
import '../../../pages/page_utils.dart';
import '../../../state/playback_state.dart';
import '../../../state/settings_store.dart';
import '../../../pages/track_actions.dart' show shareTrack, downloadTrack;
import 'sleep_timer_sheet.dart';

/// Port of MeiloX `MoreActionsSheet` (`ui/component/player/component/sheet/
/// MoreActionsSheet.kt`): a full-height glass sheet titled "更多操作". The
/// toolbar action opens a small in-place `GlasmioMenu` (sort order), and the
/// body is one grouped list of `MoreAction` rows ordered by frequency
/// (default), risk or a saved custom order.
enum _SortOrder { frequency, risk, custom }

class _MoreActionSpec {
  const _MoreActionSpec(
    this.id,
    this.label,
    this.systemName,
    this.frequency,
    this.risk,
  );
  final String id;
  final String label;
  final String systemName;
  final int frequency;
  final int risk;
}

const List<_MoreActionSpec> _allActions = [
  _MoreActionSpec('add', '添加到歌单', 'text.badge.plus', 8, 2),
  _MoreActionSpec('share', '分享', 'square.and.arrow.up', 5, 3),
  _MoreActionSpec('download', '下载', 'arrow.down.circle', 6, 4),
  _MoreActionSpec('delete', '删除', 'trash', 1, 9),
  _MoreActionSpec('view_playlist', '查看播放队列', 'list.bullet', 7, 1),
  _MoreActionSpec('sleep', '睡眠定时', 'moon', 3, 2),
  _MoreActionSpec('pip', '悬浮窗歌词', 'pip', 4, 1),
  _MoreActionSpec('bottom_action', '播放界面底部标签', 'switch.2', 4, 4),
  _MoreActionSpec('song_info', '歌曲信息', 'info.circle', 4, 1),
  _MoreActionSpec('song_wiki', '歌曲百科', 'book.pages', 5, 1),
  _MoreActionSpec('comment', '查看评论', 'bubble.left.and.bubble.right', 7, 1),
];

Future<void> showMoreActionsSheet(BuildContext context, {Track? track}) {
  return GlassModalSheet.show<void>(
    context: context,
    initialState: GlassSheetState.full,
    detents: const {GlassSheetDetent.medium, GlassSheetDetent.large},
    horizontalMargin: 8,
    bottomMargin: 8,
    showDragIndicator: false,
    surfaceStyle: GlassSurfaceStyle.solid,
    builder: (ctx) => _MoreActionsSheet(host: context, track: track),
  );
}

class _MoreActionsSheet extends StatefulWidget {
  const _MoreActionsSheet({required this.host, this.track});
  final BuildContext host;
  final Track? track;

  @override
  State<_MoreActionsSheet> createState() => _MoreActionsSheetState();
}

class _MoreActionsSheetState extends State<_MoreActionsSheet> {
  _SortOrder _order = _SortOrder.frequency;
  List<_MoreActionSpec>? _draft;
  List<String> _savedIds = const [];

  @override
  void initState() {
    super.initState();
    final store = SettingsStore.I;
    _savedIds = store.s('player.moreActions', '').split(',');
    final mode = store.s('player.moreSort', '');
    _order =
        _SortOrder.values.where((e) => e.name == mode).firstOrNull ??
        _SortOrder.frequency;
  }

  void _select(_SortOrder order) {
    setState(() => _order = order);
    SettingsStore.I.set('player.moreSort', order.name);
  }

  List<_MoreActionSpec> get _sorted {
    switch (_order) {
      case _SortOrder.frequency:
        final indexed = _allActions.indexed.toList()
          ..sort((a, b) {
            final c = b.$2.frequency.compareTo(a.$2.frequency);
            return c != 0 ? c : a.$1.compareTo(b.$1);
          });
        return [for (final e in indexed) e.$2];
      case _SortOrder.risk:
        final indexed = _allActions.indexed.toList()
          ..sort((a, b) {
            final c = a.$2.risk.compareTo(b.$2.risk);
            return c != 0 ? c : a.$1.compareTo(b.$1);
          });
        return [for (final e in indexed) e.$2];
      case _SortOrder.custom:
        final known = <_MoreActionSpec>[];
        for (final id in _savedIds) {
          final spec = _allActions.where((e) => e.id == id).firstOrNull;
          if (spec != null && !known.contains(spec)) known.add(spec);
        }
        known.addAll(_allActions.where((e) => !known.contains(e)));
        return known;
    }
  }

  void _runAction(_MoreActionSpec spec) {
    final track = widget.track ?? currentTrack.value;
    final host = widget.host;
    final nav = Navigator.of(host);
    void dismissThen(VoidCallback fn) {
      final route = ModalRoute.of(context);
      Navigator.of(context).pop();
      Future<void> followUp() async {
        if (route != null && host.mounted && route != ModalRoute.of(host)) {
          await route.completed;
        }
        if (host.mounted) fn();
      }

      followUp();
    }

    switch (spec.id) {
      case 'add':
        dismissThen(
          () => nav.pushNamed('source/playlist/picker', arguments: track),
        );
      case 'share':
        dismissThen(() => shareTrack(host, track));
      case 'download':
        dismissThen(() => downloadTrack(host, track));
      case 'delete':
        dismissThen(() async {
          String message;
          try {
            final removed = await NeteaseClient.removeLyricCache(track.id);
            message = removed ? '已移除「${track.title}」的本地歌词缓存' : '没有可移除的本地歌词缓存';
          } catch (_) {
            message = '未能移除本地歌词缓存';
          }
          if (host.mounted) {
            await showInfoDialog(host, title: '删除', message: message);
          }
        });
      case 'view_playlist':
        dismissThen(() => showPlayerQueueSheet(host));
      case 'sleep':
        dismissThen(() => showSleepTimerSheet(host));
      case 'pip':
        dismissThen(
          () =>
              showInfoDialog(host, title: '悬浮窗歌词', message: '当前平台不支持画中画悬浮窗歌词'),
        );
      case 'bottom_action':
        dismissThen(() => nav.pushNamed('setting/play'));
      case 'song_info':
        dismissThen(
          () => showInfoDialog(
            host,
            title: '歌曲信息',
            message: '${track.title}\n${track.artist}\n${track.album}',
          ),
        );
      case 'song_wiki':
        dismissThen(() => nav.pushNamed('song_wiki', arguments: track.id));
      case 'comment':
        dismissThen(
          () => nav.pushNamed(
            'comment',
            arguments: (type: 'track', id: track.id),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final content = T.contentOf(context);
    final secondary = T.secondaryOf(context);
    final accent = T.accentOf(context);
    final editing = _draft;
    final track = widget.track ?? currentTrack.value;
    final online = track.id > 0 && track.identity.providerId == 'netease';
    final actions = _sorted.where(
      (action) =>
          online ||
          !const {
            'add',
            'share',
            'download',
            'song_wiki',
            'comment',
            'delete',
          }.contains(action.id),
    );

    return Column(
      children: [
        SizedBox(height: top + 8),
        SizedBox(
          height: 44,
          child: Row(
            children: [
              SizedBox(
                width: 56,
                child: editing == null
                    ? null
                    : Align(
                        alignment: Alignment.center,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _draft = null),
                          child: const SizedBox(
                            width: 32,
                            height: 32,
                            child: Center(
                              child: SfIcon(SfSymbols.xmark, size: 18),
                            ),
                          ),
                        ),
                      ),
              ),
              Expanded(
                child: Text(
                  editing != null ? '编辑顺序' : '更多操作',
                  textAlign: TextAlign.center,
                  style: T
                      .bodyOf(context)
                      .copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              SizedBox(
                width: 56,
                child: editing != null
                    ? Align(
                        alignment: Alignment.center,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() {
                            _savedIds = _draft!.map((e) => e.id).toList();
                            SettingsStore.I.set(
                              'player.moreActions',
                              _savedIds.join(','),
                            );
                            _order = _SortOrder.custom;
                            SettingsStore.I.set('player.moreSort', _order.name);
                            _draft = null;
                          }),
                          child: Text(
                            '完成',
                            style: T
                                .bodyOf(context)
                                .copyWith(
                                  color: accent,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                      )
                    : Align(
                        alignment: Alignment.center,
                        child: MeiMenuButton(
                          alignment: GlassMenuAlignment.bottomRight,
                          semanticLabel: '操作排序',
                          entries: [
                            MeiMenuEntry(
                              '使用频率',
                              icon: _order == _SortOrder.frequency
                                  ? const SfSymbol('checkmark')
                                  : null,
                              onTap: () => _select(_SortOrder.frequency),
                            ),
                            MeiMenuEntry(
                              '误触风险',
                              icon: _order == _SortOrder.risk
                                  ? const SfSymbol('checkmark')
                                  : null,
                              onTap: () => _select(_SortOrder.risk),
                            ),
                            MeiMenuEntry(
                              '自定义顺序',
                              icon: _order == _SortOrder.custom
                                  ? const SfSymbol('checkmark')
                                  : null,
                              onTap: () => _select(_SortOrder.custom),
                            ),
                            MeiMenuEntry(
                              '编辑顺序',
                              icon: const SfSymbol('line.3.horizontal'),
                              onTap: () => setState(() => _draft = _sorted),
                            ),
                          ],
                          triggerBuilder: (c, open) => GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: open,
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: Center(
                                child: SfIcon(
                                  const SfSymbol('arrow.up.arrow.down'),
                                  size: 22,
                                  color: content,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: editing != null
              ? ReorderableListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: editing.length,
                  buildDefaultDragHandles: false,
                  onReorderItem: (oldIndex, newIndex) {
                    setState(() {
                      final item = _draft!.removeAt(oldIndex);
                      _draft!.insert(newIndex, item);
                    });
                  },
                  itemBuilder: (context, i) {
                    final a = editing[i];
                    return Padding(
                      key: ValueKey('reorder_${a.id}'),
                      padding: const EdgeInsets.only(bottom: 8),
                      child: GlassContainer(
                        shape: const LiquidRoundedSuperellipse(
                          borderRadius: 18,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            SfIcon(
                              SfSymbol(a.systemName),
                              size: 22,
                              color: accent,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                a.label,
                                style: T
                                    .bodyOf(context)
                                    .copyWith(color: content),
                              ),
                            ),
                            ReorderableDragStartListener(
                              index: i,
                              child: SfIcon(
                                const SfSymbol('line.3.horizontal'),
                                size: 20,
                                color: secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    GlassContainer(
                      shape: const LiquidRoundedSuperellipse(borderRadius: 26),
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (final (i, a) in actions.indexed) ...[
                            if (i > 0)
                              const GlassDivider(indent: 50, endIndent: 0),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _runAction(a),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 13,
                                ),
                                child: Row(
                                  children: [
                                    SfIcon(
                                      SfSymbol(a.systemName),
                                      size: 22,
                                      color: accent,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        a.label,
                                        style: T
                                            .bodyOf(context)
                                            .copyWith(color: content),
                                      ),
                                    ),
                                    if (a.id == 'sleep')
                                      ListenableBuilder(
                                        listenable: sleepTimer,
                                        builder: (_, child) =>
                                            sleepTimer.option == null
                                            ? const SizedBox.shrink()
                                            : Padding(
                                                padding: const EdgeInsets.only(
                                                  right: 8,
                                                ),
                                                child: Text(
                                                  sleepTimer.label,
                                                  style: T.rowSubtitleOf(
                                                    context,
                                                  ),
                                                ),
                                              ),
                                      ),
                                    SfIcon(
                                      const SfSymbol('chevron.forward'),
                                      size: 14,
                                      color: T.tertiaryOf(context),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Port of upstream `PlayerQueuePage` entry: a full-height glass sheet that
/// lists the current play queue with cover + title + artist and plays the
/// tapped entry.
Future<void> showPlayerQueueSheet(BuildContext context) {
  return GlassModalSheet.show<void>(
    context: context,
    initialState: GlassSheetState.full,
    detents: const {GlassSheetDetent.large},
    horizontalMargin: 8,
    bottomMargin: 8,
    showDragIndicator: false,
    surfaceStyle: GlassSurfaceStyle.solid,
    builder: (ctx) => _QueueSheet(),
  );
}

class _QueueSheet extends StatefulWidget {
  const _QueueSheet();

  @override
  State<_QueueSheet> createState() => _QueueSheetState();
}

class _QueueSheetState extends State<_QueueSheet> {
  late int _tab = playNextQueue.isNotEmpty
      ? 0
      : playbackQueue.isNotEmpty
      ? 1
      : 2;
  List<Track> get _items => [playNextQueue, playbackQueue, playHistory][_tab];

  @override
  void initState() {
    super.initState();
    currentTrack.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    currentTrack.removeListener(_refresh);
    super.dispose();
  }

  Future<void> _confirmRemove(BuildContext context, int index) async {
    final items = _items;
    final t = items[index];
    final action = await showCupertinoModalPopup<String>(
      context: context,
      builder: (ctx) => CupertinoActionSheet(
        title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(ctx).pop('remove'),
            child: const Text('从队列移除'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('取消'),
        ),
      ),
    );
    if (mounted && action == 'remove') {
      final currentIndex = index < items.length && identical(items[index], t)
          ? index
          : items.indexOf(t);
      if (currentIndex >= 0) {
        setState(() {
          items.removeAt(currentIndex);
          persistQueueSnapshot();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final list = _items.toList();
    final now = currentTrack.value;
    final content = T.contentOf(context);
    final secondary = T.secondaryOf(context);
    return Column(
      children: [
        SizedBox(height: top + 8),
        SizedBox(
          height: 44,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                '播放队列',
                style: T.bodyOf(context).copyWith(fontWeight: FontWeight.w600),
              ),
              if (list.isNotEmpty)
                Positioned(
                  left: 8,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() {
                      _items.clear();
                      persistQueueSnapshot();
                    }),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Center(
                        child: SfIcon(
                          SfSymbols.trash,
                          size: 18,
                          color: content,
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                right: 8,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).pop(),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Center(
                      child: SfIcon(SfSymbols.xmark, size: 18, color: content),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: GlassSegmentedControl(
            segments: const [
              GlassSegment(label: '下一首'),
              GlassSegment(label: '待播放'),
              GlassSegment(label: '播放历史'),
            ],
            selectedIndex: _tab,
            onSegmentSelected: (i) => setState(() => _tab = i),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const Center(child: Text('暂无歌曲'))
              : ReorderableListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: list.length,
                  onReorderItem: (oldIndex, newIndex) {
                    if (oldIndex >= _items.length || newIndex >= _items.length) {
                      return;
                    }
                    setState(() {
                      final item = _items.removeAt(oldIndex);
                      _items.insert(newIndex, item);
                      persistQueueSnapshot();
                    });
                  },
                  itemBuilder: (context, i) {
                    final t = list[i];
                    final selected = t.id == now.id && t.title == now.title;
                    final removable = list.isNotEmpty;
                    return Padding(
                      key: ValueKey('queue_${t.identity.opaqueId}_$i'),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 44,
                            height: 44,
                            child: Artwork(
                              palette: t.palette,
                              glyph: t.glyph,
                              radius: 8,
                              imageUrl: t.artworkUrl,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                if (_tab != 2) {
                                  _items.removeAt(i);
                                  persistQueueSnapshot();
                                }
                                playTrack(t, autoplay: true);
                                Navigator.of(context).pop();
                              },
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: T
                                        .bodyOf(context)
                                        .copyWith(
                                          fontSize: 15,
                                          color: selected
                                              ? T.accentOf(context)
                                              : content,
                                          fontWeight: selected
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                        ),
                                  ),
                                  Text(
                                    t.artist,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: T
                                        .rowSubtitleOf(context)
                                        .copyWith(color: secondary),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (selected)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              child: SfIcon(
                                const SfSymbol('waveform'),
                                size: 18,
                                color: T.accentOf(context),
                              ),
                            ),
                          if (removable)
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _confirmRemove(context, i),
                              child: SizedBox(
                                width: 36,
                                height: 44,
                                child: Center(
                                  child: SfIcon(
                                    SfSymbols.ellipsis,
                                    size: 18,
                                    color: secondary,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
