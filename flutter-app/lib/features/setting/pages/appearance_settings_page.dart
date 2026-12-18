part of '../setting_pages.dart';

class AppearanceSettingsPage extends StatelessWidget {
  const AppearanceSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) {
        final mode = appearance.value;
        final modeValue = switch (mode) {
          AppearanceMode.system => 'system',
          AppearanceMode.light => 'light',
          AppearanceMode.dark => 'dark',
        };
        return GlassListPage(
          title: '外观',
          children: (context, collapse) => [
            MeiGroup(
              title: '主题',
              children: [
                MeiChoiceRow<String>(
                  title: '主题',
                  icon: SfSymbols.circleLefthalfFilled,
                  value: modeValue,
                  items: const [
                    (value: 'system', label: '跟随系统'),
                    (value: 'light', label: '浅色'),
                    (value: 'dark', label: '深色'),
                  ],
                  onSelected: (v) {
                    _s.set('appearance.themeMode', v);
                    appearance.value = switch (v) {
                      'light' => AppearanceMode.light,
                      'dark' => AppearanceMode.dark,
                      _ => AppearanceMode.system,
                    };
                  },
                ),
                MeiChoiceRow<String>(
                  title: '主题色',
                  icon: SfSymbols.paintbrush,
                  value: _s.s('theme.color', 'default'),
                  items: const [
                    (value: 'default', label: '默认'),
                    (value: 'artwork', label: '跟随封面'),
                    (value: 'custom', label: '自定义'),
                  ],
                  onSelected: (v) => _s.set('theme.color', v),
                ),
                MeiToggle(
                  title: '多彩页面背景',
                  description: '适用于歌单、专辑、播客和歌手页面。',
                  icon: SfSymbols.photoOnRectangleAngled,
                  value: _s.b('appearance.colorfulBg', true),
                  onChanged: (v) => _s.set('appearance.colorfulBg', v),
                ),
              ],
            ),
            MeiGroup(
              title: '界面',
              children: [
                MeiRow(
                  title: '液态玻璃',
                  icon: SfSymbols.squareOnSquare,
                  onTap: () => go(context, 'setting/appearance/liquid-glass'),
                ),
                MeiToggle(
                  title: '合并导航栏搜索',
                  icon: SfSymbols.magnifyingglass,
                  value: _s.b('appearance.mergeSearch', false),
                  onChanged: (v) => _s.set('appearance.mergeSearch', v),
                ),
                MeiToggle(
                  title: '固定底部标签栏',
                  description: '滚动页面时，底部标签栏保持展开。',
                  icon: SfSymbols.rectangleSplit3x1Fill,
                  value: _s.b('appearance.fixedBottomBar', false),
                  onChanged: (v) => _s.set('appearance.fixedBottomBar', v),
                ),
                MeiSliderRow(
                  title: '底部悬浮内容额外抬高',
                  icon: SfSymbols.arrowUpArrowDown,
                  value: _s.d('appearance.bottomSpacing', 0),
                  min: 0,
                  max: 32,
                  divisions: 32,
                  valueLabel: (v) => '${v.round()} dp',
                  onChanged: (v) =>
                      _s.set('appearance.bottomSpacing', v.roundToDouble()),
                ),
                MeiSliderRow(
                  title: '界面字间距',
                  icon: SfSymbols.textformatSize,
                  value: _s.d('appearance.letterSpacing', 0),
                  min: -2,
                  max: 4,
                  divisions: 24,
                  valueLabel: (v) => '${v.toStringAsFixed(1)} sp',
                  onChanged: (v) => _s.set('appearance.letterSpacing', v),
                ),
                MeiToggle(
                  title: '左右安全区',
                  icon: SfSymbols.arrowLeftAndRight,
                  value: _s.b('appearance.horizontalSafeArea', true),
                  onChanged: (v) => _s.set('appearance.horizontalSafeArea', v),
                ),
                MeiToggle(
                  title: '预见式返回动画',
                  description: '返回手势时预览上一页，关闭后仅在手势完成时返回。',
                  icon: SfSymbols.arrowUturnBackwardCircle,
                  value: _s.b('appearance.predictiveBack', true),
                  onChanged: (v) => _s.set('appearance.predictiveBack', v),
                ),
              ],
            ),
            MeiGroup(
              title: '媒体库',
              children: [
                MeiChoiceRow<String>(
                  title: '媒体库样式',
                  icon: SfSymbols.musicNoteList,
                  value: _s.s('appearance.libraryStyle', 'default'),
                  items: const [
                    (value: 'default', label: '默认'),
                    (value: 'apple', label: 'Apple Music'),
                  ],
                  onSelected: (v) => _s.set('appearance.libraryStyle', v),
                ),
                MeiChoiceRow<String>(
                  title: '默认页',
                  icon: SfSymbols.musicNoteList,
                  value: _s.s('appearance.libraryPage', 'default'),
                  items: const [
                    (value: 'default', label: '默认'),
                    (value: 'songs', label: '歌曲'),
                    (value: 'playlists', label: '歌单'),
                    (value: 'albums', label: '专辑'),
                    (value: 'artists', label: '艺人'),
                  ],
                  onSelected: (v) => _s.set('appearance.libraryPage', v),
                ),
              ],
            ),
            MeiGroup(
              title: '歌单',
              children: [
                MeiChoiceRow<String>(
                  title: '歌单封面样式',
                  icon: SfSymbols.photoOnRectangleAngled,
                  value: _s.s('appearance.playlistCover', 'cover'),
                  items: const [
                    (value: 'cover', label: '歌单封面'),
                    (value: 'first', label: '第一首歌曲封面'),
                    (value: 'combination', label: '组合图片'),
                  ],
                  onSelected: (v) => _s.set('appearance.playlistCover', v),
                ),
                MeiToggle(
                  title: '显示歌单表头',
                  description: '在大屏设备上显示歌曲表格表头。',
                  icon: SfSymbols.rectangleSplit3x1Fill,
                  value: _s.b('appearance.playlistHeader', false),
                  onChanged: (v) => _s.set('appearance.playlistHeader', v),
                ),
              ],
            ),
            MeiGroup(
              title: '播放器',
              children: [
                MeiToggle(
                  title: '播放页保持屏幕常亮',
                  description: '打开播放器页面时，防止屏幕自动熄灭。',
                  icon: SfSymbols.sunMax,
                  value: _s.b('appearance.keepScreenOn', true),
                  onChanged: (v) => _s.set('appearance.keepScreenOn', v),
                ),
                MeiToggle(
                  title: '加载原图封面',
                  description: '可用时请求完整分辨率封面。',
                  icon: SfSymbols.photo,
                  value: _s.b('appearance.originalCover', false),
                  onChanged: (v) => _s.set('appearance.originalCover', v),
                ),
                MeiChoiceRow<String>(
                  title: '进度条样式',
                  icon: SfSymbols.waveformPath,
                  value: _s.s('appearance.progressStyle', 'wave'),
                  items: const [
                    (value: 'wave', label: '动态波浪'),
                    (value: 'linear', label: '直线'),
                  ],
                  onSelected: (v) => _s.set('appearance.progressStyle', v),
                ),
              ],
            ),
            MeiGroup(
              title: '流动背景',
              footer: '流体背景需要 Android 13 或更高版本。播放器将使用静态封面配色背景。',
              children: [
                MeiChoiceRow<String>(
                  title: '背景动画',
                  icon: SfSymbols.playCircle,
                  value: _s.s('appearance.meshAnim', 'follow'),
                  items: const [
                    (value: 'follow', label: '随播放流动'),
                    (value: 'always', label: '始终流动'),
                    (value: 'static', label: '静态'),
                  ],
                  onSelected: (v) => _s.set('appearance.meshAnim', v),
                ),
                MeiChoiceRow<String>(
                  title: '流动速度',
                  icon: SfSymbols.gaugeWithDotsNeedle33percent,
                  value: _s.s('appearance.flowSpeed', '0.15'),
                  items: const [
                    (value: '0.05', label: '0.05'),
                    (value: '0.1', label: '0.10'),
                    (value: '0.15', label: '0.15'),
                    (value: '0.25', label: '0.25'),
                    (value: '0.5', label: '0.50'),
                  ],
                  onSelected: (v) => _s.set('appearance.flowSpeed', v),
                ),
                MeiChoiceRow<String>(
                  title: '渲染精度',
                  icon: SfSymbols.eye,
                  value: _s.s('appearance.renderScale', '1.0'),
                  items: const [
                    (value: '0.25', label: '0.25'),
                    (value: '0.5', label: '0.50'),
                    (value: '0.75', label: '0.75'),
                    (value: '1.0', label: '1.00'),
                  ],
                  onSelected: (v) => _s.set('appearance.renderScale', v),
                ),
                MeiChoiceRow<String>(
                  title: '节拍灵敏度',
                  icon: SfSymbols.waveformPathEcg,
                  value: _s.s('appearance.beatSensitivity', '0.2'),
                  items: const [
                    (value: '0.0', label: '0.0'),
                    (value: '0.1', label: '0.1'),
                    (value: '0.2', label: '0.2'),
                    (value: '0.3', label: '0.3'),
                    (value: '0.4', label: '0.4'),
                    (value: '0.5', label: '0.5'),
                  ],
                  onSelected: (v) => _s.set('appearance.beatSensitivity', v),
                ),
                MeiChoiceRow<String>(
                  title: '网格细分',
                  icon: SfSymbols.circleGrid2x2Fill,
                  value: _s.s('appearance.meshSubdivision', '20'),
                  items: const [
                    (value: '10', label: '10'),
                    (value: '20', label: '20'),
                    (value: '30', label: '30'),
                    (value: '40', label: '40'),
                    (value: '50', label: '50'),
                  ],
                  onSelected: (v) => _s.set('appearance.meshSubdivision', v),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// setting/appearance/liquid-glass — 液态玻璃
// ---------------------------------------------------------------------------
