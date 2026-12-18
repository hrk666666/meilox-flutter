part of '../social_pages.dart';

class LogPage extends StatefulWidget {
  const LogPage({super.key});

  @override
  State<LogPage> createState() => _LogPageState();
}

class _LogPageState extends State<LogPage> {
  bool _cleared = false;

  String get _now {
    final t = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
  }

  void _openLog(String title, String content) {
    showCupertinoDialog<void>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 400,
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                content,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
          ),
        ),
        actions: [
          CupertinoDialogAction(
            isDefaultAction: true,
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final logText = '[I] $_now MeiloX 启动\n'
        '[I] $_now 路由表 67 条已注册\n'
        '[I] $_now 音源：网易云音乐（内置）\n'
        '[I] $_now 外观：${T.isDark(context) ? '深色' : '浅色'}\n';
    return GlassListPage(
      title: '日志',
      actions: [
        MeiIconAction(
          icon: SfIcon(SfSymbols.trash,
              size: 18, color: T.contentOf(context)),
          label: '清空',
          onTap: () => setState(() => _cleared = true),
        ),
      ],
      children: (context, collapse) => [
        if (_cleared)
          const MeiStateView(
            kind: MeiStateKind.empty,
            message: '暂无日志文件',
            icon: SfSymbols.textRectangle,
          )
        else
          MeiGroup(
            children: [
              MeiRow(
                title: '运行日志',
                subtitle: '当前会话 · ${_now.substring(0, 10)}',
                icon: SfSymbols.textRectangle,
                onTap: () => _openLog('运行日志', logText),
                showDisclosure: false,
              ),
              MeiRow(
                title: '崩溃错误',
                subtitle: '暂无崩溃记录',
                icon: SfSymbols.exclamationmarkTriangle,
                showDisclosure: false,
              ),
            ],
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH + 14, 4, T.pageH, 8),
          child: Text('日志仅保存在本机，用于排查问题。', style: T.footerHintOf(context)),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// test — 测试
// ---------------------------------------------------------------------------
