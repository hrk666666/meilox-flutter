part of '../library_extra_pages.dart';

class LocalMusicPage extends StatefulWidget {
  const LocalMusicPage({super.key});

  @override
  State<LocalMusicPage> createState() => _LocalMusicPageState();
}

class _LocalMusicPageState extends State<LocalMusicPage> {
  bool _scanning = false;

  Future<void> _scan() async {
    if (_scanning) return;
    setState(() => _scanning = true);
    try {
      if (await LocalAudioLibrary.scan() && mounted) {
        GlassToast.show(context, message: '扫描完成');
      }
    } on PlatformException catch (error) {
      if (mounted) {
        GlassToast.show(
          context,
          message: error.code == 'permission_denied' ? '请允许访问设备上的音频' : '扫描失败',
        );
      }
    } catch (_) {
      if (mounted) GlassToast.show(context, message: '扫描失败');
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = LocalAudioLibrary.tracks.length;
    return GlassListPage(
      title: '本地音乐',
      actions: [
        MeiIconAction(
          icon: const SfIcon(SfSymbols.magnifyingglass, size: 18),
          label: '扫描',
          onTap: _scanning ? null : _scan,
        ),
      ],
      children: (context, collapse) => [
        if (_scanning)
          const MeiStateView(kind: MeiStateKind.loading, message: '正在扫描本地音乐')
        else if (count == 0)
          MeiGroup(
            children: [
              MeiRow(
                title: '扫描本地音乐',
                subtitle: '还没有本地歌曲',
                icon: SfSymbols.folder,
                onTap: _scan,
              ),
            ],
          ),
        MeiGroup(
          title: '媒体库',
          children: [
            MeiRow(
              title: '全部歌曲',
              detail: '$count 首',
              icon: SfSymbols.musicNoteList,
              onTap: () => go(context, 'local_songs'),
            ),
            MeiRow(
              title: '下载管理',
              icon: SfSymbols.arrowDownCircleFill,
              onTap: () => go(context, 'download_manage'),
            ),
          ],
        ),
      ],
    );
  }
}
