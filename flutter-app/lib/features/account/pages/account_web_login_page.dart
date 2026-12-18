part of '../account_pages.dart';

class AccountWebLoginPage extends StatelessWidget {
  const AccountWebLoginPage({super.key});

  Future<void> _openCookieSheet(BuildContext context) async {
    final controller = TextEditingController();
    String? error;
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Container(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 18,
            bottom: MediaQuery.viewInsetsOf(ctx).bottom + 24,
          ),
          decoration: BoxDecoration(
            color: T.elevatedBackgroundOf(ctx),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('使用 Cookie 登录', style: T.sectionOf(ctx)),
                  ),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(36, 36),
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: SfIcon(SfSymbols.xmark, color: T.secondaryOf(ctx)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              GlassTextField(
                surfaceStyle: GlassSurfaceStyle.solid,
                controller: controller,
                placeholder: 'MUSIC_U 的纯值',
              ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(
                  error!,
                  style: TextStyle(
                    fontFamily: T.font,
                    fontSize: 13,
                    color: T.destructiveOf(ctx),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text('Cookie 内容', style: T.sectionHintOf(ctx)),
              const SizedBox(height: 4),
              Text(
                '• 只粘贴 MUSIC_U 字段的值，例如：xxxxx。\n'
                '• 不要包含 cookie=、MUSIC_U=、分号、空格或其它字段。\n'
                '• 登录网易云网页版后，在浏览器开发者工具的任意请求 Header 中找到 MUSIC_U，并复制它的值。',
                style: T.footerHintOf(ctx),
              ),
              const SizedBox(height: 14),
              CupertinoButton.filled(
                onPressed: () async {
                  final v = controller.text.trim();
                  if (v.isEmpty ||
                      v.contains(';') ||
                      v.contains(' ') ||
                      v.contains('=')) {
                    setState(() => error = '请只粘贴 MUSIC_U 的纯值，不要包含字段名、分号或空格。');
                    return;
                  }
                  setState(() => error = null);
                  // MeloX verifies a candidate cookie against
                  // /api/w/nuser/account/get before replacing the session.
                  final session = NeteaseQrLoginSession();
                  try {
                    final account = await session.verify('MUSIC_U=$v');
                    persistVerifiedAccount(account);
                    if (!ctx.mounted) return;
                    Navigator.of(ctx).pop();
                    if (!context.mounted) return;
                    Navigator.of(context).maybePop();
                  } on NeteaseLoginException catch (e) {
                    if (!ctx.mounted) return;
                    setState(() => error = e.message);
                  } catch (_) {
                    if (!ctx.mounted) return;
                    setState(() => error = '无法验证此 Cookie，请检查内容与网络后重试。');
                  } finally {
                    session.close();
                  }
                },
                child: const Text('登录'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '网页端 Cookie 登录',
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: T.pageH,
            vertical: 12,
          ),
          child: MeiCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                SfIcon(
                  SfSymbols.globe,
                  size: 40,
                  color: T.secondaryOf(context),
                ),
                const SizedBox(height: 12),
                Text(
                  '在网易云网页版登录后，粘贴 MUSIC_U 的值即可完成登录。',
                  textAlign: TextAlign.center,
                  style: T.rowSubtitleOf(context),
                ),
                const SizedBox(height: 4),
                Text(
                  '本端尚未内置网页组件，无法在应用内直接打开网易云登录页。',
                  textAlign: TextAlign.center,
                  style: T.footerHintOf(context),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 8),
          child: MeiButton(
            icon: SfIcon(SfSymbols.lock, size: 18, color: T.contentOf(context)),
            label: '使用 Cookie 登录',
            onTap: () => _openCookieSheet(context),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// account/pc_qr_login — 扫码登录网页 / PC
// ---------------------------------------------------------------------------
