part of '../setting_more_pages.dart';

class LyricsSettingsPage extends StatelessWidget {
  const LyricsSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) {
        const weights = [100, 200, 300, 400, 500, 600, 700, 800, 900];
        List<({int value, String label})> weightItems() => [
              for (final w in weights) (value: w, label: '$w'),
            ];
        return GlassListPage(
          title: '歌词',
          children: (context, collapse) => [
            MeiGroup(
              title: '内容',
              children: [
                MeiToggle(
                  title: '翻译歌词',
                  icon: SfSymbols.textRectangle,
                  value: _s.b('lyrics.translation', true),
                  onChanged: (v) => _s.set('lyrics.translation', v),
                ),
                MeiToggle(
                  title: '罗马音',
                  icon: SfSymbols.character,
                  value: _s.b('lyrics.romanization', true),
                  onChanged: (v) => _s.set('lyrics.romanization', v),
                ),
              ],
            ),
            MeiGroup(
              title: '歌词字体',
              children: [
                MeiChoiceRow<int>(
                  title: '主歌词字重',
                  icon: SfSymbols.bold,
                  value: _s.i('lyrics.primaryWeight', 700),
                  items: weightItems(),
                  onSelected: (v) => _s.set('lyrics.primaryWeight', v),
                ),
                MeiSliderRow(
                  title: '主歌词大小',
                  icon: SfSymbols.textformatSize,
                  value: _s.d('lyrics.primarySize', 28),
                  min: 16,
                  max: 48,
                  divisions: 32,
                  valueLabel: (v) => v.round().toString(),
                  onChanged: (v) => _s.set('lyrics.primarySize', v),
                ),
                MeiChoiceRow<int>(
                  title: '翻译歌词字重',
                  icon: SfSymbols.bold,
                  value: _s.i('lyrics.secondaryWeight', 700),
                  items: weightItems(),
                  onSelected: (v) => _s.set('lyrics.secondaryWeight', v),
                ),
                MeiSliderRow(
                  title: '翻译歌词大小',
                  icon: SfSymbols.textformatSize,
                  value: _s.d('lyrics.secondarySize', 18),
                  min: 16,
                  max: 36,
                  divisions: 20,
                  valueLabel: (v) => v.round().toString(),
                  onChanged: (v) => _s.set('lyrics.secondarySize', v),
                ),
              ],
            ),
            MeiGroup(
              title: '动画',
              children: [
                MeiToggle(
                  title: '焦点行发光',
                  icon: SfSymbols.sunMax,
                  value: _s.b('lyrics.glow', true),
                  onChanged: (v) => _s.set('lyrics.glow', v),
                ),
                MeiToggle(
                  title: '焦点行升起',
                  icon: SfSymbols.arrowUpCircleFill,
                  value: _s.b('lyrics.lift', true),
                  onChanged: (v) => _s.set('lyrics.lift', v),
                ),
                MeiToggle(
                  title: '长音强调',
                  icon: SfSymbols.waveform,
                  value: _s.b('lyrics.longTone', true),
                  onChanged: (v) => _s.set('lyrics.longTone', v),
                ),
              ],
            ),
            MeiGroup(
              title: '外部设备',
              children: [
                MeiToggle(
                  title: '外部设备蓝牙歌词',
                  icon: SfSymbols.dotRadiowavesLeftAndRight,
                  value: _s.b('lyrics.btLyrics', true),
                  onChanged: (v) => _s.set('lyrics.btLyrics', v),
                ),
              ],
            ),
            MeiGroup(
              title: '歌词共享',
              footer: '支持 Lyricon Provider、SuperLyricApi 和 ColorOS Live Lyrics Bridge 接口。',
              children: [
                MeiToggle(
                  title: '启用歌词共享',
                  icon: SfSymbols.squareAndArrowUp,
                  value: _s.b('lyrics.systemLyrics', true),
                  onChanged: (v) => _s.set('lyrics.systemLyrics', v),
                ),
              ],
            ),
            MeiGroup(
              title: '悬浮窗歌词',
              footer: '播放歌曲后，在更多操作中轻点“悬浮窗歌词”即可开启；画中画支持上一首、播放/暂停和下一首。',
              children: [
                MeiToggle(
                  title: '显示翻译',
                  icon: SfSymbols.textRectangle,
                  value: _s.b('lyrics.floatingTranslation', true),
                  onChanged: (v) => _s.set('lyrics.floatingTranslation', v),
                ),
                MeiToggle(
                  title: '显示下一句',
                  icon: SfSymbols.forwardFill,
                  value: _s.b('lyrics.floatingNext', true),
                  onChanged: (v) => _s.set('lyrics.floatingNext', v),
                ),
                MeiSliderRow(
                  title: '歌词大小',
                  icon: SfSymbols.textformatSize,
                  value: _s.d('lyrics.floatingSize', 20),
                  min: 12,
                  max: 32,
                  divisions: 20,
                  valueLabel: (v) => v.round().toString(),
                  onChanged: (v) => _s.set('lyrics.floatingSize', v),
                ),
              ],
            ),
            MeiGroup(
              children: [
                MeiToggle(
                  title: '魅族状态栏歌词',
                  icon: SfSymbols.textformatSize,
                  value: _s.b('lyrics.flyme', false),
                  onChanged: (v) async {
                    if (v) {
                      await showInfoDialog(
                        context,
                        title: '魅族状态栏歌词',
                        message: '检测到当前系统非Flyme，可能无法正确显示状态栏歌词。',
                        confirm: 'ok',
                      );
                    }
                    _s.set('lyrics.flyme', v);
                  },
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
// setting/play — 播放
// ---------------------------------------------------------------------------
