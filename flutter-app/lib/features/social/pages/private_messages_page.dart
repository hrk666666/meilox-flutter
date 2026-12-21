part of '../social_pages.dart';

class PrivateMessagesPage extends StatelessWidget {
  const PrivateMessagesPage({super.key});

  @override
  Widget build(BuildContext context) =>
      const _MessageDirectory(official: false);
}

class _MessageDirectory extends StatefulWidget {
  const _MessageDirectory({required this.official});
  final bool official;

  @override
  State<_MessageDirectory> createState() => _MessageDirectoryState();
}

class _MessageDirectoryState extends State<_MessageDirectory> {
  final _rows = <Map<String, dynamic>>[];
  String _cookie = '';
  int _offset = 0;
  int? _before;
  int _generation = 0;
  bool _loading = false;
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
    super.dispose();
  }

  void _sessionChanged() {
    final current = _s.s('account.cookie', '');
    if (current == _cookie) return;
    _cookie = current;
    _rows.clear();
    _load(reset: true);
  }

  Future<void> _load({required bool reset}) async {
    if (!reset && (_loading || !_more)) return;
    final generation = ++_generation;
    final offset = reset ? 0 : _offset;
    final before = reset ? null : _before;
    setState(() {
      _loading = _cookie.isNotEmpty;
      _failed = false;
    });
    if (!_loading) return;
    try {
      final result = await _messageFeature(
        widget.official ? 'officialConversations' : 'privateConversations',
        {
          'limit': 30,
          if (widget.official) 'before': before ?? 0 else 'offset': offset,
        },
      );
      if (!mounted || generation != _generation) return;
      final map = result is Map ? result : null;
      final rows = _messageRows(
        widget.official ? (map?['conversations']) : result,
      );
      final nextTime = (map?['nextTime'] as num?)?.toInt();
      setState(() {
        if (reset) _rows.clear();
        final ids = _rows.map((row) => row['id']).toSet();
        _rows.addAll(rows.where((row) => ids.add(row['id'])));
        _offset = offset + rows.length;
        _before = nextTime;
        _more = widget.official
            ? (map?['hasMore'] == true) &&
                  nextTime != null &&
                  nextTime > 0 &&
                  nextTime != before
            : rows.length == 30;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final userId = _s.s('account.accountId', '');
    final title = widget.official ? '官方号消息' : '私信';
    return GlassListPage(
      title: title,
      onRefresh: _cookie.isEmpty ? null : () => _load(reset: true),
      actions: [
        if (!widget.official)
          MeiIconAction(
            icon: const SfIcon(SfSymbols.person2Badge, size: 18),
            label: '发起私信',
            onTap: () => go(
              context,
              _cookie.isEmpty ? 'account/login' : 'message_contacts',
            ),
          ),
        MeiIconAction(
          icon: const SfIcon(SfSymbols.arrowClockwise, size: 18),
          label: '刷新',
          onTap: _cookie.isEmpty || _loading ? null : () => _load(reset: true),
        ),
      ],
      children: (context, collapse) => [
        if (_cookie.isEmpty)
          MeiGroup(
            children: [
              MeiRow(
                title: '登录后查看$title',
                icon: SfSymbols.personFill,
                onTap: () => go(context, 'account/login'),
              ),
            ],
          )
        else if (_rows.isNotEmpty)
          MeiGroup(
            children: [
              for (final row in _rows)
                if (row['isOfficialGroup'] != true)
                  _conversationRow(context, row, userId),
            ],
          ),
        if (!widget.official)
          MeiGroup(
            children: [
              MeiRow(
                title: '官方号消息',
                icon: SfSymbols.message,
                onTap: () => go(context, 'official_messages'),
              ),
            ],
          ),
        if (_loading)
          const MeiStateView(kind: MeiStateKind.loading)
        else if (_failed)
          MeiStateView(
            kind: MeiStateKind.error,
            message: '加载失败',
            onRetry: () => _load(reset: true),
          )
        else if (_more)
          Center(
            child: MeiButton(label: '加载更多', onTap: () => _load(reset: false)),
          )
        else if (_cookie.isNotEmpty && _rows.isEmpty)
          const MeiStateView(kind: MeiStateKind.empty, message: '暂无会话'),
      ],
    );
  }

  Widget _conversationRow(
    BuildContext context,
    Map<String, dynamic> row,
    String self,
  ) {
    final from = MessagePeer.fromSource(
      row['fromUser'],
      official: widget.official,
    );
    final to = MessagePeer.fromSource(row['toUser'], official: widget.official);
    final peer = from?.id.toString() == self ? to : from ?? to;
    if (peer == null) return const SizedBox.shrink();
    final unread = row['unreadCount'];
    return MeiRow(
      title: peer.name,
      subtitle: row['summary']?.toString(),
      leading: _messageAvatar(peer),
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            _messageTime(row['lastMessageTime']),
            style: T.rowSubtitleOf(context),
          ),
          if (unread is num && unread > 0)
            Text(
              '$unread',
              style: T
                  .rowSubtitleOf(context)
                  .copyWith(color: T.accentOf(context)),
            ),
        ],
      ),
      showDisclosure: false,
      onTap: () => goWith(context, 'private_message', peer),
    );
  }
}
