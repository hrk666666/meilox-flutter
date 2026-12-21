part of '../content_pages.dart';

typedef CommentTarget = ({String type, int id});

class CommentPage extends StatefulWidget {
  const CommentPage({super.key, this.target});
  final CommentTarget? target;
  @override
  State<CommentPage> createState() => _CommentPageState();
}

class _CommentPageState extends State<CommentPage> {
  late final CommentTarget target =
      widget.target ?? (type: 'track', id: currentTrack.value.id);
  final input = TextEditingController();
  final focus = FocusNode();
  final pending = <String>{};
  final expanded = <String>{};
  final floors = <String, _CommentFeed>{};
  final feed = _CommentFeed();
  Map? reply;
  int sort = 0;
  bool sending = false;
  int? total;
  int generation = 0;
  Map<String, dynamic> get resource => {
    'contentType': target.type,
    'contentId': '${target.id}',
  };
  bool get loggedIn => SettingsStore.I.s('account.cookie', '').isNotEmpty;

  @override
  void initState() {
    super.initState();
    if (target.id > 0) _load(feed);
  }

  @override
  void dispose() {
    input.dispose();
    focus.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    if (target.id <= 0) return;
    generation++;
    setState(() {
      feed.reset();
      expanded.clear();
      floors.clear();
      total = null;
    });
    await _load(feed);
  }

  Future<void> _load(_CommentFeed list, {String? parent}) async {
    if (list.loading || !list.more) return;
    final request = generation;
    setState(() {
      list.loading = true;
      list.failed = false;
    });
    try {
      final result = await NeteaseSocial.invoke(
        parent == null ? 'comments' : 'floorComments',
        {
          ...resource,
          if (parent == null) ...{
            'sortType': ['recommended', 'hot', 'time'][sort],
            'pageNo': list.page,
            'pageSize': 20,
            'cursor': list.cursor,
          } else ...{
            'parentCommentId': parent,
            'limit': 20,
            'time': int.tryParse(list.cursor) ?? -1,
          },
        },
      );
      if (!mounted || request != generation) return;
      final body = result as Map;
      final data = (body['data'] ?? body) as Map;
      list.append(data, floor: parent != null);
      if (parent == null) total = int.tryParse('${data['totalCount']}');
    } catch (_) {
      if (mounted && request == generation) list.failed = true;
    } finally {
      if (mounted && request == generation) {
        setState(() => list.loading = false);
      }
    }
  }

  Future<void> _login() async {
    await Navigator.of(context).pushNamed('account/login');
    if (mounted && loggedIn) await _reload();
  }

  Future<void> _like(Map item) async {
    if (!loggedIn) return _login();
    final id = '${item['commentId']}';
    if (!pending.add(id)) return;
    final liked = item['liked'] == true;
    final count = int.tryParse('${item['likedCount']}') ?? 0;
    setState(() {
      item['liked'] = !liked;
      item['likedCount'] = liked ? (count > 0 ? count - 1 : 0) : count + 1;
    });
    try {
      final ok = await NeteaseSocial.invoke('likeComment', {
        ...resource,
        'commentId': id,
        'liked': !liked,
      });
      if (ok != true) throw StateError('like');
    } catch (_) {
      item['liked'] = liked;
      item['likedCount'] = count;
      if (mounted) {
        showInfoDialog(context, title: '点赞操作失败', message: '请检查网络和登录状态后重试。');
      }
    } finally {
      if (mounted) setState(() => pending.remove(id));
    }
  }

