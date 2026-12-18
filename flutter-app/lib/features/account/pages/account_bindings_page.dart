part of '../account_pages.dart';

class AccountBindingsPage extends StatelessWidget {
  const AccountBindingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) {
        const bindings = [
          ('微信', 'account.binding.wechat', SfSymbols.bubbleLeftAndBubbleRight, false),
          ('QQ', 'account.binding.qq', SfSymbols.person2Badge, false),
          ('微博', 'account.binding.weibo', SfSymbols.globe, false),
          ('网易邮箱', 'account.binding.email', SfSymbols.message, false),
        ];
        return GlassListPage(
          title: '第三方账号绑定',
          actions: [
            MeiIconAction(
              icon: SfIcon(SfSymbols.arrowClockwise,
                  size: 18, color: T.contentOf(context)),
              label: '刷新',
              onTap: () => showInfoDialog(context, title: '刷新', message: '已是最新数据'),
            ),
          ],
          children: (context, collapse) => [
            MeiGroup(
              children: [
                for (final (title, key, icon, _) in bindings)
                  MeiRow(
                    title: title,
                    icon: icon,
                    trailing: Text(
                      _s.b(key, false) ? '已绑定' : '未绑定',
                      style: T.detailOf(context),
                    ),
                    onTap: () => go(context, 'account/security/web'),
                    showDisclosure: false,
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(T.pageH + 16, 4, T.pageH + 16, 8),
              child: Text(
                _loggedIn ? '点击任一绑定项可在官方网页中管理绑定。' : '登录后可管理第三方账号绑定。',
                style: T.footerHintOf(context),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// account/security/devices & account/security/authorizations
// ---------------------------------------------------------------------------
