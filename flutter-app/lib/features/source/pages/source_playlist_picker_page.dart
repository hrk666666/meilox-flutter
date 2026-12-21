part of '../source_pages.dart';

class SourcePlaylistPickerPage extends StatefulWidget {
  const SourcePlaylistPickerPage({super.key, this.track});
  final Track? track;
  @override
  State<SourcePlaylistPickerPage> createState() =>
      _SourcePlaylistPickerPageState();
}

class _SourcePlaylistPickerPageState extends State<SourcePlaylistPickerPage> {
  late final track = widget.track ?? currentTrack.value;
  final playlists = <String, String>{};
  final service = NeteaseCollectionService.instance;
  String? selected, cursor;
  String query = '';
  bool loading = false, saving = false, failed = false;
  bool get loggedIn => _s.b('account.loggedIn', false);
  bool get supported => track.id > 0 && track.identity.providerId == 'netease';

  @override
  void initState() {
    super.initState();
    if (loggedIn && supported) _load();
  }

  Future<void> _load({bool append = false}) async {
    if (loading || saving || !loggedIn || !supported) return;
    setState(() {
      loading = true;
      failed = false;
      if (!append) {
        cursor = null;
        playlists.clear();
        selected = null;
      }
    });
    try {
      final page = await service.createdPlaylists(cursor: cursor);
      if (!mounted) return;
      playlists.addAll(page.playlists);
      cursor = page.cursor;
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _visit(String route) async {
    if (loading || saving) return;
    await Navigator.of(context).pushNamed(route);
    if (mounted) await _load();
  }

  Future<void> _save() async {
    final id = selected;
    if (id == null || saving || loading || !supported) return;
    setState(() => saving = true);
    try {
      await service.addTrack(id, track.id);
      if (!mounted) return;
      await showInfoDialog(
        context,
        title: '添加到歌单',
        message: '「${track.title}」已在「${playlists[id]}」中。',
      );
      if (mounted) Navigator.of(context).pop();
    } on NeteaseCollectionException catch (e) {
      if (mounted) showInfoDialog(context, title: '添加失败', message: e.message);
    } catch (_) {
      if (mounted) {
        showInfoDialog(context, title: '添加失败', message: '请检查网络和登录状态后重试。');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = playlists.entries.where(
      (e) => e.value.toLowerCase().contains(query),
    );
    return GlassListPage(
      title: '选择歌单',
      onRefresh: () => _load(),
      children: (context, collapse) => [
        if (!supported)
          const Center(child: Text('请选择可添加的歌曲'))
        else if (!loggedIn)
          MeiButton(label: '登录', onTap: () => _visit('account/login'))
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(T.pageH, 8, T.pageH, 4),
            child: MeiSearchBar(
              placeholder: '搜索歌单',
              onChanged: (v) => setState(() {
                query = v.trim().toLowerCase();
                if (!filtered.any((e) => e.key == selected)) selected = null;
              }),
            ),
          ),
          MeiGroup(
            children: [
              MeiRow(
                title: '新建歌单',
                icon: SfSymbols.plus,
                onTap: () => _visit('source/playlist/create'),
              ),
              for (final entry in filtered)
                MeiCheckRow(
                  title: entry.value,
                  selected: selected == entry.key,
                  onTap: () {
                    if (!saving) setState(() => selected = entry.key);
                  },
                ),
            ],
          ),
          if (loading)
            const Center(child: CupertinoActivityIndicator())
          else if (failed || cursor != null)
            MeiButton(
              label: failed ? '重试' : '加载更多',
              onTap: () => _load(append: true),
            )
          else if (filtered.isEmpty)
            Center(child: Text(query.isEmpty ? '暂无歌单' : '未找到歌单')),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: T.pageH,
              vertical: 8,
            ),
            child: MeiButton(
              icon: SfIcon(
                SfSymbols.checkmark,
                size: 18,
                color: T.contentOf(context),
              ),
              label: saving ? '添加中' : '添加到歌单',
              onTap: selected == null || loading || saving ? null : _save,
            ),
          ),
        ],
      ],
    );
  }
}
