part of '../account_pages.dart';

class AccountSecurityWebPage extends StatelessWidget {
  const AccountSecurityWebPage({super.key});

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '网页授权',
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 12),
          child: MeiCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                SfIcon(SfSymbols.shield,
                    size: 40, color: T.accentOf(context)),
                const SizedBox(height: 10),
                Text('账号安全中心', style: T.songTitleOf(context)),
                const SizedBox(height: 4),
                Text('music.163.com/#/security', style: T.rowSubtitleOf(context)),
                const SizedBox(height: 10),
                Text(
                  '在官方网页中完成登录保护、手机号绑定与安全检查。',
                  textAlign: TextAlign.center,
                  style: T.rowSubtitleOf(context),
                ),
              ],
            ),
          ),
        ),
        MeiGroup(
          title: '官方页面',
          children: [
            for (final (title, icon) in [
              ('手机号', SfSymbols.phone),
              ('第三方账号绑定', SfSymbols.link),
              ('登录保护', SfSymbols.shield),
              ('登录设备管理', SfSymbols.iphone),
              ('授权应用', SfSymbols.squareGrid2x2),
              ('账号安全中心', SfSymbols.shield),
            ])
              MeiRow(
                title: title,
                icon: icon,
                onTap: () => showInfoDialog(context,
                    title: title,
                    message: '官方网页需要联网加载：music.163.com。'),
              ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// account/connections — 关注 / 粉丝
// ---------------------------------------------------------------------------
