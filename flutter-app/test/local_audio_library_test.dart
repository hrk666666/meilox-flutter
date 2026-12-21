import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meilox/services/local_audio_library.dart';
import 'package:meilox/state/settings_store.dart';

void main() {
  test('scan persists audio tracks with provider-scoped identities', () async {
    final directory = await Directory.systemTemp.createTemp(
      'meilox_audio_test_',
    );
    addTearDown(() async {
      SettingsStore.I.set('library.local.audioDirectory', null);
      SettingsStore.I.set('library.local.audioEntries', null);
      await directory.delete(recursive: true);
    });
    final audio = File.fromUri(directory.uri.resolve('白色.FLAC'));
    await audio.writeAsBytes([1]);
    await File.fromUri(directory.uri.resolve('cover.png')).writeAsBytes([2]);

    SettingsStore.I.set('library.local.audioDirectory', directory.path);
    expect(await LocalAudioLibrary.scan(chooseFolder: false), isTrue);
    final track = LocalAudioLibrary.tracks.single;
    expect(track.title, '白色');
    expect(track.identity.providerId, 'local');
    expect(track.localUri, audio.uri.toString());

    expect(await LocalAudioLibrary.scan(chooseFolder: false), isTrue);
    expect(LocalAudioLibrary.tracks.single.identity, track.identity);
  }, skip: Platform.isAndroid);
}
