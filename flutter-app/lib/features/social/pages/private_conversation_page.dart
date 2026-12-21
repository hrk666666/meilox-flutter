part of '../social_pages.dart';

class PrivateConversationPage extends StatefulWidget {
  const PrivateConversationPage({super.key, this.peer});
  final MessagePeer? peer;

  @override
  State<PrivateConversationPage> createState() =>
      _PrivateConversationPageState();
}

class _PrivateConversationPageState extends State<PrivateConversationPage> {
  final _controller = TextEditingController();
  final _messages = <Map<String, dynamic>>[];
  String _cookie = '';
  int _generation = 0;
  int? _earliest;
  bool _loading = false;
  bool _sending = false;
  bool _failed = false;
  bool _more = false;

  @override
  void initState() {
    super.initState();
    _s.addListener(_sessionChanged);
    _sessionChanged();
  }

  @override
  void dispose() {
    _s.removeListener(_sessionChanged);
    _controller.dispose();
    super.dispose();
  }

  void _sessionChanged() {
    final cookie = _s.s('account.cookie', '');
    if (cookie == _cookie) return;
    _cookie = cookie;
    _messages.clear();
    _controller.clear();
    _earliest = null;
    _more = false;
    _sending = false;
    _load(older: false);
  }

  Future<void> _load({required bool older}) async {
    final peer = widget.peer;
    if (peer == null || (older && (_loading || !_more))) return;

    final generation = ++_generation;
    final before = older ? _earliest : null;
    setState(() {
      _loading = _cookie.isNotEmpty;
      _failed = false;
    });
    if (!_loading) return;
    try {
      final result = await _messageFeature('privateMessages', {
        'userId': peer.id,
        'before': before ?? 0,
        'limit': 30,
      });
      if (!mounted || generation != _generation) return;
      if (result is! List) throw const FormatException();
      final rows = _messageRows(result);
      setState(() {
        final ids = _messages.map((message) => message['id']).toSet();
        _messages.addAll(rows.where((message) => ids.add(message['id'])));
        _messages.sort((a, b) => _time(a).compareTo(_time(b)));
        final first = _messages.firstOrNull;
        final earliest = first == null ? null : _time(first);
        if (older || _earliest == null) {
          _more =
              rows.length == 30 &&
              earliest != null &&
              earliest > 0 &&
              (before == null || earliest < before);
        }
        _earliest = earliest;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  Future<void> _send() async {
    final peer = widget.peer;
    final text = _controller.text.trim();
    if (peer == null ||
        peer.official ||
        text.isEmpty ||
        _sending ||
        _cookie.isEmpty) {
      return;
    }
    if (text.characters.length > 5000) {
      GlassToast.show(context, message: '消息最多 5000 字');
      return;
    }
    final cookie = _cookie;
    setState(() => _sending = true);
    try {
      await _messageFeature('sendPrivateText', {
        'userIds': [peer.id],
        'message': text,
      });
      if (!mounted || cookie != _cookie) return;
      if (_controller.text.trim() == text) _controller.clear();
      await _load(older: false);
    } catch (_) {
      if (mounted && cookie == _cookie) {
        GlassToast.show(context, message: '发送失败');
      }
    } finally {
      if (mounted && cookie == _cookie) setState(() => _sending = false);
    }
  }

  int _time(Map<String, dynamic> row) => (row['time'] as num?)?.toInt() ?? 0;

  Future<void> _openResource(Map resource) async {
    final id = int.tryParse(resource['id'].toString());
    final kind = resource['kind']?.toString().toLowerCase();
    if (id == null) return;
    if (kind == 'playlist' || kind == 'album') {
      goWith(context, kind!, id);
      return;
    }
    if (kind != 'song') return;

    final cookie = _cookie;
    try {
      final tracks = await MusicRepository().client.songDetail([id]);
      if (!mounted || cookie != _cookie) return;
      if (tracks.isEmpty) throw StateError('没有可播放的内容');
      playTrack(tracks.first, autoplay: true);
    } catch (_) {
      if (mounted && cookie == _cookie) {
        GlassToast.show(context, message: '加载失败');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final peer = widget.peer;
    final compose = peer != null && !peer.official && _cookie.isNotEmpty;
    return CollapsingGlassPage(
      title: peer?.name ?? '会话',
      showsLargeTitle: false,
      bottomBar: compose ? _composer() : null,
      bodyBuilder: (context, controller, collapse) {
        final insets = MediaQuery.paddingOf(context);
        return ListView(
          controller: controller,
          reverse: true,
          padding: EdgeInsets.fromLTRB(
            16,
            compose ? insets.bottom + 70 : insets.bottom + 16,
            16,
            insets.top + T.toolbarH + 12,
          ),
          children: [
            for (var index = _messages.length - 1; index >= 0; index--) ...[
              _bubble(_messages[index], peer),
              if (index == 0 ||
                  _time(_messages[index]) - _time(_messages[index - 1]) >=
                      300000)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    _messageTime(_messages[index]['time'], showDate: true),
                    textAlign: TextAlign.center,
                    style: T.footerHintOf(context),
                  ),
                ),
            ],
            if (_loading)
              const MeiStateView(kind: MeiStateKind.loading)
            else if (_failed)
              MeiStateView(
                kind: MeiStateKind.error,
                message: '加载失败',
                onRetry: () => _load(older: _messages.isNotEmpty && _more),
              )
            else if (_more)
              Center(
                child: MeiButton(
                  label: '较早的消息',
                  onTap: () => _load(older: true),
                ),
              )
            else if (_messages.isEmpty)
              MeiStateView(
                kind: MeiStateKind.empty,
                message: peer == null ? '请选择会话' : '暂无消息',
              ),
          ],
        );
      },
    );
  }

  Widget _composer() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(
          children: [
            Expanded(
              child: GlassTextField(
                surfaceStyle: GlassSurfaceStyle.solid,
                controller: _controller,
                placeholder: '输入消息',
                onSubmitted: (_) => _send(),
              ),
            ),
            const SizedBox(width: 8),
            MeiButton(
              icon: const SfIcon(SfSymbols.paperplane, size: 16),
              label: '发送',
              onTap: _sending ? null : _send,
            ),
          ],
        ),
      ),
    );
  }

  Widget _bubble(Map<String, dynamic> row, MessagePeer? peer) {
    final from = row['fromUser'];
    final account = _s.s('account.accountId', '');
    final outgoing =
        from is Map &&
        (account.isEmpty
            ? from['id']?.toString() != peer?.id.toString()
            : from['id']?.toString() == account);
    final payload = row['payload'];
    final text = payload is Map ? payload['text']?.toString() ?? '' : '';
    final resource = payload is Map ? payload['resource'] : null;
    final contentColor = outgoing
        ? const Color(0xFFFFFFFF)
        : T.contentOf(context);
    return Align(
      alignment: outgoing ? Alignment.centerRight : Alignment.centerLeft,
      child: GlassContextMenu(
        enabled: text.isNotEmpty,
        actions: [
          GlassContextMenuAction(
            icon: const SfIcon(SfSymbols.documentOnDocument, size: 16),
            onPressed: () => Clipboard.setData(ClipboardData(text: text)),
            child: const Text('复制内容'),
          ),
        ],
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          constraints: const BoxConstraints(maxWidth: 300),
          decoration: BoxDecoration(
            color: outgoing
                ? const Color(0xFF269DFD)
                : T.systemGray5Of(context),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (text.isNotEmpty)
                Text(
                  text,
                  style: T.bodyOf(context).copyWith(color: contentColor),
                ),
              if (resource is Map)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _openResource(resource),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: Artwork(
                          palette: const Palette(
                            Color(0xFF6B788E),
                            Color(0xFF9DACBF),
                          ),
                          glyph: '',
                          imageUrl: resource['artworkUrl'] as String?,
                          radius: 6,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          resource['title']?.toString() ?? '',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: T
                              .bodyOf(context)
                              .copyWith(color: contentColor),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
