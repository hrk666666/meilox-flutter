part of '../account_pages.dart';

class AccountDevicesPage extends StatefulWidget {
  const AccountDevicesPage({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  State<AccountDevicesPage> createState() => _AccountDevicesPageState();
}

class _AccountDevicesPageState extends State<AccountDevicesPage> {
  late int _tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    final devices = [
      ('Xiaomi 15 Pro', '2026-12-14 21:20 · 北京', true),
    ];
    final apps = <(String, String)>[
      ('网易云音乐 Web', '2026-11-02 授权'),
    ];
    final history = <(String, String)>[
      ('网易云音乐 Web', '2026-11-02 授权 · 已过期'),
    ];
    final rows = switch (_tab) {
      0 => [
          for (final (name, sub, current) in devices)
            _DeviceRow(
              title: name,
              subtitle: sub,
              trailingText: current ? '当前设备' : null,
              onRemove: () async {
                if (current) {
                  showInfoDialog(context, title: '移除设备', message: '无法移除当前设备。');
                  return;
                }
                final ok = await showConfirmDialog(context, title: '移除设备', confirm: '确认');
                if (ok && context.mounted) {
                  showInfoDialog(context, title: '移除设备', message: '操作成功');
                }
              },
            ),
          if (!_loggedIn)
            const MeiRow(title: '暂无记录', showDisclosure: false),
        ],
      1 => [
          for (final (name, sub) in apps)
            _DeviceRow(
              title: name,
              subtitle: sub,
              onRemove: () async {
                final ok = await showConfirmDialog(context, title: '解除授权', confirm: '确认');
                if (ok && context.mounted) {
                  showInfoDialog(context, title: '解除授权', message: '操作成功');
                }
              },
            ),
        ],
      _ => [
          for (final (name, sub) in history)
            MeiRow(title: name, subtitle: sub, showDisclosure: false),
        ],
    };
    return GlassListPage(
      title: '登录设备管理',
      actions: [
        MeiIconAction(
          icon: SfIcon(SfSymbols.arrowClockwise,
              size: 18, color: T.contentOf(context)),
          label: '刷新',
          onTap: () => setState(() {}),
        ),
      ],
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH, 10, T.pageH, 4),
          child: GlassSegmentedControl(
            segments: const [
              GlassSegment(label: '登录设备'),
              GlassSegment(label: '授权应用'),
              GlassSegment(label: '授权历史'),
            ],
            selectedIndex: _tab,
            onSegmentSelected: (i) => setState(() => _tab = i),
          ),
        ),
        MeiGroup(children: rows),
        if (_tab != 0 && _loggedIn)
          Padding(
            padding: const EdgeInsets.fromLTRB(T.pageH + 16, 4, T.pageH + 16, 8),
            child: Text('登录网易云账号后可查看完整记录。', style: T.footerHintOf(context)),
          ),
      ],
    );
  }
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow({
    required this.title,
    required this.subtitle,
    this.trailingText,
    required this.onRemove,
  });
  final String title;
  final String subtitle;
  final String? trailingText;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return MeiRow(
      title: title,
      subtitle: subtitle,
      showDisclosure: false,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText != null) ...[
            Text(trailingText!, style: T.footerHintOf(context)),
            const SizedBox(width: 6),
          ],
          CupertinoButton(
            padding: EdgeInsets.zero,
            minimumSize: const Size(36, 36),
            onPressed: onRemove,
            child: SfIcon(SfSymbols.trash,
                size: 20, color: T.destructiveOf(context)),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// account/security/web — 网页授权 / 官方网页
// ---------------------------------------------------------------------------
