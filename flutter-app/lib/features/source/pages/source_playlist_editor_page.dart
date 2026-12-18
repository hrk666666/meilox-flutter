part of '../source_pages.dart';

class SourcePlaylistEditorPage extends StatefulWidget {
  const SourcePlaylistEditorPage({super.key, this.edit = false});
  final bool edit;

  @override
  State<SourcePlaylistEditorPage> createState() =>
      _SourcePlaylistEditorPageState();
}

class _SourcePlaylistEditorPageState extends State<SourcePlaylistEditorPage> {
  late final TextEditingController _name = TextEditingController(
    text: widget.edit ? _s.s('source.editPlaylistName', '') : '',
  );
  late final TextEditingController _desc = TextEditingController(
    text: widget.edit ? _s.s('source.editPlaylistDesc', '') : '',
  );
  bool _busy = false;

  bool get _loggedIn => _s.b('account.loggedIn', false);

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _name.text.trim();
    if (title.isEmpty || _busy) return;
    if (!_loggedIn) {
      go(context, 'account/login');
      return;
    }
    setState(() => _busy = true);
    try {
      if (widget.edit) {
        await NeteaseCollectionService.instance.updatePlaylist(
          playlistId: _s.i('source.editPlaylistId', 0),
          title: title,
          description: _desc.text.trim(),
        );
      } else {
        await NeteaseCollectionService.instance.createPlaylist(
          title: title,
          description: _desc.text.trim(),
        );
      }
      if (!mounted) return;
      Navigator.of(context).maybePop();
    } on NeteaseCollectionException catch (e) {
      if (!mounted) return;
      showInfoDialog(context, title: '操作失败', message: e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // SourcePlaylistEditorScreen: one grouped list (歌单名称 / 简介) and a
    // header save action; failures surface as an "操作失败" alert.
    return GlassListPage(
      title: widget.edit ? '编辑歌单' : '新建歌单',
      actions: [
        MeiIconAction(
          icon: SfIcon(
            SfSymbols.checkmark,
            size: 22,
            color: T.contentOf(context),
          ),
          label: '保存',
          onTap: _busy ? null : _save,
        ),
      ],
      children: (context, collapse) => [
        MeiGroup(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: GlassTextField(
                surfaceStyle: GlassSurfaceStyle.solid,
                controller: _name,
                placeholder: '歌单名称',
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: GlassTextField(
                surfaceStyle: GlassSurfaceStyle.solid,
                controller: _desc,
                placeholder: '简介',
                maxLines: 3,
              ),
            ),
          ],
        ),
        if (!_loggedIn)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: T.pageH,
              vertical: 8,
            ),
            child: MeiRow(
              title: '登录后才能保存歌单',
              showDisclosure: true,
              onTap: () => go(context, 'account/login'),
            ),
          ),
        if (_busy)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CupertinoActivityIndicator()),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// source/playlist/picker — 选择歌单
// ---------------------------------------------------------------------------
