part of '../setting_more_pages.dart';

class LocalMcpSettingsPage extends StatelessWidget {
  const LocalMcpSettingsPage({super.key});

  Future<void> _editPort(BuildContext context) async {
    final controller = TextEditingController(text: '${_s.i('mcp.port', 36521)}');
    await showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('监听端口'),
        content: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: CupertinoTextField(
            controller: controller,
            keyboardType: TextInputType.number,
            placeholder: '1 - 65535',
            maxLength: 5,
          ),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () {
              final port = int.tryParse(controller.text);
              if (port != null && port > 0 && port < 65536) {
                _s.set('mcp.port', port);
              }
              Navigator.of(ctx).pop();
            },
            child: const Text('确认'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PrefBuilder(
      builder: (context) {
        final enabled = _s.b('mcp.enabled', false);
        final token = _s.s('mcp.token', 'meilox-local-token');
        final status = enabled ? '运行中' : '已停止';
        return GlassListPage(
          title: '本地 MCP 服务',
          children: (context, collapse) => [
            MeiGroup(
              footer: '仅在受信任的网络中启用。连接使用 HTTP。',
              children: [
                MeiRow(
                  title: '服务状态',
                  subtitle: enabled
                      ? 'http://${_s.b('mcp.lan', false) ? '0.0.0.0' : '127.0.0.1'}:${_s.i('mcp.port', 36521)} · 0 个连接'
                      : status,
                  icon: SfSymbols.dotRadiowavesLeftAndRight,
                  showDisclosure: false,
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: (enabled ? const Color(0xFF34C759) : T.secondaryOf(context))
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        fontFamily: T.font,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: enabled ? const Color(0xFF34C759) : T.secondaryOf(context),
                      ),
                    ),
                  ),
                ),
                MeiToggle(
                  title: '启用服务',
                  icon: SfSymbols.switch2,
                  value: enabled,
                  onChanged: (v) => _s.set('mcp.enabled', v),
                ),
                MeiRow(
                  title: '监听端口',
                  icon: SfSymbols.numberSign,
                  trailing: Text('${_s.i('mcp.port', 36521)}', style: T.detailOf(context)),
                  onTap: () => _editPort(context),
                  showDisclosure: false,
                ),
                MeiToggle(
                  title: '允许局域网访问',
                  icon: SfSymbols.wifi,
                  value: _s.b('mcp.lan', false),
                  onChanged: (v) => _s.set('mcp.lan', v),
                ),
              ],
            ),
            MeiGroup(
              title: '身份验证',
              children: [
                MeiRow(
                  title: '访问令牌',
                  icon: SfSymbols.lock,
                  trailing: Text('••••••••', style: T.detailOf(context)),
                  onTap: () => showInfoDialog(
                    context,
                    title: '访问令牌',
                    message: token,
                    confirm: '完成',
                  ),
                  showDisclosure: false,
                ),
                MeiRow(
                  title: '重置令牌',
                  icon: SfSymbols.arrowTrianglehead2ClockwiseRotate90,
                  onTap: () async {
                    final ok = await showConfirmDialog(
                      context,
                      title: '重置令牌',
                      message: '重置后将断开所有客户端，旧令牌随即失效。',
                    );
                    if (ok) {
                      _s.set('mcp.token', 'meilox-${DateTime.now().millisecondsSinceEpoch}');
                      if (context.mounted) {
                        showInfoDialog(context, title: '重置令牌', message: '已重置，旧令牌已失效。');
                      }
                    }
                  },
                  showDisclosure: false,
                ),
                MeiRow(
                  title: '复制客户端配置',
                  icon: SfSymbols.documentOnDocument,
                  onTap: () {
                    if (!_s.b('mcp.lan', false)) {
                      showInfoDialog(context, title: '复制客户端配置', message: '连接到局域网后即可复制地址。');
                    } else {
                      showInfoDialog(context,
                          title: '已复制',
                          message: '{"mcpServers":{"meilox":{"url":"http://127.0.0.1:${_s.i('mcp.port', 36521)}","token":"$token"}}}');
                    }
                  },
                ),
              ],
            ),
            MeiGroup(
              title: '客户端权限',
              children: [
                MeiToggle(
                  title: '读取播放与曲库',
                  icon: SfSymbols.book,
                  value: _s.b('mcp.allowRead', true),
                  onChanged: (v) => _s.set('mcp.allowRead', v),
                ),
                MeiToggle(
                  title: '控制播放与队列',
                  icon: SfSymbols.playFill,
                  value: _s.b('mcp.allowPlayback', false),
                  onChanged: (v) => _s.set('mcp.allowPlayback', v),
                ),
                MeiToggle(
                  title: '修改喜欢与歌单',
                  icon: SfSymbols.starFill,
                  value: _s.b('mcp.allowWrite', false),
                  onChanged: (v) => _s.set('mcp.allowWrite', v),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// setting/lyrics — 歌词
// ---------------------------------------------------------------------------
