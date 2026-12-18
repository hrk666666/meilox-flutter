part of '../account_pages.dart';

class AccountSecurityPage extends StatelessWidget {
  const AccountSecurityPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) => GlassListPage(
        title: '账号与安全',
        children: (context, collapse) => [
          if (!_loggedIn)
            MeiGroup(
              children: [
                MeiRow(
                  title: '登录网易云音乐',
                  icon: SfSymbols.personFill,
                  onTap: () => go(context, 'account/login'),
                ),
              ],
            ),
          MeiGroup(
            children: [
              MeiRow(
                title: '手机号',
                icon: SfSymbols.phone,
                trailing: Text('未绑定', style: T.detailOf(context)),
                onTap: () => go(context, 'account/security/web'),
                showDisclosure: false,
              ),
              MeiRow(
                title: '第三方账号绑定',
                icon: SfSymbols.link,
                onTap: () => go(context, 'account/security/bindings'),
              ),
              MeiRow(
                title: '登录保护',
                icon: SfSymbols.shield,
                trailing: Text('未开启', style: T.detailOf(context)),
                onTap: () => go(context, 'account/security/web'),
                showDisclosure: false,
              ),
              MeiRow(
                title: '登录设备管理',
                icon: SfSymbols.iphone,
                trailing: Text('— 台', style: T.detailOf(context)),
                onTap: () => go(context, 'account/security/devices'),
                showDisclosure: false,
              ),
              MeiRow(
                title: '授权应用',
                icon: SfSymbols.squareGrid2x2,
                onTap: () => go(context, 'account/security/authorizations'),
              ),
              MeiRow(
                title: '账号安全中心',
                icon: SfSymbols.shield,
                onTap: () => go(context, 'account/security/web'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// account/security/bindings — 第三方账号绑定
// ---------------------------------------------------------------------------
