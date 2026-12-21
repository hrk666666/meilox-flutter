part of '../social_pages.dart';

class MessageContactsPage extends StatefulWidget {
  const MessageContactsPage({super.key});

  @override
  State<MessageContactsPage> createState() => _MessageContactsPageState();
}

class _MessageContactsPageState extends State<MessageContactsPage> {
  final _contacts = <MessagePeer>[];
  String _query = '';
  int _offset = 0;
  int _generation = 0;
  bool _more = false;
  bool _loading = false;
  bool _failed = false;
  String _account = '';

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
    final account = _s.s('account.cookie', '').isEmpty
        ? ''
        : _s.s('account.accountId', '');
    if (account == _account) return;
    _account = account;
    _contacts.clear();
    _load(reset: true);
  }

  Future<void> _load({required bool reset}) async {
    if (!reset && (_loading || !_more)) return;
    final generation = ++_generation;
    final offset = reset ? 0 : _offset;
    setState(() {
      _loading = _account.isNotEmpty;
      _failed = false;
    });
    if (!_loading) return;
    try {
      final result = await _messageFeature('messageContacts', {
        'userId': _account,
        'offset': offset,
        'pageSize': 50,
      });
      if (!mounted || generation != _generation) return;
      if (result is! Map) throw const FormatException();
      final peers = _messageRows(result['contacts'])
          .map(MessagePeer.fromSource)
          .nonNulls;
      final next = (result['nextOffset'] as num?)?.toInt() ?? offset;
      setState(() {
        if (reset) _contacts.clear();
        final seen = _contacts.map((peer) => peer.id).toSet();
        _contacts.addAll(peers.where((peer) => seen.add(peer.id)));
        _offset = next;
        _more = result['hasMore'] == true && next > offset;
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
    final contacts = _contacts
        .where((contact) => contact.name.toLowerCase().contains(_query))
        .toList();
    return GlassListPage(
      title: '联系人',
      onRefresh: _account.isEmpty ? null : () => _load(reset: true),
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: MeiSearchBar(
            placeholder: '搜索联系人',
            onChanged: (value) =>
                setState(() => _query = value.trim().toLowerCase()),
          ),
        ),
        if (_account.isEmpty)
          MeiGroup(
            children: [
              MeiRow(
                title: '登录后查看联系人',
                icon: SfSymbols.personFill,
                onTap: () => go(context, 'account/login'),
              ),
            ],
          )
        else if (contacts.isNotEmpty)
          MeiGroup(
            children: [
              for (final contact in contacts)
                MeiRow(
                  title: contact.name,
                  leading: _messageAvatar(contact),
                  onTap: () => goWith(context, 'private_message', contact),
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
        else if (_account.isNotEmpty && contacts.isEmpty)
          MeiStateView(
            kind: MeiStateKind.empty,
            message: _query.isEmpty ? '暂无联系人' : '未找到联系人',
          ),
      ],
    );
  }
}
