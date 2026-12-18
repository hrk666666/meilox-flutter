part of '../account_pages.dart';

class AccountListeningRankPage extends StatefulWidget {
  const AccountListeningRankPage({super.key});

  @override
  State<AccountListeningRankPage> createState() => _AccountListeningRankPageState();
}

class _AccountListeningRankPageState extends State<AccountListeningRankPage> {
  int _period = 0;

  @override
  Widget build(BuildContext context) {
    final weekly = _period == 0;
    return GlassListPage(
      title: '听歌排行',
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH + 4, 6, T.pageH + 4, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('累计听歌', style: T.rowSubtitleOf(context)),
              const SizedBox(height: 2),
              Text(_loggedIn ? '— 首' : '暂无数据',
                  style: T.sectionOf(context).copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('此网易云账号的全部听歌记录', style: T.footerHintOf(context)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH, 10, T.pageH, 4),
          child: GlassSegmentedControl(
            segments: const [
              GlassSegment(label: '最近一周'),
              GlassSegment(label: '所有时间'),
            ],
            selectedIndex: _period,
            onSegmentSelected: (i) => setState(() => _period = i),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH + 4, 10, T.pageH + 4, 0),
          child: Text(
            weekly ? '最近一周内，你对每首歌的播放次数' : '你对每首歌的累计播放次数',
            style: T.footerHintOf(context),
          ),
        ),
        MeiGroup(
          children: const [
            MeiRow(
              title: '暂无听歌记录',
              showDisclosure: false,
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// account/listening_stats — 听歌足迹
// ---------------------------------------------------------------------------
