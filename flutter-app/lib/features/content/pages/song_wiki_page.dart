part of '../content_pages.dart';

class SongWikiPage extends StatelessWidget {
  const SongWikiPage({super.key});

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '歌曲百科',
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH, 10, T.pageH, 8),
          child: MeiCard(
            padding: const EdgeInsets.all(28),
            radius: 26,
            child: Column(
              children: [
                SfIcon(
                  SfSymbols.book,
                  size: 42,
                  color: T.tertiaryOf(context),
                ),
                const SizedBox(height: 10),
                Text(
                  '暂无百科资料',
                  style: T
                      .songTitleOf(context)
                      .copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  '这首歌暂时没有可用的百科内容。',
                  textAlign: TextAlign.center,
                  style: T.rowSubtitleOf(context),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 8),
          child: MeiButton(
            icon: SfIcon(
              SfSymbols.pencil,
              size: 18,
              color: T.contentOf(context),
            ),
            label: '在网易云音乐中查看',
            onTap: () => showInfoDialog(
              context,
              title: '歌曲百科',
              message: '需要联网打开 music.163.com。',
            ),
          ),
        ),
      ],
    );
  }
}
