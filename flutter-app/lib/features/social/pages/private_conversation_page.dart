part of '../social_pages.dart';

class PrivateConversationPage extends StatefulWidget {
  const PrivateConversationPage({super.key});

  @override
  State<PrivateConversationPage> createState() => _PrivateConversationPageState();
}

class _PrivateConversationPageState extends State<PrivateConversationPage> {
  final _controller = TextEditingController();
  final List<(bool, String)> _messages = [];
  final _scroll = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    if (!_signedIn) {
      showInfoDialog(context, title: '发送失败', message: '请先登录网易云音乐账号。');
      return;
    }
    setState(() {
      _messages.add((true, text));
      _controller.clear();
    });
    Future<void>.delayed(const Duration(milliseconds: 500), () {
      if (mounted) setState(() => _messages.add((false, '收到你的消息了')));
    });
  }

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '会话',
      children: (context, collapse) => [
        if (_messages.isEmpty)
          const MeiStateView(
            kind: MeiStateKind.empty,
            message: '还没有消息，打个招呼吧',
            icon: SfSymbols.bubbleLeftAndBubbleRight,
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 8),
            child: Column(
              children: [
                for (final (out, text) in _messages)
                  Align(
                    alignment: out ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      constraints: const BoxConstraints(maxWidth: 280),
                      decoration: BoxDecoration(
                        color: out
                            ? const Color(0xFF269DFD)
                            : (T.isDark(context) ? const Color(0xFF262629) : const Color(0xFFE2E2E3)),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        text,
                        style: TextStyle(
                          fontFamily: T.font,
                          fontSize: 15,
                          color: out || T.isDark(context)
                              ? const Color(0xFFFFFFFF)
                              : const Color(0xFF000000),
                        ),
                      ),
                    ),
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
                  placeholder: '发消息…',
                  onSubmitted: (_) => _send(),
                ),
              ),
              const SizedBox(width: 8),
              MeiButton(
                icon: SfIcon(SfSymbols.paperplane,
                    size: 16, color: T.contentOf(context)),
                label: '发送',
                onTap: _send,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// message_contacts — 联系人
// ---------------------------------------------------------------------------
