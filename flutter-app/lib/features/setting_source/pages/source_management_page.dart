part of '../setting_source_pages.dart';

class SourceManagementPage extends StatelessWidget {
  const SourceManagementPage({super.key});

  Future<void> _importLink(BuildContext context) async {
    final controller = TextEditingController();
    await showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('从链接导入'),
        content: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: CupertinoTextField(
            controller: controller,
            placeholder: 'https://',
            keyboardType: TextInputType.url,
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              final url = controller.text.trim();
              Navigator.of(ctx).pop();
              if (!url.startsWith('https://')) {
                showInfoDialog(context, title: '从链接导入', message: '无法打开此音源，请检查 HTTPS 链接后重试。');
              } else {
                showInfoDialog(context,
                    title: '检查音源', message: '允许访问的域名：api.example.com\n暂不支持安装外部脚本音源，已取消。');
              }
            },
            child: const Text('安装'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) => GlassListPage(
        title: '音源管理',
        actions: [
          MeiIconAction(
            icon: SfIcon(SfSymbols.arrowClockwise, size: 18, color: T.contentOf(context)),
            label: '检查更新',
            onTap: () => showInfoDialog(context, title: '检查更新', message: '已是最新版本'),
          ),
        ],
        children: (context, collapse) => [
          MeiGroup(
            title: '已安装音源',
            children: [
              MeiRow(
                title: '网易云音乐',
                subtitle: '默认搜索源 · 已启用',
                icon: SfSymbols.musicNote,
                trailing: GlassSwitch(
                  value: _s.b('source.netease.enabled', true),
                  onChanged: (v) => _s.set('source.netease.enabled', v),
                ),
                onTap: () {
                  _s.set('source.pluginId', 'netease');
                  go(context, 'setting/sources/plugin');
                },
                showDisclosure: false,
              ),
              MeiRow(
                title: '本地音乐',
                subtitle: '已启用',
                icon: SfSymbols.folder,
                trailing: GlassSwitch(
                  value: _s.b('source.local.enabled', true),
                  onChanged: (v) => _s.set('source.local.enabled', v),
                ),
                showDisclosure: false,
              ),
            ],
          ),
          MeiGroup(
            children: [
              MeiRow(
                title: '插件市场',
                icon: SfSymbols.squareGrid2x2,
                onTap: () => go(context, 'setting/sources/market'),
              ),
              MeiRow(
                title: '从文件导入',
                icon: SfSymbols.arrowDownCircle,
                onTap: () => showInfoDialog(context,
                    title: '从文件导入', message: '请选择 .meisource 插件包文件。'),
              ),
              MeiRow(
                title: '从链接导入',
                icon: SfSymbols.link,
                onTap: () => _importLink(context),
              ),
            ],
          ),
          MeiGroup(
            children: [
              MeiChoiceRow<String>(
                title: '默认浏览源',
                icon: SfSymbols.safari,
                value: _s.s('source.browse', 'netease'),
                items: const [
                  (value: 'netease', label: '网易云音乐'),
                  (value: 'local', label: '本地音乐'),
                ],
                onSelected: (v) => _s.set('source.browse', v),
              ),
              MeiChoiceRow<String>(
                title: '默认搜索源',
                icon: SfSymbols.magnifyingglass,
                value: _s.s('source.search', 'netease'),
                items: const [
                  (value: 'netease', label: '网易云音乐'),
                  (value: 'local', label: '本地音乐'),
                ],
                onSelected: (v) => _s.set('source.search', v),
              ),
            ],
          ),
          MeiGroup(
            children: [
              MeiToggle(
                title: '启动时自动更新',
                value: _s.b('source.autoUpdate', true),
                onChanged: (v) => _s.set('source.autoUpdate', v),
              ),
              MeiToggle(
                title: '自动切换播放音源',
                value: _s.b('source.autoSwitch', false),
                onChanged: (v) => _s.set('source.autoSwitch', v),
              ),
              MeiToggle(
                title: '优先原始音源',
                value: _s.b('source.preferOriginal', true),
                onChanged: (v) => _s.set('source.preferOriginal', v),
              ),
              MeiToggle(
                title: '无音源时播放其他版本',
                description: '尝试同一歌手的现场版、不插电版或重制版。',
                value: _s.b('source.alternate', false),
                onChanged: (v) => _s.set('source.alternate', v),
              ),
            ],
          ),
          MeiGroup(
            title: _s.b('source.autoSwitch', false) ? '播放音源顺序' : '开启自动切换后的顺序',
            children: [
              MeiRow(
                title: '网易云音乐',
                icon: SfSymbols.line3Horizontal,
                showDisclosure: false,
              ),
              MeiRow(
                title: 'LX 自定义音源',
                icon: SfSymbols.line3Horizontal,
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
// setting/sources/market — 插件市场
// ---------------------------------------------------------------------------
