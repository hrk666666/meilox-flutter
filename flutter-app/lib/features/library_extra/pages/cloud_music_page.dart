part of '../library_extra_pages.dart';

class CloudMusicPage extends StatelessWidget {
  const CloudMusicPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) => GlassListPage(
        title: '云盘',
        actions: [
          MeiIconAction(
            icon: SfIcon(SfSymbols.arrowUpCircleFill,
                size: 18, color: T.contentOf(context)),
            label: '上传',
            onTap: () => showInfoDialog(context,
                title: '上传', message: '请先登录网易云音乐账号后上传音乐文件。'),
          ),
          const SizedBox(width: 8),
          MeiIconAction(
            icon: SfIcon(SfSymbols.arrowClockwise,
                size: 18, color: T.contentOf(context)),
            label: '刷新',
            onTap: () => showInfoDialog(context, title: '刷新', message: '已是最新数据'),
          ),
        ],
        children: (context, collapse) => [
          Padding(
            padding: const EdgeInsets.fromLTRB(T.pageH + 4, 4, T.pageH + 4, 6),
            child: Text('已使用 0 B，共 0 B', style: T.rowSubtitleOf(context)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 8),
            child: MeiCard(
              padding: const EdgeInsets.symmetric(vertical: 52),
              child: Column(
                children: [
                  SfIcon(SfSymbols.icloud, size: 46, color: T.tertiaryOf(context)),
                  const SizedBox(height: 12),
                  Text('云盘里还没有歌曲', style: T.rowSubtitleOf(context)),
                  const SizedBox(height: 12),
                  MeiButton(
                    icon: SfIcon(SfSymbols.personFill,
                        size: 18, color: T.contentOf(context)),
                    label: '登录',
                    onTap: () => go(context, 'account/login'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
