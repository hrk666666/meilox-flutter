part of '../account_pages.dart';

/// Sign-in page.
///
/// The mechanism follows MeloX (`NeteaseAccountSignInView`): a QR sign-in
/// against the plain `music.163.com/api` endpoints, SMS inside NetEase's own
/// web control, and website sign-in. The page chrome keeps the original
/// `NeteaseLoginScreen` layout (icon, subtitle, full-width actions).
class AccountLoginPage extends StatefulWidget {
  const AccountLoginPage({super.key});

  @override
  State<AccountLoginPage> createState() => _AccountLoginPageState();
}

class _AccountLoginPageState extends State<AccountLoginPage> {
  int _method = 0;

  @override
  Widget build(BuildContext context) {
    return GlassListPage(
      title: '登录网易云音乐',
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 28, 18, 8),
          child: Column(
            children: [
              SfIcon(SfSymbols.iphone, size: 56, color: T.contentOf(context)),
              const SizedBox(height: 18),
              Text(
                '登录成功后会保存网易云返回的账号会话，用于日常功能和电脑端扫码授权。',
                textAlign: TextAlign.center,
                style: T.rowSubtitleOf(context),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  MeiChip(
                    label: '扫码登录',
                    selected: _method == 0,
                    onTap: () => setState(() => _method = 0),
                  ),
                  const SizedBox(width: 10),
                  MeiChip(
                    label: '短信验证码',
                    selected: _method == 1,
                    onTap: () => setState(() => _method = 1),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_method == 0) const _QrSignInView() else const _SmsSignInView(),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
          child: SizedBox(
            width: double.infinity,
            child: MeiButton(
              icon: SfIcon(
                SfSymbols.globe,
                size: 18,
                color: T.contentOf(context),
              ),
              label: '使用网页登录',
              onTap: () => go(context, 'account/web_login'),
            ),
          ),
        ),
      ],
    );
  }
}

/// MeloX `NeteaseQRSignInView`: generate a code, show it, poll once a second.
class _QrSignInView extends StatefulWidget {
  const _QrSignInView();

  @override
  State<_QrSignInView> createState() => _QrSignInViewState();
}

class _QrSignInViewState extends State<_QrSignInView> {
  NeteaseQrLoginSession? _session;
  NeteaseQr? _qr;
  String? _message;
  bool _scanned = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _generation++;
    _session?.close();
    super.dispose();
  }

  Future<void> _start() async {
    final generation = ++_generation;
    _session?.close();
    final session = NeteaseQrLoginSession();
    _session = session;
    if (mounted) {
      setState(() {
        _qr = null;
        _message = null;
        _scanned = false;
      });
    }
    try {
      final qr = await session.makeQr();
      if (!mounted || generation != _generation) return;
      setState(() => _qr = qr);
      while (mounted && generation == _generation) {
        await Future<void>.delayed(const Duration(seconds: 1));
        if (!mounted || generation != _generation) return;
        final poll = await session.poll(qr);
        if (!mounted || generation != _generation) return;
        switch (poll.status) {
          case NeteaseQrStatus.waiting:
            break;
          case NeteaseQrStatus.scanned:
            setState(() => _scanned = true);
          case NeteaseQrStatus.expired:
            setState(() => _message = '二维码已过期。');
            return;
          case NeteaseQrStatus.signedIn:
            persistVerifiedAccount(poll.account!);
            showInfoDialog(context, title: '登录网易云音乐', message: '登录成功。');
            Navigator.of(context).maybePop();
            return;
        }
      }
    } on NeteaseLoginException catch (e) {
      if (mounted && generation == _generation) {
        setState(() => _message = e.message);
      }
    } catch (e) {
      if (mounted && generation == _generation) {
        setState(() => _message = '登录失败：$e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final qr = _qr;
    final message = _message;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
      child: Column(
        children: [
          if (message != null) ...[
            Text(
              message,
              textAlign: TextAlign.center,
              style: T.rowSubtitleOf(context),
            ),
            const SizedBox(height: 12),
            MeiButton(label: '重新获取二维码', onTap: _start),
          ] else if (qr != null) ...[
            Container(
              color: const Color(0xFFFFFFFF),
              padding: const EdgeInsets.all(16),
              child: _QrCodeView(data: qr.url.toString(), size: 224),
            ),
            const SizedBox(height: 12),
            Text(
              _scanned ? '已扫码，请在手机上确认登录。' : '使用网易云音乐 App 扫描二维码。',
              textAlign: TextAlign.center,
              style: T.rowSubtitleOf(context),
            ),
          ] else
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 56),
              child: CupertinoActivityIndicator(),
            ),
        ],
      ),
    );
  }
}

/// MeloX shows the terms first and then runs SMS inside NetEase's own web
/// control. This build has no embedded web view, so after the terms the page
/// points at the cookie sign-in instead of faking a code form.
class _SmsSignInView extends StatefulWidget {
  const _SmsSignInView();

  @override
  State<_SmsSignInView> createState() => _SmsSignInViewState();
}

class _SmsSignInViewState extends State<_SmsSignInView> {
  bool _accepted = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
      child: Column(
        children: [
          if (!_accepted) ...[
            Text(
              '使用短信验证码登录前，请阅读网易云音乐的服务条款、隐私政策和儿童隐私政策。',
              textAlign: TextAlign.center,
              style: T.rowSubtitleOf(context),
            ),
            const SizedBox(height: 12),
            MeiButton(
              primary: true,
              label: '同意并继续',
              onTap: () => setState(() => _accepted = true),
            ),
          ] else ...[
            Text(
              '短信验证码登录在网易云官方网页内完成（含验证码与人机验证）。'
              '本端尚未内置网页组件，请使用扫码登录或网页登录。',
              textAlign: TextAlign.center,
              style: T.rowSubtitleOf(context),
            ),
            const SizedBox(height: 12),
            MeiButton(
              label: '使用网页登录',
              onTap: () => go(context, 'account/web_login'),
            ),
          ],
        ],
      ),
    );
  }
}

class _QrCodeView extends StatelessWidget {
  const _QrCodeView({required this.data, this.size = 224});

  final String data;
  final double size;

  @override
  Widget build(BuildContext context) {
    final image = QrImage(
      QrCode(
        payload: QrPayload.fromString(data),
        errorCorrectLevel: QrErrorCorrectLevel.medium,
      ),
    );
    return CustomPaint(
      size: Size.square(size),
      painter: _QrPainter(image),
    );
  }
}

class _QrPainter extends CustomPainter {
  const _QrPainter(this.image);

  final QrImage image;

  @override
  void paint(Canvas canvas, Size size) {
    final count = image.moduleCount;
    final cell = size.width / count;
    final paint = Paint()..color = const Color(0xFF000000);
    for (var row = 0; row < count; row++) {
      for (var col = 0; col < count; col++) {
        if (!image.isDark(row, col)) continue;
        canvas.drawRect(
          Rect.fromLTWH(col * cell, row * cell, cell + 0.6, cell + 0.6),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) =>
      !identical(oldDelegate.image, image);
}
