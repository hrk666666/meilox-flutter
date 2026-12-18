import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/material.dart' show ReorderableListView;

import '../../../design_system/design_system.dart';
import '../../../domain/models.dart';
import '../../../pages/page_utils.dart';
import '../../../state/playback_state.dart';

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
  _MoreActionSpec('sleep', '定时关闭', 'moon', 3, 2),
  _MoreActionSpec('pip', '悬浮歌词', 'pip', 4, 1),
  _MoreActionSpec('bottom_action', '播放界面底部功能', 'switch.2', 4, 4),
  _MoreActionSpec('song_info', '歌曲信息', 'info.circle', 4, 1),
  _MoreActionSpec('song_wiki', '歌曲百科', 'book.pages', 5, 1),
  _MoreActionSpec('comment', '查看评论', 'bubble.left.and.bubble.right', 7, 1),
];

Future<void> showMoreActionsSheet(BuildContext context, {Track? track}) {
  return GlassModalSheet.show<void>(
    context: context,
    initialState: GlassSheetState.full,
    detents: const {GlassSheetDetent.large},
    horizontalMargin: 8,
    bottomMargin: 8,
    showDragIndicator: false,
    surfaceStyle: GlassSurfaceStyle.glass,
    builder: (ctx) => _MoreActionsSheet(track: track),
  );
}

class _MoreActionsSheet extends StatefulWidget {
  const _MoreActionsSheet({this.track});
  final Track? track;

  @override
  State<_MoreActionsSheet> createState() => _MoreActionsSheetState();
}

class _MoreActionsSheetState extends State<_MoreActionsSheet> {
  _SortOrder _order = _SortOrder.frequency;
  List<_MoreActionSpec>? _draft;
  List<String> _savedIds = const [];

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
    final nav = Navigator.of(context);
    void dismissThen(VoidCallback fn) {
      nav.pop();
      Future<void>.microtask(fn);
    }

    switch (spec.id) {
      case 'add':
        dismissThen(() => nav.pushNamed('source/playlist/picker'));
      case 'share':
        dismissThen(
          () => showInfoDialog(
            context,
            title: '分享',
            message: '已复制「${track.title}」的分享链接',
          ),
        );
      case 'download':
        dismissThen(
          () => showInfoDialog(
            context,
            title: '下载',
            message: '开始下载「${track.title}」',
          ),
        );
      case 'delete':
        dismissThen(
          () => showInfoDialog(
            context,
            title: '删除',
            message: '已从本地缓存移除「${track.title}」的歌词与封面',
          ),
        );
      case 'view_playlist':
        dismissThen(() => showPlayerQueueSheet(context));
      case 'sleep':
        dismissThen(
          () => showInfoDialog(
            context,
            title: '定时关闭',
            message: '关闭定时关闭：关闭后不会自动停止播放',
          ),
        );
      case 'pip':
        dismissThen(
          () =>
              showInfoDialog(context, title: '悬浮歌词', message: '当前平台不支持画中画悬浮歌词'),
        );
      case 'bottom_action':
        dismissThen(() => nav.pushNamed('setting/play'));
      case 'song_info':
        dismissThen(
          () => showInfoDialog(
            context,
            title: '歌曲信息',
            message: '${track.title}\n${track.artist}\n${track.album}',
          ),
        );
      case 'song_wiki':
        dismissThen(() => nav.pushNamed('song_wiki'));
      case 'comment':
        dismissThen(() => nav.pushNamed('comment'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final content = T.contentOf(context);
    final secondary = T.secondaryOf(context);
    final accent = T.accentOf(context);
    final editing = _draft;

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
                  editing != null ? '整理更多操作' : '更多操作',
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
                            _order = _SortOrder.custom;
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
                          semanticLabel: '排序',
                          entries: [
                            MeiMenuEntry(
                              '常用优先',
                              icon: _order == _SortOrder.frequency
                                  ? const SfSymbol('checkmark')
                                  : null,
                              onTap: () =>
                                  setState(() => _order = _SortOrder.frequency),
                            ),
                            MeiMenuEntry(
                              '低风险优先',
                              icon: _order == _SortOrder.risk
                                  ? const SfSymbol('checkmark')
                                  : null,
                              onTap: () =>
                                  setState(() => _order = _SortOrder.risk),
                            ),
                            MeiMenuEntry(
                              '自定义',
                              icon: _order == _SortOrder.custom
                                  ? const SfSymbol('checkmark')
                                  : null,
                              onTap: () =>
                                  setState(() => _order = _SortOrder.custom),
                            ),
                            MeiMenuEntry(
                              '整理更多操作',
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
                          for (final (i, a) in _sorted.indexed) ...[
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
    surfaceStyle: GlassSurfaceStyle.glass,
    builder: (ctx) => _QueueSheet(),
  );
}

class _QueueSheet extends StatefulWidget {
  const _QueueSheet();

  @override
  State<_QueueSheet> createState() => _QueueSheetState();
}

class _QueueSheetState extends State<_QueueSheet> {
  Future<void> _confirmRemove(BuildContext context, int index) async {
    final t = playHistory[index];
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
    if (action == 'remove') {
      setState(() => removeHistoryAt(index));
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final list = playHistory.isEmpty
        ? [currentTrack.value]
        : playHistory.toList();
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
              if (playHistory.isNotEmpty)
                Positioned(
                  left: 8,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(clearHistory),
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
        Expanded(
          child: ReorderableListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: list.length,
            onReorderItem: (oldIndex, newIndex) {
              if (playHistory.isEmpty) return;
              setState(() => reorderHistory(oldIndex, newIndex));
            },
            itemBuilder: (context, i) {
              final t = list[i];
              final selected = t.id == now.id && t.title == now.title;
              final removable = playHistory.isNotEmpty;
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
                        padding: const EdgeInsets.symmetric(horizontal: 6),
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
