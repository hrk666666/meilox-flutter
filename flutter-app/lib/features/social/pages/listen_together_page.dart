part of '../social_pages.dart';

class ListenTogetherPage extends StatefulWidget {
  const ListenTogetherPage({super.key});

  @override
  State<ListenTogetherPage> createState() => _ListenTogetherPageState();
}

class _ListenTogetherPageState extends State<ListenTogetherPage> {
  final _invitation = TextEditingController();
  bool _inRoom = false;

  @override
  void dispose() {
    _invitation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '一起听',
      children: (context, collapse) => [
        if (_inRoom) ...[
          MeiGroup(
            children: [
              const MeiRow(title: '房间：20261214', detail: '2 位成员', showDisclosure: false),
              const MeiRow(title: '我', subtitle: '房主 · 正在播放', showDisclosure: false),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 8),
            child: MeiButton(
              icon: SfIcon(SfSymbols.squareAndArrowUp, size: 18, color: T.contentOf(context)),
              label: '邀请朋友',
              onTap: () => showInfoDialog(
                context,
                title: '网易云音乐一起听邀请',
                message: '和我一起听歌\nhttps://music.163.com/listen-together/20261214',
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 8),
            child: MeiButton(
              icon: SfIcon(SfSymbols.xmark, size: 18, color: T.contentOf(context)),
              label: '结束房间',
              onTap: () => setState(() => _inRoom = false),
            ),
          ),
        ] else ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 8),
            child: MeiButton(
              icon: SfIcon(SfSymbols.person2Badge,
                  size: 18, color: T.contentOf(context)),
              label: '创建房间',
              onTap: () => setState(() => _inRoom = true),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 8),
            child: MeiCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GlassTextField(
                    surfaceStyle: GlassSurfaceStyle.solid,
                    controller: _invitation,
                    placeholder: '粘贴网易云一起听邀请链接',
                  ),
                  const SizedBox(height: 10),
                  MeiButton(
                    icon: SfIcon(SfSymbols.documentOnClipboard,
                        size: 18, color: T.contentOf(context)),
                    label: '粘贴邀请',
                    onTap: () async {
                      final data = await Clipboard.getData('text/plain');
                      final text = data?.text ?? '';
                      setState(() => _invitation.text = text.trim());
                      if (text.trim().isEmpty && context.mounted) {
                        showInfoDialog(context, title: '粘贴邀请', message: '剪贴板为空');
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  MeiButton(
                    icon: SfIcon(SfSymbols.person2Badge,
                        size: 18, color: T.contentOf(context)),
                    label: '加入房间',
                    onTap: () {
                      final text = _invitation.text.trim();
                      if (text.isEmpty) return;
                      if (!text.contains('http')) {
                        showInfoDialog(context,
                            title: '一起听', message: '这不是有效的网易云一起听邀请链接。');
                      } else {
                        setState(() => _inRoom = true);
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  Text('邀请链接需要同时包含房间 ID 与邀请者 ID。', style: T.footerHintOf(context)),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// song_recognition — 听歌识曲
// ---------------------------------------------------------------------------
