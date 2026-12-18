part of '../social_pages.dart';

class PrivateMessagesPage extends StatelessWidget {
  const PrivateMessagesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) => GlassListPage(
        title: '私信',
        actions: [
          MeiIconAction(
            icon: SfIcon(SfSymbols.person2Badge,
                size: 18, color: T.contentOf(context)),
            label: '发起私信',
            onTap: () => go(context, 'message_contacts'),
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
          if (!_signedIn)
            MeiGroup(
              children: [
                MeiRow(
                  title: '登录后查看私信',
                  subtitle: '私信会话将与网易云音乐账号同步。',
                  icon: SfSymbols.personFill,
                  trailing: Text('登录', style: TextStyle(
                    fontFamily: T.font, fontSize: 15, color: T.accentOf(context))),
                  onTap: () => go(context, 'account/login'),
                  showDisclosure: false,
                ),
              ],
            )
          else
            const MeiGroup(
              children: [
                MeiRow(title: '暂无会话', showDisclosure: false),
              ],
            ),
          MeiGroup(
            title: '官方号',
            children: [
              MeiRow(
                title: '官方号消息',
                subtitle: '通知、活动与系统消息',
                icon: SfSymbols.message,
                onTap: () => go(context, 'official_messages'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// official_messages — 官方号消息
// ---------------------------------------------------------------------------
