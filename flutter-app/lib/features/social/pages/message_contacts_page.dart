part of '../social_pages.dart';

class MessageContactsPage extends StatefulWidget {
  const MessageContactsPage({super.key});

  @override
  State<MessageContactsPage> createState() => _MessageContactsPageState();
}

class _MessageContactsPageState extends State<MessageContactsPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '联系人',
      actions: [
        MeiIconAction(
          icon: SfIcon(SfSymbols.arrowClockwise,
              size: 18, color: T.contentOf(context)),
          label: '刷新',
          onTap: () => showInfoDialog(context, title: '刷新', message: '已是最新数据'),
        ),
      ],
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH, 8, T.pageH, 4),
          child: MeiSearchBar(
            placeholder: '搜索联系人',
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        MeiGroup(
          children: [
            if (!_signedIn)
              MeiRow(
                title: '登录后查看联系人',
                icon: SfSymbols.personFill,
                onTap: () => go(context, 'account/login'),
              )
            else
              MeiRow(
                title: _query.isEmpty ? '暂无可用联系人' : '没有找到“$_query”',
                showDisclosure: false,
              ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// listen_together — 一起听
// ---------------------------------------------------------------------------
