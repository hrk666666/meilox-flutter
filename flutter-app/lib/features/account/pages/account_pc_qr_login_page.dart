part of '../account_pages.dart';

class AccountPcQrLoginPage extends StatelessWidget {
  const AccountPcQrLoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '扫码登录网页 / PC',
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 12),
          child: MeiCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    color: T.elevatedBackgroundOf(context),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  alignment: Alignment.center,
                  child: SfIcon(SfSymbols.qrcode,
                      size: 150, color: T.tertiaryOf(context)),
                ),
                const SizedBox(height: 16),
                Text(
                  '请先在 Mei 中登录网易云音乐账号，再为电脑端授权',
                  textAlign: TextAlign.center,
                  style: T.songTitleOf(context),
                ),
                const SizedBox(height: 6),
                Text('请扫描网易云音乐官网或电脑客户端显示的登录二维码',
                    textAlign: TextAlign.center,
                    style: T.rowSubtitleOf(context)),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: MeiButton(
                    icon: SfIcon(SfSymbols.iphone,
                        size: 18, color: T.contentOf(context)),
                    label: '手机号登录',
                    onTap: () => go(context, 'account/login'),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 8),
          child: MeiButton(
            icon: SfIcon(SfSymbols.photo, size: 18, color: T.contentOf(context)),
            label: '从图片识别登录二维码',
            onTap: () => showInfoDialog(context,
                title: '从图片识别登录二维码',
                message: '无法读取二维码图片，请重新选择图片。'),
          ),
        ),
        if (!_loggedIn)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 8),
            child: MeiButton(
              icon: SfIcon(SfSymbols.exclamationmarkTriangle,
                  size: 18, color: T.contentOf(context)),
              label: '重试',
              onTap: () => showInfoDialog(context,
                  title: '扫码登录网页 / PC',
                  message: '请先在 Mei 中登录网易云音乐账号，再为电脑端授权'),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// account/home — 账号主页
// ---------------------------------------------------------------------------
