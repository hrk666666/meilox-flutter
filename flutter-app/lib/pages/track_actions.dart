import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import '../design_system/design_system.dart';
import '../domain/models.dart';
import '../state/playback_state.dart';
import '../services/download_service.dart';
import '../state/settings_store.dart';
import 'page_utils.dart';

Future<void> shareTrack(BuildContext context, Track track) async {
  final online = track.id > 0 && track.identity.providerId == 'netease';
  final text = online
      ? 'https://music.163.com/song?id=${track.id}'
      : track.title;
  String message;
  try {
    await Clipboard.setData(ClipboardData(text: text));
    message = online ? '已复制「${track.title}」的分享链接' : '已复制歌曲名称';
  } catch (_) {
    message = '无法写入剪贴板';
  }
  if (context.mounted)
    await showInfoDialog(context, title: '分享', message: message);
}

Future<void> downloadTrack(
  BuildContext context,
  Track track, {
  String? quality,
}) async {
  final selected = quality ?? SettingsStore.I.s('download.quality', '极高');
  String message;
  if (track.id <= 0 || track.identity.providerId != 'netease') {
    message = '当前音源不支持下载';
  } else {
    final count = await DownloadService.I.enqueue(
      [track],
      quality: selected,
      playlistTitle: track.album,
    );
    message = count == 0 ? '歌曲已在下载列表中' : '已加入下载队列「${track.title}」（$selected）';
  }
  if (context.mounted)
    await showInfoDialog(context, title: '下载', message: message);
}

/// Menu entries for the shared track menu, mirroring the original
/// `TrackActionMenu` (`GlasmioCascadingMenu`) — next-up, add to queue,
/// favourite, download, comment, wiki, share.
List<MeiMenuEntry> trackMenuEntries(BuildContext context, Track track) {
  final store = SettingsStore.I;
  final favKey = 'favorite.${track.id}.${track.title}';
  final pageContext = context;
  void later(VoidCallback fn) {
    Future<void>.microtask(() {
      if (pageContext.mounted) fn();
    });
  }

  return [
    MeiMenuEntry(
      '下一首播放',
      icon: const SfSymbol('text.line.first.and.arrowtriangle.forward'),
      onTap: () {
        playNext(track);
        later(
          () =>
              showInfoDialog(pageContext, title: '下一首播放', message: '已添加到下一首播放'),
        );
      },
    ),
    MeiMenuEntry(
      '添加到播放队列',
      icon: const SfSymbol('text.badge.plus'),
      onTap: () {
        addToQueue(track);
        later(
          () => showInfoDialog(
            pageContext,
            title: '添加到播放队列',
            message: '已添加到播放队列',
          ),
        );
      },
    ),
    MeiMenuEntry(
      '加入歌单',
      icon: const SfSymbol('plus.circle.fill'),
      onTap: () => later(
        () => Navigator.of(
          pageContext,
        ).pushNamed('source/playlist/picker', arguments: track),
      ),
    ),
    MeiMenuEntry(
      store.b(favKey, false) ? '取消收藏' : '收藏',
      icon: SfSymbol(store.b(favKey, false) ? 'star.slash.fill' : 'star.fill'),
      onTap: () {
        final next = !store.b(favKey, false);
        store.set(favKey, next);
        later(
          () => showInfoDialog(
            pageContext,
            title: next ? '已收藏' : '已取消收藏',
            message: track.title,
          ),
        );
      },
    ),
    MeiMenuEntry(
      '分享',
      icon: const SfSymbol('square.and.arrow.up.fill'),
      onTap: () => later(() => shareTrack(pageContext, track)),
    ),
    MeiMenuEntry(
      '下载',
      icon: SfSymbols.arrowDownCircle,
      submenu: [
        for (final q in const ['标准', '高品质', '极高', '无损'])
          MeiMenuEntry(
            q,
            onTap: () =>
                later(() => downloadTrack(pageContext, track, quality: q)),
          ),
      ],
    ),
    MeiMenuEntry(
      '查看专辑',
      subtitle: track.album.isEmpty ? null : track.album,
      icon: SfSymbols.musicNote,
      onTap: () => later(
        () => track.albumId > 0
            ? Navigator.of(
                pageContext,
              ).pushNamed('album', arguments: track.albumId)
            : showInfoDialog(
                pageContext,
                title: '专辑',
                message: track.album.isEmpty ? '未知专辑' : track.album,
              ),
      ),
    ),
    MeiMenuEntry(
      '查看歌手',
      icon: const SfSymbol('microphone.dynamic.on.stand'),
      onTap: () => later(
        () => track.artistId > 0
            ? Navigator.of(
                pageContext,
              ).pushNamed('artist', arguments: track.artistId)
            : showInfoDialog(pageContext, title: '歌手', message: track.artist),
      ),
    ),
  ];
}

/// An anchored "more" button (ellipsis) that opens the track menu in place as
/// a small liquid-glass pop-up (`GlassMenu`), not a centred dialog.
class TrackMenuButton extends StatelessWidget {
  const TrackMenuButton({
    super.key,
    required this.track,
    this.color,
    this.size = 20,
    this.triggerKey,
  });

  final Track track;
  final Color? color;
  final double size;
  final Key? triggerKey;

  @override
  Widget build(BuildContext context) {
    return MeiMenuButton(
      alignment: GlassMenuAlignment.bottomRight,
      semanticLabel: '更多操作',
      triggerBuilder: (context, open) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: open,
        child: SizedBox(
          key: triggerKey,
          width: 44,
          height: 44,
          child: Center(
            child: SfIcon(
              SfSymbols.ellipsis,
              size: size,
              color: color ?? T.secondaryOf(context),
            ),
          ),
        ),
      ),
      entries: trackMenuEntries(context, track),
    );
  }
}

/// Opens the track menu anchored to the widget that owns [context]
/// (long-press fallback). Uses the official `showGlassContextMenu` over the
/// nearest render box when no explicit [anchorRect] is given.
Future<void> showTrackActions(
  BuildContext context,
  Track track, {
  Rect? anchorRect,
  VoidCallback? onRemove,
  String? removeLabel,
}) async {
  final entries = trackMenuEntries(context, track);
  if (onRemove != null) {
    entries.add(
      MeiMenuEntry(
        removeLabel ?? '移除',
        icon: SfSymbols.trash,
        destructive: true,
        onTap: onRemove,
      ),
    );
  }
  Rect rect = anchorRect ?? Rect.zero;
  if (rect == Rect.zero) {
    final box = context.findRenderObject();
    if (box is RenderBox && box.hasSize) {
      final origin = box.localToGlobal(Offset.zero);
      rect = origin & box.size;
    }
  }
  if (rect == Rect.zero) return;
  await showGlassContextMenu<void>(
    context: context,
    targetRect: rect,
    menuWidth: 238,
    borderRadius: 32,
    rowBorderRadius: 24,
    actions: [
      for (final e in entries)
        GlassContextMenuAction(
          onPressed: e.onTap,
          isDestructive: e.destructive,
          icon: e.icon == null
              ? null
              : SfIcon(e.icon!, size: 18, color: T.contentOf(context)),
          child: Text(
            e.label,
            style: TextStyle(fontFamily: T.font, fontSize: 17),
          ),
        ),
    ],
  );
}
