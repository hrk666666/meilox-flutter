part of '../setting_more_pages.dart';

class DownloadSettingsPage extends StatelessWidget {
  const DownloadSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) {
        final autoCache = _s.b('download.autoCache', true);
        const qualities = ['标准', '较高', '极高', '无损'];
        return GlassListPage(
          title: '下载设置',
          children: (context, collapse) => [
            MeiGroup(
              title: '存储',
              children: [
                MeiFieldRow(
                  title: '保存位置',
                  controller: TextEditingController(
                    text: _s.s('download.path', '/storage/emulated/0/Music/Mei'),
                  ),
                  hint: '下载目录',
                ),
              ],
            ),
            MeiGroup(
              title: '下载音质',
              children: [
                for (final q in qualities)
                  MeiCheckRow(
                    title: q,
                    selected: _s.s('download.quality', '极高') == q,
                    onTap: () => _s.set('download.quality', q),
                  ),
              ],
            ),
            MeiGroup(
              title: '自动缓存',
              children: [
                MeiToggle(
                  title: '自动缓存',
                  icon: SfSymbols.arrowDown,
                  value: autoCache,
                  onChanged: (v) => _s.set('download.autoCache', v),
                ),
                if (autoCache) ...[
                  MeiToggle(
                    title: '按播放次数自动缓存',
                    description: '歌曲成功开始播放达到所选次数时自动下载；已下载和正在下载的歌曲不会重复处理。',
                    icon: SfSymbols.repeat,
                    value: _s.b('download.autoByCount', true),
                    onChanged: (v) => _s.set('download.autoByCount', v),
                  ),
                  MeiRow(
                    title: '触发次数',
                    icon: SfSymbols.numberSign,
                    showDisclosure: false,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${_s.i('download.threshold', 3)} 次',
                            style: T.detailOf(context)),
                        const SizedBox(width: 8),
                        GlassStepper(
                          value: _s.i('download.threshold', 3).toDouble(),
                          min: 1,
                          max: 100,
                          onChanged: (v) =>
                              _s.set('download.threshold', v.round()),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            if (autoCache)
              MeiGroup(
                title: '自动缓存音质',
                children: [
                  for (final q in qualities)
                    MeiCheckRow(
                      title: q,
                      selected: _s.s('download.autoQuality', '极高') == q,
                      onTap: () => _s.set('download.autoQuality', q),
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
// setting/storage — 存储管理
// ---------------------------------------------------------------------------
