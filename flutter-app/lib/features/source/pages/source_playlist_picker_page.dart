part of '../source_pages.dart';

class SourcePlaylistPickerPage extends StatefulWidget {
  const SourcePlaylistPickerPage({super.key});

  @override
  State<SourcePlaylistPickerPage> createState() => _SourcePlaylistPickerPageState();
}

class _SourcePlaylistPickerPageState extends State<SourcePlaylistPickerPage> {
  int _selected = -1;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    const playlists = ['我喜欢的音乐'];
    final filtered =
        playlists.where((p) => p.contains(_query)).toList();
    return GlassListPage(
      title: '选择歌单',
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH, 8, T.pageH, 4),
          child: MeiSearchBar(
            placeholder: '搜索歌单',
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        MeiGroup(
          children: [
            for (var i = 0; i < filtered.length; i++)
              MeiCheckRow(
                title: filtered[i],
                selected: _selected == i,
                onTap: () => setState(() => _selected = i),
              ),
            MeiRow(
              title: '新建歌单',
              icon: SfSymbols.plus,
              onTap: () => go(context, 'source/playlist/create'),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 8),
          child: MeiButton(
            icon: SfIcon(SfSymbols.checkmark,
                size: 18, color: T.contentOf(context)),
            label: '添加到歌单',
            onTap: () {
              if (_selected < 0) {
                showInfoDialog(context, title: '添加到歌单', message: '请先选择一个歌单。');
              } else {
                showInfoDialog(context,
                    title: '添加到歌单', message: '已添加到「${filtered[_selected]}」。');
                Navigator.of(context).maybePop();
              }
            },
          ),
        ),
      ],
    );
  }
}
