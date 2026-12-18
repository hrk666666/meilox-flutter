part of '../account_pages.dart';

class AccountMusicianPage extends StatelessWidget {
  const AccountMusicianPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) => GlassListPage(
        title: '网易云音乐人',
        children: (context, collapse) => _loggedIn
            ? [
                MeiGroup(
                  children: [
                    const MeiRow(title: '网易音乐人', detail: '未入驻', showDisclosure: false),
                    const MeiRow(title: '播客创作者', detail: '已开启', showDisclosure: false),
                    const MeiRow(title: '内容创作者', detail: '已开启', showDisclosure: false),
                  ],
                ),
                MeiGroup(
                  children: [
                    MeiRow(
                      title: '入驻网易音乐人',
                      icon: SfSymbols.microphone,
                      onTap: () => go(context, 'account/security/web'),
                    ),
                  ],
                ),
              ]
            : [
                MeiGroup(
                  children: [
                    MeiRow(
                      title: '登录网易云音乐',
                      icon: SfSymbols.personBadgeShieldCheckmark,
                      onTap: () => go(context, 'account/login'),
                    ),
                  ],
                ),
                MeiGroup(
                  title: '网易音乐人',
                  children: const [
                    MeiRow(
                      title: '登录后查看音乐人信息',
                      subtitle: '网易音乐人 · 播客创作者 · 内容创作者',
                      showDisclosure: false,
                    ),
                  ],
                ),
              ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// account/security — 账号与安全
// ---------------------------------------------------------------------------
