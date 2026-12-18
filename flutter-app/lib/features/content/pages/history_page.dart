part of '../content_pages.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '播放历史',
      children: (context, collapse) => [
        if (playHistory.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(T.pageH, 10, T.pageH, 0),
            child: MeiCard(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 52),
              radius: 26,
              child: Column(
                children: [
                  SfIcon(
                    SfSymbols.clock,
                    size: 48,
                    color: T.tertiaryOf(context),
                  ),
                  const SizedBox(height: 12),
                  Text('暂无播放历史', style: T.rowSubtitleOf(context)),
                  const SizedBox(height: 4),
                  Text('播放过的歌曲会显示在这里。', style: T.footerHintOf(context)),
                ],
              ),
            ),
          )
        else
          WeiGroupedTracks(tracks: playHistory),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// comment — 评论
// ---------------------------------------------------------------------------
