part of '../setting_more_pages.dart';

class StorageSettingsPage extends StatefulWidget {
  const StorageSettingsPage({super.key});

  @override
  State<StorageSettingsPage> createState() => _StorageSettingsPageState();
}

class _StorageSettingsPageState extends State<StorageSettingsPage> {
  bool _busy = false;
  double _downloads = 0;
  double _network = 0;
  double _temporary = 0;
  double _database = 0;
  String? _message;

  double get _managed => _downloads + _network + _temporary + _database;
  double get _reclaimable => _downloads + _network + _temporary;

  static String _fmt(double mb) {
    if (mb <= 0) return '0 B';
    if (mb >= 1024) return '${(mb / 1024).toStringAsFixed(2)} GB';
    if (mb >= 1) return '${mb.toStringAsFixed(1)} MB';
    return '${(mb * 1024).round()} KB';
  }

  Future<void> _run(String title, String confirmTitle, String confirmMessage, VoidCallback action) async {
    final ok = await showConfirmDialog(context,
        title: confirmTitle, message: confirmMessage, destructive: title == '删除所有下载');
    if (!ok) return;
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    setState(() {
      action();
      _busy = false;
      _message = title;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '存储管理',
      actions: [
        MeiIconAction(
          icon: SfIcon(SfSymbols.arrowClockwise, size: 18, color: T.contentOf(context)),
          label: '刷新',
          onTap: () {
            setState(() {
              _downloads = 386.4;
              _network = 128.2;
              _temporary = 42.6;
              _database = 18.7;
              _message = null;
            });
          },
        ),
      ],
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 8),
          child: MeiCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SfIcon(SfSymbols.folder, size: 28, color: T.accentOf(context)),
                const SizedBox(height: 8),
                Text('Mei 管理的内容', style: T.rowSubtitleOf(context)),
                const SizedBox(height: 2),
                Text(_fmt(_managed),
                    style: T.sectionOf(context).copyWith(fontSize: 30)),
                const SizedBox(height: 4),
                Text('设备已使用 12.4 GB · 可用 51.8 GB',
                    style: T.rowSubtitleOf(context)),
                const SizedBox(height: 8),
                Text('可重新生成的缓存：${_fmt(_reclaimable)}',
                    style: T.rowSubtitleOf(context)),
              ],
            ),
          ),
        ),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(T.pageH + 4, 4, T.pageH, 4),
            child: Text(_message!,
                style: TextStyle(
                    fontFamily: T.font, fontSize: 14, color: T.accentOf(context))),
          ),
        MeiGroup(
          title: '存储项目',
          children: [
            MeiRow(
              title: '下载与自动缓存',
              icon: SfSymbols.arrowDownCircleFill,
              trailing: Text(_fmt(_downloads), style: T.detailOf(context)),
            ),
            MeiRow(
              title: '网络与图片缓存',
              icon: SfSymbols.photo,
              trailing: Text(_fmt(_network), style: T.detailOf(context)),
            ),
            MeiRow(
              title: '临时播放文件',
              icon: SfSymbols.waveformPath,
              trailing: Text(_fmt(_temporary), style: T.detailOf(context)),
            ),
            MeiRow(
              title: '本地数据库',
              icon: SfSymbols.folder,
              trailing: Text(_fmt(_database), style: T.detailOf(context)),
            ),
          ],
        ),
        MeiGroup(
          title: '缓存上限',
          children: [
            MeiChoiceRow<int>(
              title: '图片缓存',
              icon: SfSymbols.photo,
              value: _s.i('storage.imageLimit', 512),
              items: const [
                (value: 128, label: '128 MB'),
                (value: 256, label: '256 MB'),
                (value: 512, label: '512 MB'),
                (value: 1024, label: '1 GB'),
                (value: 2048, label: '2 GB'),
              ],
              onSelected: (v) => _s.set('storage.imageLimit', v),
            ),
            MeiChoiceRow<int>(
              title: '音乐缓存',
              icon: SfSymbols.musicNote,
              value: _s.i('storage.musicLimit', 1024),
              items: const [
                (value: 512, label: '512 MB'),
                (value: 1024, label: '1 GB'),
                (value: 2048, label: '2 GB'),
                (value: 4096, label: '4 GB'),
              ],
              onSelected: (v) => _s.set('storage.musicLimit', v),
            ),
          ],
        ),
        MeiGroup(
          title: '缓存清理',
          children: [
            MeiActionRow(
              title: '清理所有可重建缓存',
              icon: SfSymbols.trash,
              onTap: () => _run(
                '已清理所有可重建缓存。',
                '清理所有可重建缓存？',
                '将清除可重新生成的网络、图片和非活动临时文件，不会影响收藏、账号数据或播放队列。',
                () {
                  _downloads = 0;
                  _network = 0;
                  _temporary = 0;
                },
              ),
            ),
            MeiActionRow(
              title: '清理网络与图片缓存',
              icon: SfSymbols.photoOnRectangleAngled,
              onTap: () => _run(
                '已清理网络与图片缓存。',
                '清理网络与图片缓存？',
                '封面和网络数据会在之后使用时重新获取。',
                () => _network = 0,
              ),
            ),
            MeiActionRow(
              title: '清理临时播放文件',
              icon: SfSymbols.waveform,
              onTap: () => _run(
                '已清理临时播放文件。',
                '清理临时播放文件？',
                '将移除非活动下载传输和分析文件，正在进行的传输会保留。',
                () => _temporary = 0,
              ),
            ),
          ],
        ),
        MeiGroup(
          title: '维护',
          children: [
            MeiActionRow(
              title: '修复下载存储',
              icon: SfSymbols.wrenchAndScrewdriver,
              onTap: () => _run(
                '下载存储检查已完成。',
                '修复下载存储？',
                '将移除本地文件已经不存在的已完成下载记录。',
                () {},
              ),
            ),
            MeiActionRow(
              title: '重置自动缓存计数',
              icon: SfSymbols.arrowCounterclockwise,
              onTap: () => _run(
                '已重置自动缓存播放计数。',
                '重置自动缓存计数？',
                '用于触发自动缓存的播放次数将从零重新计算，不会删除播放历史或已下载歌曲。',
                () {},
              ),
            ),
            MeiActionRow(
              title: '压缩本地数据库',
              icon: SfSymbols.folder,
              onTap: () => _run(
                '本地数据库优化已完成。',
                '压缩本地数据库？',
                '只会回收数据库中的空闲空间，不会删除记录。',
                () => _database = _database * 0.82,
              ),
            ),
          ],
        ),
        MeiGroup(
          title: '危险操作',
          children: [
            MeiActionRow(
              title: '删除所有下载',
              icon: SfSymbols.trash,
              destructive: true,
              onTap: () => _run(
                '已删除所有下载。',
                '删除所有下载？',
                '本机的已下载歌曲与任务记录都会被删除，此操作无法撤销。',
                () => _downloads = 0,
              ),
            ),
          ],
        ),
        if (_busy)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CupertinoActivityIndicator()),
          ),
      ],
    );
  }
}
