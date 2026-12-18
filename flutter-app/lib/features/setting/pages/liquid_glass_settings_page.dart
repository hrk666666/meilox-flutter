part of '../setting_pages.dart';

class LiquidGlassSettingsPage extends StatelessWidget {
  const LiquidGlassSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) {
        final disabled = _s.b('glass.reduceTransparency', false);
        final enabled = _s.b('glass.enabled', true) && !disabled;
        return GlassListPage(
          title: '液态玻璃',
          children: (context, collapse) => [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: T.pageH,
                vertical: 8,
              ),
              child: GlassContainer(
                padding: const EdgeInsets.all(20),
                shape: const LiquidRoundedSuperellipse(borderRadius: 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('液态玻璃预览', style: T.sectionOf(context)),
                    const SizedBox(height: 6),
                    Text('折射、扩散与高光在同一块玻璃上叠加。', style: T.rowSubtitleOf(context)),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: GlassContainer(
                            height: 72,
                            shape: const LiquidRoundedSuperellipse(
                              borderRadius: 16,
                            ),
                            child: Center(
                              child: Text('毛玻璃卡片', style: T.bodyOf(context)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        MeiButton(
                          icon: SfIcon(
                            SfSymbols.playFill,
                            color: T.contentOf(context),
                          ),
                          label: '播放',
                          onTap: () {
                            playTrack(currentTrack.value);
                            showInfoDialog(
                              context,
                              title: '正在播放',
                              message: currentTrack.value.title,
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            MeiGroup(
              children: [
                MeiSliderRow(
                  title: '玻璃扩散',
                  icon: SfSymbols.circleGrid2x2Fill,
                  value: _s.d('glass.diffusion', 0.5),
                  min: 0,
                  max: 1,
                  divisions: 20,
                  valueLabel: (v) => v.toStringAsFixed(2),
                  onChanged: (v) => _s.set('glass.diffusion', v),
                ),
              ],
            ),
            MeiGroup(
              title: '外观与质量',
              footer:
                  _s.s('glass.qualityMode', 'auto') == 'manual' &&
                      _s.s('glass.manualQuality', 'standard') == 'premium'
                  ? '高级档位在长列表滚动页面可能掉帧，建议使用标准档位或自动模式。'
                  : null,
              children: [
                MeiChoiceRow<String>(
                  title: '玻璃风格',
                  icon: SfSymbols.paintbrush,
                  value: _s.s('glass.style', 'ios27'),
                  items: const [
                    (value: 'ios27', label: 'iOS 27'),
                    (value: 'ios26', label: 'iOS 26'),
                  ],
                  onSelected: (v) => _s.set('glass.style', v),
                ),
                MeiChoiceRow<String>(
                  title: '玻璃质量',
                  icon: SfSymbols.gaugeWithDotsNeedle33percent,
                  value: _s.s('glass.qualityMode', 'auto'),
                  items: const [
                    (value: 'auto', label: '自动'),
                    (value: 'manual', label: '手动'),
                  ],
                  onSelected: (v) => _s.set('glass.qualityMode', v),
                ),
                if (_s.s('glass.qualityMode', 'auto') == 'manual')
                  MeiChoiceRow<String>(
                    title: '手动质量档位',
                    icon: SfSymbols.sliderHorizontal3,
                    value: _s.s('glass.manualQuality', 'standard'),
                    items: const [
                      (value: 'premium', label: '高级'),
                      (value: 'standard', label: '标准'),
                      (value: 'minimal', label: '流畅'),
                    ],
                    onSelected: (v) => _s.set('glass.manualQuality', v),
                  ),
                MeiToggle(
                  title: '陀螺仪光照',
                  description: '根据设备姿态调整玻璃高光角度（默认关闭）。',
                  icon: SfSymbols.safari,
                  value: _s.b('glass.gyroLight', false),
                  onChanged: (v) => _s.set('glass.gyroLight', v),
                ),
              ],
            ),
            MeiGroup(
              children: [
                MeiToggle(
                  title: '液态玻璃',
                  description: '使用光线折射和流动玻璃效果，关闭后显示普通毛玻璃。',
                  icon: SfSymbols.squareOnSquare,
                  value: _s.b('glass.enabled', true),
                  onChanged: disabled
                      ? (_) {}
                      : (v) => _s.set('glass.enabled', v),
                ),
                MeiToggle(
                  title: '液态玻璃 HDR 效果（实验性）',
                  description: '需要 Android 13 或更高版本。',
                  icon: SfSymbols.sunMaxFill,
                  value: _s.b('glass.hdr', false),
                  onChanged: (v) => _s.set('glass.hdr', v),
                ),
                MeiToggle(
                  title: '降低透明度',
                  description: '使用不透明背景，让控件和文字更清晰。',
                  icon: SfSymbols.circleLefthalfFilled,
                  value: disabled,
                  onChanged: (v) => _s.set('glass.reduceTransparency', v),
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
// setting/general — 通用
// ---------------------------------------------------------------------------
