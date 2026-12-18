part of '../account_pages.dart';

class AccountConnectionsPage extends StatefulWidget {
  const AccountConnectionsPage({super.key});

  @override
  State<AccountConnectionsPage> createState() => _AccountConnectionsPageState();
}

class _AccountConnectionsPageState extends State<AccountConnectionsPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: _tab == 0 ? '关注' : '粉丝',
      actions: [
        MeiIconAction(
          icon: SfIcon(SfSymbols.arrowClockwise,
              size: 18, color: T.contentOf(context)),
          label: '刷新',
          onTap: () => setState(() {}),
        ),
      ],
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH, 10, T.pageH, 6),
          child: GlassSegmentedControl(
            segments: const [GlassSegment(label: '关注'), GlassSegment(label: '粉丝')],
            selectedIndex: _tab,
            onSegmentSelected: (i) => setState(() => _tab = i),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 40),
          child: Center(
            child: Text(
              _tab == 0 ? '暂无关注' : '暂无粉丝',
              style: T.rowSubtitleOf(context),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// account/listening_rank — 听歌排行
// ---------------------------------------------------------------------------
