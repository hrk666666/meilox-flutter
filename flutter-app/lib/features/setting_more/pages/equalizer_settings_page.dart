part of '../setting_more_pages.dart';

class EqualizerSettingsPage extends StatefulWidget {
  const EqualizerSettingsPage({super.key});

  @override
  State<EqualizerSettingsPage> createState() => _EqualizerSettingsPageState();
}

class _EqualizerSettingsPageState extends State<EqualizerSettingsPage> {
  static const _bandLabels = [
    '31 Hz', '62 Hz', '125 Hz', '250 Hz', '500 Hz',
    '1 kHz', '2 kHz', '4 kHz', '8 kHz', '16 kHz',
  ];

  static const _presets = <String, List<double>>{
    '平直': [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
    '原声': [3, 2, 1, 0, 0, 0, 1, 2, 3, 2],
    '低音增强': [6, 5, 4, 2, 0, 0, 0, 0, 0, 0],
    '古典': [4, 3, 2, 0, -1, 0, 2, 3, 4, 3],
    '舞曲': [5, 4, 2, 0, 0, -1, 1, 3, 4, 3],
    '电子': [5, 4, 1, 0, -2, 0, 1, 4, 5, 4],
    '嘻哈': [6, 5, 3, 1, 0, -1, 0, 1, 2, 2],
    '爵士': [3, 2, 1, 2, -1, -1, 0, 2, 3, 4],
    '流行': [-1, 2, 4, 4, 1, -1, -2, -1, 2, 3],
    '播客与有声书': [-3, -2, 0, 2, 4, 4, 3, 2, 0, -2],
    '高音增强': [0, 0, 0, 0, 0, 2, 4, 5, 6, 6],
    '人声突出': [-2, -1, 0, 3, 5, 5, 3, 1, 0, -1],
  };

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) {
        final enabled = _s.b('eq.enabled', true);
        final preset = _s.s('eq.preset', '平直');
        final preamp = _s.d('eq.preamp', 0);
        final gains = List.generate(10, (i) => _s.d('eq.gain$i', 0));
        void applyPreset(String name) {
          final curve = _presets[name] ?? _presets['平直']!;
          _s.set('eq.preset', name);
          for (var i = 0; i < 10; i++) {
            _s.set('eq.gain$i', curve[i]);
          }
        }
        return GlassListPage(
          title: '10 段均衡器',
          actions: [
            MeiIconAction(
              icon: SfIcon(SfSymbols.arrowCounterclockwise, size: 18, color: T.contentOf(context)),
              label: '重置',
              onTap: () => applyPreset('平直'),
            ),
          ],
          children: (context, collapse) => [
            MeiGroup(
              children: [
                MeiToggle(
                  title: '启用均衡器',
                  description: '直接处理 Media3 PCM 输出，AutoMix 同样生效。',
                  icon: SfSymbols.sliderHorizontal3,
                  value: enabled,
                  onChanged: (v) => _s.set('eq.enabled', v),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(T.pageH + 4, 14, T.pageH, 6),
              child: Text('预设', style: T.sectionHintOf(context)),
            ),
            SizedBox(
              height: 48,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: T.pageH),
                itemCount: _presets.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final name = i == _presets.length ? '自定义' : _presets.keys.elementAt(i);
                  final active = preset == name;
                  return MeiButton(
                    primary: active,
                    label: name,
                    onTap: enabled
                        ? () {
                            if (name != '自定义') {
                              applyPreset(name);
                            } else {
                              _s.set('eq.preset', '自定义');
                            }
                          }
                        : null,
                  );
                },
              ),
            ),
            const SizedBox(height: 4),
            MeiGroup(
              children: [
                MeiSliderRow(
                  title: '前级增益',
                  icon: SfSymbols.speakerWave2Fill,
                  value: preamp,
                  min: -12,
                  max: 12,
                  divisions: 24,
                  valueLabel: (v) => '${v >= 0 ? '+' : ''}${v.toStringAsFixed(1)} dB',
                  onChanged: enabled ? (v) => _s.set('eq.preamp', v) : (_) {},
                ),
              ],
            ),
            MeiGroup(
              children: [
                for (var i = 0; i < 10; i++)
                  MeiSliderRow(
                    title: _bandLabels[i],
                    value: gains[i],
                    min: -12,
                    max: 12,
                    divisions: 24,
                    valueLabel: (v) => '${v >= 0 ? '+' : ''}${v.toStringAsFixed(1)} dB',
                    onChanged: enabled
                        ? (v) {
                            _s.set('eq.gain$i', v);
                            _s.set('eq.preset', '自定义');
                          }
                        : (_) {},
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
// setting/download — 下载设置
// ---------------------------------------------------------------------------
