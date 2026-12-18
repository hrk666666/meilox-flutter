part of '../social_pages.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) => GlassListPage(
        title: '关于',
        children: (context, collapse) => [
          Padding(
            padding: const EdgeInsets.fromLTRB(T.pageH, 14, T.pageH, 6),
            child: Column(
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFFF6B6B), Color(0xFFFF3B30)],
                    ),
                  ),
                  alignment: Alignment.center,
                  child: const SfIcon(SfSymbols.musicNote,
                      size: 40, color: Color(0xFFFFFFFF)),
                ),
                const SizedBox(height: 8),
                Text('MeiloX',
                    style: T.sectionOf(context).copyWith(fontSize: 24, fontWeight: FontWeight.w700)),
                Text('版本 1.0.0 (1) · Flutter', style: T.rowSubtitleOf(context)),
              ],
            ),
          ),
          MeiGroup(
            children: [
              MeiRow(
                title: '诊断日志',
                icon: SfSymbols.textRectangle,
                onTap: () => go(context, 'log'),
              ),
              MeiRow(
                title: 'GitHub 仓库',
                icon: SfSymbols.link,
                onTap: () => showInfoDialog(context, title: 'GitHub 仓库', message: 'github.com/ljyh/MeiloX'),
              ),
              MeiRow(
                title: '问题反馈',
                icon: SfSymbols.bubbleLeftAndBubbleRight,
                onTap: () => showInfoDialog(context, title: '问题反馈', message: '请在 GitHub 仓库提交 Issue。'),
              ),
              MeiRow(
                title: '检查更新',
                icon: SfSymbols.arrowDownCircleFill,
                onTap: () async {
                  await Future<void>.delayed(const Duration(milliseconds: 400));
                  if (context.mounted) {
                    showInfoDialog(context,
                        title: '已是最新版本',
                        message: '当前已经是最新版本 1.0.0。');
                  }
                },
              ),
              MeiToggle(
                title: '检查 beta 版更新',
                icon: SfSymbols.sparkles,
                value: _s.b('about.beta', false),
                onChanged: (v) => _s.set('about.beta', v),
              ),
            ],
          ),
          MeiGroup(
            title: '开源致谢',
            children: [
              for (final (name, desc) in const [
                ('Mei', 'Mei 上游仓库'),
                ('MeloX', 'iOS 版参考实现'),
                ('Glasmio', '高质量的 iOS 动画与界面库'),
                ('AMLL', '高质量逐字歌词库'),
                ('Lyricon', '灵动的歌词渲染组件'),
              ])
                MeiRow(
                  title: name,
                  subtitle: desc,
                  showDisclosure: false,
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 24, bottom: 12),
            child: Column(
              children: [
                Text('MeiloX · 2026', style: T.footerHintOf(context)),
                const SizedBox(height: 2),
                Text('Flutter 跨平台移植版', style: T.footerHintOf(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// log — 日志
// ---------------------------------------------------------------------------
