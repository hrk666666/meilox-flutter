part of '../account_pages.dart';

class AccountListeningStatsPage extends StatefulWidget {
  const AccountListeningStatsPage({super.key});

  @override
  State<AccountListeningStatsPage> createState() => _AccountListeningStatsPageState();
}

class _AccountListeningStatsPageState extends State<AccountListeningStatsPage> {
  int _period = 0; // week / month / year
  int _offset = 0;

  String _weekLabel(int offset) {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1))
        .add(Duration(days: offset * 7));
    final sunday = monday.add(const Duration(days: 6));
    return '${monday.year}年${monday.month}月${monday.day}日 – ${sunday.year}年${sunday.month}月${sunday.day}日';
  }

  String _monthLabel(int offset) {
    final now = DateTime.now();
    final d = DateTime(now.year, now.month + offset);
    return '${d.year}年${d.month}月';
  }

  @override
  Widget build(BuildContext context) {
    const labels = ['周', '月', '年'];
    return GlassListPage(
      title: '听歌足迹',
      actions: [
        MeiIconAction(
          icon: SfIcon(SfSymbols.infoCircle, size: 18, color: T.contentOf(context)),
          label: '',
          onTap: () => showInfoDialog(
            context,
            title: '关于听歌足迹',
            message: '收听时长同步自你的网易云音乐账号。周、月报告可能稍有延迟；年度足迹将在网易云生成报告后显示。',
            confirm: '完成',
          ),
        ),
        MeiIconAction(
          icon: SfIcon(SfSymbols.arrowClockwise,
              size: 18, color: T.contentOf(context)),
          label: '刷新',
          onTap: () => setState(() {}),
        ),
      ],
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH, 10, T.pageH, 4),
          child: GlassSegmentedControl(
            segments: const [
              GlassSegment(label: '周'),
              GlassSegment(label: '月'),
              GlassSegment(label: '年'),
            ],
            selectedIndex: _period,
            onSegmentSelected: (i) => setState(() {
              _period = i;
              _offset = 0;
            }),
          ),
        ),
        if (_period != 2)
          Padding(
            padding: const EdgeInsets.fromLTRB(T.pageH, 8, T.pageH, 4),
            child: Row(
              children: [
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(36, 36),
                  onPressed: () => setState(() => _offset--),
                  child: SfIcon(SfSymbols.chevronLeft, color: T.contentOf(context)),
                ),
                Expanded(
                  child: Text(
                    _period == 0 ? _weekLabel(_offset) : _monthLabel(_offset),
                    textAlign: TextAlign.center,
                    style: T.bodyOf(context).copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(36, 36),
                  onPressed: () => setState(() => _offset++),
                  child: SfIcon(SfSymbols.chevronRight, color: T.contentOf(context)),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 8),
          child: MeiCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_period == 2) ...[
                  Text('年度足迹还未生成', style: T.sectionOf(context)),
                  const SizedBox(height: 6),
                  Text('网易云生成年度报告后，你可以在这里查看。',
                      style: T.rowSubtitleOf(context)),
                ] else ...[
                  Text('收听时长', style: T.rowSubtitleOf(context)),
                  const SizedBox(height: 2),
                  Text('—', style: T.sectionOf(context).copyWith(fontSize: 32)),
                  const SizedBox(height: 8),
                  Text('这段时间还没有听歌记录', style: T.rowSubtitleOf(context)),
                ],
                const SizedBox(height: 14),
                Text('让喜欢的音乐，留下新的足迹。', style: T.footerHintOf(context)),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH + 14, 4, T.pageH, 8),
          child: Text('同步自网易云音乐', style: T.footerHintOf(context)),
        ),
      ],
    );
  }
}
