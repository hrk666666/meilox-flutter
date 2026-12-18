part of '../setting_more_pages.dart';

class PlaySettingsPage extends StatelessWidget {
  const PlaySettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) {
        final autoMix = _s.b('play.automix', false);
        final tempoMatching = _s.b('play.tempoMatching', false);
        final leftAction = _s.s('play.notifLeft', 'previous');
        final rightAction = _s.s('play.notifRight', 'next');
        const actions = [
          (value: 'none', label: '无操作'),
          (value: 'previous', label: '上一首'),
          (value: 'toggle', label: '播放 / 暂停'),
          (value: 'next', label: '下一首'),
          (value: 'floating', label: '悬浮窗歌词'),
        ];
        return GlassListPage(
          title: '播放',
          children: (context, collapse) => [
            MeiGroup(
              title: '播放行为',
              children: [
                MeiRow(
                  title: '10 段均衡器',
                  icon: SfSymbols.sliderHorizontal3,
                  onTap: () => go(context, 'setting/equalizer'),
                ),
                MeiToggle(
                  title: '循环播放',
                  icon: SfSymbols.repeat,
                  value: _s.b('play.loop', false),
                  onChanged: (v) => _s.set('play.loop', v),
                ),
                MeiToggle(
                  title: '允许与其他应用同时播放',
                  icon: SfSymbols.waveform,
                  value: _s.b('play.concurrent', false),
                  onChanged: (v) => _s.set('play.concurrent', v),
                ),
                MeiToggle(
                  title: '云端随机',
                  description: '优先使用云端随机，失败时自动使用本地随机；关闭后仅使用本地随机。',
                  icon: SfSymbols.shuffle,
                  value: _s.b('play.cloudShuffle', true),
                  onChanged: (v) => _s.set('play.cloudShuffle', v),
                ),
                MeiToggle(
                  title: '无音频源时播放下一首',
                  icon: SfSymbols.waveformPath,
                  value: _s.b('play.skipUnavailable', true),
                  onChanged: (v) => _s.set('play.skipUnavailable', v),
                ),
                MeiToggle(
                  title: '播放超过 3 秒时上一首按钮从头播放',
                  icon: SfSymbols.backwardFill,
                  value: _s.b('play.previousBehavior', true),
                  onChanged: (v) => _s.set('play.previousBehavior', v),
                ),
                MeiToggle(
                  title: '恢复上次播放进度',
                  description: '关闭后，下次重启应用时从头开始播放。',
                  icon: SfSymbols.arrowCounterclockwise,
                  value: _s.b('play.restorePosition', true),
                  onChanged: (v) => _s.set('play.restorePosition', v),
                ),
                MeiToggle(
                  title: '恢复上次播放状态',
                  description: '关闭后，下次重启应用时保持暂停。',
                  icon: SfSymbols.playFill,
                  value: _s.b('play.restoreState', true),
                  onChanged: (v) => _s.set('play.restoreState', v),
                ),
                MeiChoiceRow<String>(
                  title: '音乐质量',
                  icon: SfSymbols.waveform,
                  value: _s.s('play.quality', '极高'),
                  items: const [
                    (value: '标准', label: '标准 · 128 kbps'),
                    (value: '较高', label: '较高 · 192 kbps'),
                    (value: '极高', label: '极高 · 320 kbps'),
                    (value: '无损', label: '无损 · FLAC'),
                    (value: 'Hi-Res', label: 'Hi-Res · 高解析度'),
                    (value: '超清母带', label: '超清母带 · 192 kHz'),
                  ],
                  onSelected: (v) => _s.set('play.quality', v),
                ),
                MeiChoiceRow<String>(
                  title: '音频输出',
                  icon: SfSymbols.speakerWave2Fill,
                  value: _s.s('play.audioOutput', 'audiotrack'),
                  items: const [
                    (value: 'audiotrack', label: 'AudioTrack（默认）'),
                    (value: 'aaudio', label: 'AAudio'),
                    (value: 'opensles', label: 'OpenSL ES'),
                    (value: 'usb', label: 'USB 位完美'),
                  ],
                  onSelected: (v) => _s.set('play.audioOutput', v),
                ),
              ],
            ),
            MeiGroup(
              title: '通知栏控制',
              children: [
                MeiChoiceRow<String>(
                  title: '左侧按钮',
                  icon: SfSymbols.backwardFill,
                  value: leftAction,
                  items: actions,
                  onSelected: (v) => _s.set('play.notifLeft', v),
                ),
                MeiChoiceRow<String>(
                  title: '右侧按钮',
                  icon: SfSymbols.forwardFill,
                  value: rightAction,
                  items: actions,
                  onSelected: (v) => _s.set('play.notifRight', v),
                ),
                if (leftAction == 'floating' || rightAction == 'floating')
                  MeiRow(
                    title: '后台开启悬浮歌词',
                    subtitle: '在系统设置中允许“显示在其他应用的上层”，即可从通知栏直接开启悬浮歌词。',
                    icon: SfSymbols.line3HorizontalDecrease,
                    trailing: Text(
                      '去允许',
                      style: TextStyle(
                        fontFamily: T.font,
                        fontSize: 15,
                        color: T.accentOf(context),
                      ),
                    ),
                    onTap: () => showInfoDialog(
                      context,
                      title: '后台开启悬浮歌词',
                      message: '请前往系统设置，允许 MeiloX 显示在其他应用的上层。',
                    ),
                    showDisclosure: false,
                  ),
              ],
            ),
            MeiGroup(
              title: '自动混音',
              children: [
                MeiToggle(
                  title: '启用自动混音',
                  icon: SfSymbols.waveformPath,
                  value: autoMix,
                  onChanged: (v) => _s.set('play.automix', v),
                ),
              ],
            ),
            if (autoMix) ...[
              MeiGroup(
                children: [
                  MeiSegmentedRow<String>(
                    title: '混音方式',
                    icon: SfSymbols.waveformPath,
                    items: const [
                      (value: 'smart', label: '智能混音'),
                      (value: 'fixed', label: '固定交叉淡化'),
                    ],
                    selected: _s.s('play.automixMode', 'smart'),
                    onSelected: (v) => _s.set('play.automixMode', v),
                  ),
                  MeiSliderRow(
                    title: '交叉淡化 · ${_s.d('play.automixDuration', 8).round()} 秒',
                    icon: SfSymbols.clock,
                    value: _s.d('play.automixDuration', 8),
                    min: 3,
                    max: 20,
                    divisions: 17,
                    valueLabel: (v) => '${v.round()} 秒',
                    onChanged: (v) => _s.set('play.automixDuration', v.roundToDouble()),
                  ),
                  MeiSegmentedRow<String>(
                    title: '淡化曲线',
                    icon: SfSymbols.chartBarXaxis,
                    items: const [
                      (value: 'equal', label: '等功率'),
                      (value: 'smooth', label: '平滑'),
                      (value: 'linear', label: '线性'),
                    ],
                    selected: _s.s('play.fadeCurve', 'equal'),
                    onSelected: (v) => _s.set('play.fadeCurve', v),
                  ),
                  MeiSegmentedRow<int>(
                    title: '过渡小节',
                    icon: SfSymbols.musicNote,
                    items: const [
                      (value: 4, label: '4 小节'),
                      (value: 8, label: '8 小节'),
                      (value: 16, label: '16 小节'),
                    ],
                    selected: _s.i('play.transitionBars', 8),
                    onSelected: (v) => _s.set('play.transitionBars', v),
                  ),
                  MeiSegmentedRow<int>(
                    title: '结尾处理',
                    icon: SfSymbols.square,
                    items: const [
                      (value: 0, label: '播放到结尾'),
                      (value: 2, label: '提前 2 小节'),
                      (value: 4, label: '提前 4 小节'),
                      (value: 8, label: '提前 8 小节'),
                    ],
                    selected: _s.i('play.tailBars', 0),
                    onSelected: (v) => _s.set('play.tailBars', v),
                  ),
                  MeiToggle(
                    title: '速度匹配',
                    icon: SfSymbols.gaugeWithDotsNeedle33percent,
                    value: tempoMatching,
                    onChanged: (v) => _s.set('play.tempoMatching', v),
                  ),
                  if (tempoMatching)
                    MeiSliderRow(
                      title: '最大速度调整 · ${_s.d('play.maxTempo', 8).round()}%',
                      icon: SfSymbols.gaugeWithDotsNeedle33percent,
                      value: _s.d('play.maxTempo', 8),
                      min: 2,
                      max: 20,
                      divisions: 18,
                      valueLabel: (v) => '±${v.round()}%',
                      onChanged: (v) => _s.set('play.maxTempo', v.roundToDouble()),
                    ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// setting/equalizer — 10 段均衡器
// ---------------------------------------------------------------------------
