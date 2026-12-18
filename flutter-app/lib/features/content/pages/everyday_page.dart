part of '../content_pages.dart';

class EverydayPage extends StatefulWidget {
  const EverydayPage({super.key});

  @override
  State<EverydayPage> createState() => _EverydayPageState();
}

class _EverydayPageState extends State<EverydayPage> {
  late Future<LoadState<List<Track>>> _future = _repo.homeTracks();

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final date = '${now.month}月${now.day}日';
    return GlassListPage(
      title: '每日推荐',
      onRefresh: () async => setState(() => _future = _repo.homeTracks()),
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH, 4, T.pageH, 6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      date,
                      style: T.sectionOf(context).copyWith(fontSize: 24),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '根据你的音乐口味生成，每天 6:00 更新',
                      style: T.footerHintOf(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        FutureBuilder<LoadState<List<Track>>>(
          future: _future,
          builder: (context, snap) {
            final state = snap.data;
            if (state == null || state is LoadLoading) {
              return const MeiStateView(kind: MeiStateKind.loading);
            }
            if (state is LoadError<List<Track>>) {
              return MeiStateView(
                kind: MeiStateKind.error,
                message: state.message,
                onRetry: () => setState(() => _future = _repo.homeTracks()),
              );
            }
            final tracks = state is LoadData<List<Track>>
                ? state.value
                : <Track>[];
            if (tracks.isEmpty) {
              return const MeiStateView(
                kind: MeiStateKind.empty,
                message: '登录网易云音乐后查看每日推荐',
              );
            }
            return WeiGroupedTracks(tracks: tracks, numbered: true);
          },
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// history — 播放历史
// ---------------------------------------------------------------------------
