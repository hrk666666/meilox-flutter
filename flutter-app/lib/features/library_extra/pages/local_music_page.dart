part of '../library_extra_pages.dart';

class LocalMusicPage extends StatelessWidget {
  const LocalMusicPage({super.key});

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '本地音乐',
      actions: [
        MeiIconAction(
          icon: SfIcon(SfSymbols.magnifyingglass, size: 18, color: T.contentOf(context)),
          label: '扫描',
          onTap: () => showInfoDialog(
            context,
            title: '扫描本地音乐',
            message: '允许访问音频后即可扫描本地歌曲。\n查找设备中的音频文件',
          ),
        ),
      ],
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 8),
          child: MeiCard(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 44),
            child: Column(
              children: [
                SfIcon(SfSymbols.musicNote,
                    size: 44, color: T.tertiaryOf(context)),
                const SizedBox(height: 12),
                Text('还没有本地歌曲', style: T.songTitleOf(context).copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text('扫描设备音乐，或下载歌曲后离线聆听。',
                    textAlign: TextAlign.center, style: T.rowSubtitleOf(context)),
                const SizedBox(height: 14),
                MeiButton(
                  icon: SfIcon(SfSymbols.folder,
                      size: 18, color: T.contentOf(context)),
                  label: '扫描本地音乐',
                  onTap: () => showInfoDialog(
                    context,
                    title: '扫描本地音乐',
                    message: '允许访问音频后即可扫描本地歌曲。',
                  ),
                ),
              ],
            ),
          ),
        ),
        MeiGroup(
          title: '媒体库',
          children: [
            MeiRow(
              title: '全部歌曲',
              icon: SfSymbols.musicNoteList,
              onTap: () => go(context, 'local_songs'),
            ),
            MeiRow(
              title: '下载管理',
              icon: SfSymbols.arrowDownCircleFill,
              onTap: () => go(context, 'download_manage'),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// local_songs — 本地歌曲
// ---------------------------------------------------------------------------
