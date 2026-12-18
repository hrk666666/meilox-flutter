part of '../setting_source_pages.dart';

class SourceMarketPage extends StatelessWidget {
  const SourceMarketPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) {
        final official = sourceCatalog.where((e) => e.official).toList();
        final third = sourceCatalog.where((e) => !e.official).toList();
        Widget row(SourceEntry e) => MeiRow(
              title: e.name,
              subtitle: e.subtitle,
              icon: SfSymbols.squareGrid2x2,
              trailing: Text(
                _s.b('source.installed.${e.id}', e.id == 'netease') ? '已安装' : '安装',
                style: TextStyle(
                  fontFamily: T.font,
                  fontSize: 15,
                  color: _s.b('source.installed.${e.id}', e.id == 'netease')
                      ? T.secondaryOf(context)
                      : T.accentOf(context),
                ),
              ),
              onTap: () {
                if (_s.b('source.installed.${e.id}', e.id == 'netease')) {
                  _s.set('source.pluginId', e.id);
                  go(context, 'setting/sources/plugin');
                } else {
                  showInfoDialog(context,
                      title: e.name,
                      message: '第三方脚本音源需要插件运行时（QuickJS）。此构建仅内置网易云与本地音源。');
                }
              },
              showDisclosure: false,
            );
        return GlassListPage(
          title: '插件市场',
          actions: [
            MeiIconAction(
              icon: SfIcon(SfSymbols.arrowClockwise, size: 18, color: T.contentOf(context)),
              label: '刷新',
              onTap: () => showInfoDialog(context, title: '刷新', message: '已是最新数据'),
            ),
          ],
          onRefresh: () async {
            await Future<void>.delayed(const Duration(milliseconds: 300));
          },
          children: (context, collapse) => [
            MeiGroup(title: 'MeiloX 官方', children: [for (final e in official) row(e)]),
            MeiGroup(title: '第三方', children: [for (final e in third) row(e)]),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// setting/sources/plugin — 音源插件
// ---------------------------------------------------------------------------
