part of '../account_pages.dart';

class AccountHomePage extends StatelessWidget {
  const AccountHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) {
        final loggedIn = _loggedIn;
        return GlassListPage(
          title: '账号主页',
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
              padding: const EdgeInsets.fromLTRB(T.pageH, 10, T.pageH, 8),
              child: MeiCard(
                padding: const EdgeInsets.only(top: 24, bottom: 12),
                child: Column(
                  children: [
                    Container(
                      width: 132,
                      height: 132,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: T.systemGray5Of(context),
                      ),
                      alignment: Alignment.center,
                      child: SfIcon(SfSymbols.personFill,
                          size: 64, color: T.tertiaryOf(context)),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      loggedIn
                          ? (_s.s('account.nickname', '').isEmpty
                              ? '网易云用户'
                              : _s.s('account.nickname', ''))
                          : '未登录',
                      style: T.sectionOf(context).copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(loggedIn ? '在设置中管理账号与安全' : '登录后查看账号主页',
                        style: T.rowSubtitleOf(context)),
                    const SizedBox(height: 8),
                    Text('累计听歌 — 首', style: T.rowSubtitleOf(context)),
                    const SizedBox(height: 4),
                    Text('累计收听 暂不可用', style: T.rowSubtitleOf(context)),
                    const SizedBox(height: 4),
                    Text('用户ID —', style: T.footerHintOf(context)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (final label in ['关注', '粉丝', '歌单'])
                          Expanded(
                            child: Column(
                              children: [
                                Text('—', style: T.sectionOf(context)),
                                const SizedBox(height: 4),
                                Text(label, style: T.rowSubtitleOf(context)),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    MeiRow(
                      title: '听歌足迹',
                      icon: SfSymbols.clock,
                      onTap: () => go(context, 'account/listening_stats'),
                    ),
                    MeiRow(
                      title: '我的听歌排行',
                      icon: SfSymbols.chartBarXaxis,
                      onTap: () => go(context, 'account/listening_rank'),
                    ),
                    if (!loggedIn)
                      MeiRow(
                        title: '登录网易云音乐',
                        icon: SfSymbols.personBadgeShieldCheckmark,
                        onTap: () => go(context, 'account/login'),
                      ),
                  ],
                ),
              ),
            ),
            Builder(builder: (context) {
              final state = _s.s('account.homeState', loggedIn ? 'ready' : 'needLogin');
              if (state == 'needLogin') {
                return MeiGroup(
                  title: '歌单 · 0',
                  children: const [
                    MeiRow(
                      title: '登录后查看歌单',
                      subtitle: '歌单将与网易云音乐账号同步',
                      showDisclosure: false,
                    ),
                  ],
                );
              }
              return const SizedBox.shrink();
            }),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// account/musician — 网易云音乐人
// ---------------------------------------------------------------------------
