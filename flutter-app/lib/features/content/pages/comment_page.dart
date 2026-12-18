part of '../content_pages.dart';

class CommentPage extends StatefulWidget {
  const CommentPage({super.key});

  @override
  State<CommentPage> createState() => _CommentPageState();
}

class _CommentPageState extends State<CommentPage> {
  bool _hot = true;
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '评论',
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH, 6, T.pageH, 4),
          child: GlassSegmentedControl(
            segments: const [
              GlassSegment(label: '最热'),
              GlassSegment(label: '最新'),
            ],
            selectedIndex: _hot ? 0 : 1,
            onSegmentSelected: (i) => setState(() => _hot = i == 0),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH, 10, T.pageH, 4),
          child: GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            children: [
              const GlassListTile(
                title: Text('暂无评论'),
                subtitle: Text('登录后可查看和发表评论。'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH, 10, T.pageH, 0),
          child: Row(
            children: [
              Expanded(
                child: GlassTextField(
                  surfaceStyle: GlassSurfaceStyle.solid,
                  controller: _controller,
                  placeholder: '登录后发表评论',
                ),
              ),
              const SizedBox(width: 8),
              MeiButton(
                icon: SfIcon(
                  SfSymbols.personFill,
                  size: 16,
                  color: T.contentOf(context),
                ),
                label: '登录',
                onTap: () => go(context, 'account/login'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// song_wiki — 歌曲百科
// ---------------------------------------------------------------------------
