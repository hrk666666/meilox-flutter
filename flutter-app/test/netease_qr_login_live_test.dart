import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meilox/api/netease_qr_login_session.dart';
import 'package:meilox/state/settings_store.dart';

/// Opt-in live check of the QR handshake against music.163.com.
///
/// `MEILOX_LIVE=1 flutter test test/netease_qr_login_live_test.dart`
/// (`MEILOX_PROXY=127.0.0.1:7890` when a proxy is needed). The test only
/// creates a code key and polls its status; nothing is signed in.
void main() {
  test('creates a QR key and reports it as waiting', () async {
    if (Platform.environment['MEILOX_LIVE'] != '1') return;
    final proxy = Platform.environment['MEILOX_PROXY'] ?? '';
    if (proxy.isNotEmpty) SettingsStore.I.set('network.proxy', proxy);
    final session = NeteaseQrLoginSession();
    try {
      final qr = await session.makeQr();
      expect(qr.key, isNotEmpty);
      expect(qr.url.toString(), startsWith('https://music.163.com/login?codekey='));
      final poll = await session.poll(qr);
      expect(poll.status, NeteaseQrStatus.waiting);
      // A cookie without MUSIC_U is never accepted.
      await expectLater(
        session.verify(null),
        throwsA(isA<NeteaseLoginException>()),
      );
    } finally {
      session.close();
    }
  }, timeout: const Timeout(Duration(seconds: 60)));
}