  Future<void> _send() async {
    if (!loggedIn) return _login();
    final text = input.text.trim();
    if (sending || text.isEmpty) return;
    if (text.length > 2000) {
      showInfoDialog(context, title: '发送失败', message: '评论不能超过 2000 字。');
      return;
    }
    final parent = reply;
    setState(() => sending = true);
    try {
      final ok = await NeteaseSocial.invoke('sendComment', {
        ...resource,
        'content': text,
        if (parent != null) ...{
          'reply': true,
          'commentId': parent['commentId'],
        },
      });
      if (ok != true) throw StateError('send');
      if (!mounted) return;
      if (input.text.trim() == text) input.clear();
      focus.unfocus();
      setState(() => reply = null);
      await _reload();
      if (mounted) showInfoDialog(context, title: '评论已发送');
    } catch (_) {
      if (mounted) {
        showInfoDialog(context, title: '发送失败', message: '请检查网络和登录状态后重试。');
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  String _name(Map item) => item['user']?['nickname']?.toString() ?? '匿名用户';

  Widget _action(String text, VoidCallback? action) => CupertinoButton(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    onPressed: action,
    child: Text(
      text,
      style: T
          .rowSubtitleOf(context)
          .copyWith(
            color: action == null
                ? T.secondaryOf(context)
                : T.accentOf(context),
          ),
    ),
  );

  Widget _row(Map item, {bool nested = false}) {
    final id = '${item['commentId']}';
    final name = _name(item);
    final avatar = item['user']?['avatarUrl']?.toString() ?? '';
    final count =
        int.tryParse(
          '${item['showFloorComment']?['replyCount'] ?? item['replyCount']}',
        ) ??
        0;
    final open = expanded.contains(id);
    final child = floors[id];
    final liked = item['liked'] == true;
    final content = '${item['content'] ?? ''}';
    return Padding(
      key: ValueKey(id),
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!nested) ...[
            ClipOval(
              child: SizedBox.square(
                dimension: 36,
                child: avatar.startsWith('https://')
                    ? Image.network(
                        avatar,
                        fit: BoxFit.cover,
                        errorBuilder: (_, error, stack) =>
                            const SfIcon(SfSymbols.personFill, size: 18),
                      )
                    : const SfIcon(SfSymbols.personFill, size: 18),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: T
                      .bodyOf(context)
                      .copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${item['timeStr'] ?? ''}',
                  style: T.rowSubtitleOf(context),
                ),
                const SizedBox(height: 6),
                Text(
                  content.isEmpty ? '语音评论' : content,
                  style: T.bodyOf(context),
                ),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _action(
                      '回复',
                      sending
                          ? null
                          : () {
                              if (!loggedIn) {
                                _login();
                                return;
                              }
                              setState(() => reply = item);
                              focus.requestFocus();
                            },
                    ),
                    Semantics(
                      label: liked ? '取消点赞' : '点赞评论',
                      selected: liked,
                      child: _action(
                        '${liked ? '♥' : '♡'} ${item['likedCount'] ?? 0}',
                        pending.contains(id) ? null : () => _like(item),
                      ),
                    ),
                    if (count > 0 && !nested)
                      _action(open ? '收起回复' : '展开 $count 条回复', () {
                        if (open) {
                          setState(() => expanded.remove(id));
                          return;
                        }
                        setState(() => expanded.add(id));
                        if (!floors.containsKey(id)) {
                          _load(floors[id] = _CommentFeed(), parent: id);
                        }
                      }),
                  ],
                ),
                if (!nested)
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    alignment: Alignment.topCenter,
                    child: open && child != null
                        ? Column(
                            children: [
                              for (final row in child.rows.values)
                                _row(row, nested: true),
                              _footer(child, parent: id),
                            ],
                          )
                        : const SizedBox.shrink(),
                  ),
                const GlassDivider(indent: 0, endIndent: 0),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _footer(_CommentFeed list, {String? parent}) {
    if (list.loading) {
      return const Padding(
        padding: EdgeInsets.all(18),
        child: Center(child: CupertinoActivityIndicator()),
      );
    }
    if (list.failed || list.more) {
      return Center(
        child: _action(
          list.failed ? '重试' : '加载更多',
          () => _load(list, parent: parent),
        ),
      );
    }
    if (list.rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(22),
        child: Text(
          '还没有评论，分享你的感受吧。',
          textAlign: TextAlign.center,
          style: T.rowSubtitleOf(context),
        ),
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: total == null ? '评论' : '评论（$total）',
      onRefresh: _reload,
      bottomBar: target.id <= 0
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: T.pageH,
                  vertical: 8,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (reply != null)
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '回复 ${_name(reply!)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          _action(
                            '取消回复',
                            sending ? null : () => setState(() => reply = null),
                          ),
                        ],
                      ),
                    if (loggedIn)
                      Row(
                        children: [
                          Expanded(
                            child: GlassTextField(
                              surfaceStyle: GlassSurfaceStyle.solid,
                              controller: input,
                              focusNode: focus,
                              placeholder: '写下你的评论…',
                            ),
                          ),
                          const SizedBox(width: 8),
                          MeiButton(
                            label: sending ? '发送中' : '发送',
                            primary: true,
                            onTap: sending ? null : _send,
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '登录后参与讨论',
                              style: T.rowSubtitleOf(context),
                            ),
                          ),
                          MeiButton(label: '登录', onTap: _login),
                        ],
                      ),
                  ],
                ),
              ),
            ),
      children: (context, collapse) => [
        if (target.id <= 0)
          const Center(child: Text('请选择一首歌曲或歌单'))
        else ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: T.pageH),
            child: GlassSegmentedControl(
              segments: const [
                GlassSegment(label: '推荐'),
                GlassSegment(label: '热度'),
                GlassSegment(label: '时间'),
              ],
              selectedIndex: sort,
              onSegmentSelected: (i) {
                if (sort != i) {
                  sort = i;
                  _reload();
                }
              },
            ),
          ),
          for (final item in feed.rows.values)
            Padding(
              key: ValueKey(item['commentId']),
              padding: const EdgeInsets.symmetric(horizontal: T.pageH),
              child: _row(item),
            ),
          _footer(feed),
        ],
      ],
    );
  }
}

class _CommentFeed {
  final rows = <String, Map>{};
  int page = 1;
  String cursor = '';
  bool more = true, loading = false, failed = false;

  void reset() {
    rows.clear();
    page = 1;
    cursor = '';
    more = true;
    loading = false;
    failed = false;
  }

  void append(Map data, {required bool floor}) {
    if (data['hasMore'] is! bool || data['comments'] is! List) {
      throw const FormatException();
    }
    final before = rows.length;
    for (final item in (data['comments'] as List).whereType<Map>()) {
      if (item['commentId'] != null && item['user'] is Map) {
        rows.putIfAbsent('${item['commentId']}', () => item);
      }
    }
    final next = '${data[floor ? 'time' : 'cursor'] ?? ''}';
    more =
        data['hasMore'] == true &&
        rows.length > before &&
        (next.isEmpty ? !floor : next != cursor);
    page++;
    cursor = next;
  }
}
