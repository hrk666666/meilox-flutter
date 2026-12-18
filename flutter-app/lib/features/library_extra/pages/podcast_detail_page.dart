part of '../library_extra_pages.dart';

class PodcastDetailPage extends StatefulWidget {
  const PodcastDetailPage({super.key});

  @override
  State<PodcastDetailPage> createState() => _PodcastDetailPageState();
}

class _PodcastDetailPageState extends State<PodcastDetailPage> {
  bool _subscribed = false;

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '播客详情',
      actions: [
        MeiIconAction(
          icon: SfIcon(SfSymbols.arrowClockwise,
              size: 18, color: T.contentOf(context)),
          label: '刷新',
          onTap: () => setState(() {}),
        ),
      ],
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH, 8, T.pageH, 8),
          child: Row(
            children: [
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: T.systemGray5Of(context),
                ),
                alignment: Alignment.center,
                child: SfIcon(SfSymbols.dotRadiowavesLeftAndRight,
                    size: 44, color: T.tertiaryOf(context)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('播客节目', style: T.sectionOf(context).copyWith(fontSize: 20)),
                    const SizedBox(height: 4),
                    Text('0 期节目', style: T.rowSubtitleOf(context)),
                    const SizedBox(height: 10),
                    MeiButton(
                      icon: SfIcon(
                        _subscribed ? SfSymbols.checkmark : SfSymbols.plus,
                        size: 16,
                        color: T.contentOf(context),
                      ),
                      label: _subscribed ? '已订阅' : '订阅',
                      onTap: () => setState(() => _subscribed = !_subscribed),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const MeiGroup(
          title: '节目',
          children: [
            MeiRow(title: '暂无节目', subtitle: '节目加载失败或播客暂未发布单集。', showDisclosure: false),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// cloud_music — 云盘
// ---------------------------------------------------------------------------
