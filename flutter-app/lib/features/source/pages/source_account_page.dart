part of '../source_pages.dart';

class SourceAccountPage extends StatelessWidget {
  const SourceAccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) {
        final signedIn = _s.b('account.loggedIn', false);
        return GlassListPage(
          title: '音源账号',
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
                MeiRow(
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: T.systemGray5Of(context),
                    ),
                    alignment: Alignment.center,
                    child: SfIcon(SfSymbols.personFill,
                        size: 24, color: T.tertiaryOf(context)),
                  ),
                  title: signedIn ? '网易云用户' : '未登录',
                  subtitle: '网易云音乐',
                  showDisclosure: false,
                ),
              ],
            ),
            MeiGroup(
              title: '设置',
              children: [
                MeiRow(
                  title: '配置音源',
                  icon: SfSymbols.sliderHorizontal3,
                  onTap: () {
                    _s.set('source.pluginId', 'netease');
                    go(context, 'setting/sources/plugin');
                  },
                ),
                MeiRow(
                  title: '扫码登录',
                  icon: SfSymbols.qrcode,
                  onTap: () => go(context, 'account/pc_qr_login'),
                ),
                MeiRow(
                  title: '网页登录',
                  icon: SfSymbols.globe,
                  onTap: () => go(context, 'account/web_login'),
                ),
                MeiRow(
                  title: '手机号登录',
                  icon: SfSymbols.phone,
                  onTap: () => go(context, 'account/login'),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(T.pageH + 14, 4, T.pageH, 8),
              child: Text('音源账号与登录方式由音源插件提供。', style: T.footerHintOf(context)),
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// source/playlist/create & source/playlist/edit — 歌单编辑
// ---------------------------------------------------------------------------
