part of '../library_extra_pages.dart';

class PodcastsPage extends StatefulWidget {
  const PodcastsPage({super.key});

  @override
  State<PodcastsPage> createState() => _PodcastsPageState();
}

class _PodcastsPageState extends State<PodcastsPage> {
  int _tab = 0;
  int _category = 0;
  static const _categories = ['全部', '音乐', '知识', '故事', '生活', '文化', '科技'];

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) => GlassListPage(
        title: '播客',
        verticalSpacing: 0,
        children: (context, collapse) => [
          Padding(
            padding: const EdgeInsets.fromLTRB(T.pageH, 8, T.pageH, 8),
            child: GlassSegmentedControl(
              segments: const [
                GlassSegment(label: '发现'),
                GlassSegment(label: '我的订阅'),
              ],
              selectedIndex: _tab,
              onSegmentSelected: (i) => setState(() => _tab = i),
            ),
          ),
          if (_tab == 0) ...[
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: T.pageH),
                itemCount: _categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => MeiChip(
                  label: _categories[i],
                  selected: _category == i,
                  onTap: () => setState(() => _category = i),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(T.pageH, 18, T.pageH, 4),
              child: Text(_category == 0 ? '为你推荐' : '分类播客',
                  style: T.sectionOf(context).copyWith(fontSize: 20)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 6),
              child: MeiCard(
                padding: const EdgeInsets.symmetric(vertical: 44),
                child: Column(
                  children: [
                    SfIcon(SfSymbols.dotRadiowavesLeftAndRight,
                        size: 40, color: T.tertiaryOf(context)),
                    const SizedBox(height: 10),
                    Text('暂无推荐内容', style: T.rowSubtitleOf(context)),
                    const SizedBox(height: 12),
                    MeiButton(
                      icon: SfIcon(SfSymbols.arrowClockwise,
                          size: 18, color: T.contentOf(context)),
                      label: '重试',
                      onTap: () => setState(() {}),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(T.pageH, 8, T.pageH, 4),
              child: Text('精选播客', style: T.sectionOf(context).copyWith(fontSize: 20)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 6),
              child: MeiCard(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Text('暂无精选播客', style: T.rowSubtitleOf(context)),
                ),
              ),
            ),
          ] else ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(T.pageH, 18, T.pageH, 8),
              child: MeiCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    SfIcon(SfSymbols.dotRadiowavesLeftAndRight,
                        size: 40, color: T.tertiaryOf(context)),
                    const SizedBox(height: 10),
                    Text('登录后查看订阅', style: T.songTitleOf(context).copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text('播客订阅将与网易云音乐账号同步。',
                        textAlign: TextAlign.center, style: T.rowSubtitleOf(context)),
                    const SizedBox(height: 14),
                    MeiButton(
                      icon: SfIcon(SfSymbols.personFill,
                          size: 18, color: T.contentOf(context)),
                      label: '登录',
                      onTap: () => go(context, 'account/login'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// podcast — 播客详情
// ---------------------------------------------------------------------------
