part of '../setting_pages.dart';

class ContentSettingsPage extends StatefulWidget {
  const ContentSettingsPage({super.key});

  @override
  State<ContentSettingsPage> createState() => _ContentSettingsPageState();
}

class _ContentSettingsPageState extends State<ContentSettingsPage> {
  static const _modules = [
    (
      'content.podcasts',
      '播客',
      '播客发现、订阅与节目',
      SfSymbols.dotRadiowavesLeftAndRight,
    ),
    ('content.downloads', '下载', '离线音乐与下载管理', SfSymbols.arrowDownCircle),
    ('content.cloud', '云盘', '网易云盘、上传与容量', SfSymbols.icloud),
    ('content.history', '最近播放', '本机及账号播放记录', SfSymbols.clock),
  ];

  static const _tabs = [
    ('home', '首页', SfSymbols.houseFill, false),
    ('find_music', '发现', SfSymbols.safariFill, true),
    ('library', '媒体库', SfSymbols.musicNote, true),
    ('podcasts', '播客', SfSymbols.dotRadiowavesLeftAndRight, true),
    ('download_manage', '下载', SfSymbols.arrowDownCircleFill, true),
    ('cloud_music', '云盘', SfSymbols.icloudFill, true),
    ('history', '最近播放', SfSymbols.clockFill, true),
    ('setting', '设置', SfSymbols.gear, false),
    ('search', '搜索', SfSymbols.magnifyingglass, false),
  ];

  late final List<String> _order = _readOrder();

  List<String> _readOrder() {
    final raw = _s.s('nav.order', '');
    final keys = raw.isEmpty ? <String>[] : raw.split(',');
    final valid = _tabs.map((t) => t.$1).toList();
    final out = <String>[];
    for (final k in keys) {
      if (valid.contains(k) && !out.contains(k)) out.add(k);
    }
    for (final t in _tabs) {
      if (!out.contains(t.$1)) {
        // Home stays first, settings just before search.
        if (t.$1 == 'home') {
          out.insert(0, 'home');
        } else if (t.$1 == 'setting') {
          final searchIdx = out.indexOf('search');
          if (searchIdx >= 0) {
            out.insert(searchIdx, 'setting');
          } else {
            out.add('setting');
          }
        } else if (t.$1 == 'search') {
          out.add('search');
        } else {
          final settingIdx = out.indexOf('setting');
          if (settingIdx >= 0) {
            out.insert(settingIdx, t.$1);
          } else {
            out.add(t.$1);
          }
        }
      }
    }
    return out;
  }

  void _applyNavigation() {
    _s.set('nav.order', _order.join(','));
    final visible = <AppTab>{
      AppTab.home,
      AppTab.search,
      if (_s.b('tab.find_music', true)) AppTab.explore,
      if (_s.b('tab.library', true)) AppTab.library,
      if (_s.b('tab.podcasts', false)) AppTab.podcasts,
      AppTab.settings,
    };
    final ordered = <AppTab>[
      for (final k in _order)
        if (k == 'home')
          AppTab.home
        else if (k == 'find_music')
          AppTab.explore
        else if (k == 'library')
          AppTab.library
        else if (k == 'podcasts')
          AppTab.podcasts
        else if (k == 'setting')
          AppTab.settings
        else if (k == 'search')
          AppTab.search,
    ];
    navigationConfig.apply(ordered, visible);
  }

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) {
        final byKey = {for (final t in _tabs) t.$1: t};
        return GlassListPage(
          title: '内容设置',
          children: (context, collapse) => [
            MeiGroup(
              title: '内容模块',
              children: [
                for (final (key, title, desc, icon) in _modules)
                  MeiToggle(
                    title: title,
                    description: desc,
                    icon: icon,
                    value: _s.b('mod.$key', true),
                    onChanged: (v) => _s.set('mod.$key', v),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(T.pageH + 20, 8, T.pageH, 2),
              child: Text('导航栏', style: T.sectionHintOf(context)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: T.pageH,
                vertical: 8,
              ),
              child: MeiCard(
                padding: EdgeInsets.zero,
                child: ReorderableListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: false,
                  itemCount: _order.length,
                  onReorder: (oldIndex, newIndex) {
                    setState(() {
                      if (newIndex > oldIndex) newIndex -= 1;
                      final item = _order.removeAt(oldIndex);
                      _order.insert(newIndex.clamp(0, _order.length), item);
                    });
                    _applyNavigation();
                  },
                  itemBuilder: (context, i) {
                    final key = _order[i];
                    final tab = byKey[key]!;
                    final (_, title, icon, controlled) = tab;
                    final selected = _s.b(
                      'tab.$key',
                      key == 'find_music' || key == 'library',
                    );
                    return Container(
                      key: ValueKey(key),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 30,
                            height: 30,
                            child: Center(
                              child: SfIcon(
                                icon,
                                size: 22,
                                color: T.accentOf(context),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Text(title, style: T.bodyOf(context)),
                            ),
                          ),
                          if (controlled)
                            GlassSwitch(
                              value: selected,
                              activeColor: T.accentOf(context),
                              onChanged: (v) {
                                _s.set('tab.$key', v);
                                setState(() {});
                                _applyNavigation();
                              },
                            )
                          else
                            const SizedBox(width: 50),
                          const SizedBox(width: 8),
                          ReorderableDragStartListener(
                            index: i,
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: SfIcon(
                                SfSymbols.line3Horizontal,
                                size: 18,
                                color: T.tertiaryOf(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                T.pageH + 16,
                0,
                T.pageH + 16,
                8,
              ),
              child: Text(
                '打开开关显示标签，拖动右侧手柄调整顺序。首页固定在最前，设置固定在可选标签之后。',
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
// setting/appearance — 外观
// ---------------------------------------------------------------------------
