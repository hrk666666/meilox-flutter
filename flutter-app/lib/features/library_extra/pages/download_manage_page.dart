part of '../library_extra_pages.dart';

class DownloadManagePage extends StatefulWidget {
  const DownloadManagePage({super.key});

  @override
  State<DownloadManagePage> createState() => _DownloadManagePageState();
}

class _DownloadManagePageState extends State<DownloadManagePage> {
  int _filter = 0;
  static const _filters = ['全部', '进行中', '已暂停', '已完成', '失败'];

  @override
  void initState() {
    super.initState();
    DownloadService.I.restore();
  }

  static bool _matches(DownloadTask task, int filter) {
    switch (filter) {
      case 1:
        return task.status == DownloadStatus.queued ||
            task.status == DownloadStatus.downloading;
      case 2:
        return task.status == DownloadStatus.paused;
      case 3:
        return task.status == DownloadStatus.done;
      case 4:
        return task.status == DownloadStatus.failed;
      default:
        return true;
    }
  }

  static String _statusText(DownloadTask task) {
    switch (task.status) {
      case DownloadStatus.queued:
        return '等待中';
      case DownloadStatus.downloading:
        return '${(task.progress * 100).round()}%';
      case DownloadStatus.paused:
        return '已暂停';
      case DownloadStatus.done:
        return '已完成';
      case DownloadStatus.failed:
        return task.error ?? '下载失败';
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '下载管理',
      actions: [
        MeiIconAction(
          icon: SfIcon(SfSymbols.trash, size: 18, color: T.contentOf(context)),
          label: '清空下载',
          onTap: () async {
            final ok = await showConfirmDialog(
              context,
              title: '清空下载',
              message: '将清除已完成和失败的下载记录（已保存的文件保留）。',
              destructive: true,
              confirm: '清空',
            );
            if (!ok) return;
            final removed = DownloadService.I.clearFinished();
            if (!context.mounted) return;
            showInfoDialog(
              context,
              title: '清空下载',
              message: removed == 0 ? '没有可清除的记录。' : '已清除 $removed 条记录。',
            );
          },
        ),
      ],
      verticalSpacing: 0,
      children: (context, collapse) => [
        ValueListenableBuilder<List<DownloadTask>>(
          valueListenable: DownloadService.I.tasks,
          builder: (context, tasks, _) {
            final shown = <DownloadTask>[
              for (final task in tasks)
                if (_matches(task, _filter)) task,
            ];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(T.pageH, 10, T.pageH, 4),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (var i = 0; i < _filters.length; i++) ...[
                          MeiChip(
                            label:
                                '${_filters[i]} ${tasks.where((t) => _matches(t, i)).length}',
                            selected: _filter == i,
                            onTap: () => setState(() => _filter = i),
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                ),
                if (shown.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: T.pageH,
                      vertical: 12,
                    ),
                    child: MeiCard(
                      padding: const EdgeInsets.symmetric(vertical: 52),
                      child: Column(
                        children: [
                          SfIcon(
                            SfSymbols.arrowDownCircle,
                            size: 46,
                            color: T.tertiaryOf(context),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '没有${_filters[_filter]}任务',
                            style: T.rowSubtitleOf(context),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: T.pageH,
                      vertical: 12,
                    ),
                    child: GlassGroupedSection(
                      surfaceStyle: GlassSurfaceStyle.solid,
                      children: [
                        for (final task in shown)
                          MeiRow(
                            title: task.title,
                            subtitle: [
                              if (task.artist.isNotEmpty) task.artist,
                              task.quality,
                            ].join(' · '),
                            detail: _statusText(task),
                            showDisclosure: false,
                            onTap: task.status == DownloadStatus.failed
                                ? () => DownloadService.I.retry(task.id)
                                : null,
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH, 0, T.pageH, 20),
          child: GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            children: [
              MeiRow(
                title: '下载设置',
                icon: SfSymbols.gear,
                onTap: () => go(context, 'setting/download'),
              ),
              MeiRow(
                title: '存储管理',
                icon: SfSymbols.folder,
                onTap: () => go(context, 'setting/storage'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
