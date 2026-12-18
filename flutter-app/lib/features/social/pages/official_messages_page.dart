part of '../social_pages.dart';

class OfficialMessagesPage extends StatelessWidget {
  const OfficialMessagesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '官方号消息',
      actions: [
        MeiIconAction(
          icon: SfIcon(SfSymbols.arrowClockwise,
              size: 18, color: T.contentOf(context)),
          label: '刷新',
          onTap: () => showInfoDialog(context, title: '刷新', message: '已是最新数据'),
        ),
      ],
      children: (context, collapse) => const [
        MeiGroup(
          children: [
            MeiRow(
              title: '暂无官方号消息',
              icon: SfSymbols.message,
              showDisclosure: false,
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// private_message — 会话
// ---------------------------------------------------------------------------
