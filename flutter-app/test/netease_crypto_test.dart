import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meilox/api/netease_crypto.dart';
import 'package:pointycastle/export.dart';

Uint8List _cbcDecrypt(Uint8List data, String key) {
  final cipher = CBCBlockCipher(AESEngine())
    ..init(
      false,
      ParametersWithIV(
        KeyParameter(Uint8List.fromList(utf8.encode(key))),
        Uint8List.fromList(utf8.encode(NeteaseCrypto.weapiIv)),
      ),
    );
  final out = Uint8List(data.length);
  for (var off = 0; off < data.length; off += cipher.blockSize) {
    cipher.processBlock(data, off, out, off);
  }
  final pad = out.last;
  return Uint8List.sublistView(out, 0, out.length - pad);
}

void main() {
  test('eapi url maps /api/ to /eapi/', () {
    expect(
      NeteaseCrypto.eapiUrl('/api/cloudsearch/pc'),
      'https://interface.music.163.com/eapi/cloudsearch/pc',
    );
  });

  test('eapi params are uppercase hex with a whole number of blocks', () {
    final params = NeteaseCrypto.eapiParams('/api/test', {'a': 1});
    expect(params, matches(RegExp(r'^[0-9A-F]+$')));
    expect(params.length % 32, 0);
  });

  test('eapi payload matches the reference implementation', () {
    // Golden value produced by scripts/verify_eapi.py, which recomputes the
    // signature with md5sum + openssl — no shared code.
    const uri = '/api/cloudsearch/pc';
    final data = <String, dynamic>{
      's': 'test',
      'type': 1,
      'limit': 30,
      'offset': 0,
      'total': true,
    };
    expect(
      NeteaseCrypto.eapiParams(uri, data),
      '2B5D64177AA6460FBAA3DCB1285E28954BBB4F7556E09B0FB25750F12398BB50DD02380F17583460A5D8ECF8526B5826C7B74F2F401D4AB57DF3EE1EC4E1C3D221419D7061AA0E3C670B095AF30F32D043448D7AF85E2DF5BD12F92E19A3E8AB0F8943E5630B87F08CB33CE1E0227ED2DB22CDC7DA3E54724AE2384DFD390E6DBA215FF3CAD98019437BDD1E66132279',
    );
  });

  test('weapi encSecKey matches an independent RSA computation', () {
    // Reference value from `python -c "pow(int(reversed(secret).hex(),16),
    // 0x010001, modulus)"` with the modulus from the original `RSA.kt`.
    expect(
      NeteaseCrypto.rsaEncrypt('abcdefghijklmnop'),
      'd15a1683c992095d0c234c19966605c5c5964911268bbeda8cb8d08d834913e5'
      '9d53b32358903a121b5fca784c1f5ae44951fd02524df58ecc98e52cc7cf868'
      '9b42c2e93ddf05b0592512d87f5960467e2f086c018849d76014d323500e30f'
      '13ef4cafbb0cf5a66731a3f1776c75ca35d0062dac70a3e33245afabcf47938487',
    );
  });

  test('weapi params are two AES-CBC layers over the request body', () {
    const secret = 'abcdefghijklmnop';
    const body = '{"id":"123","name":"test"}';
    final fields = NeteaseCrypto.weapiFields(body, secret);
    final outer = base64.decode(fields['params']!);
    final innerBase64 = utf8.decode(_cbcDecrypt(outer, secret));
    final inner = base64.decode(innerBase64);
    expect(
      utf8.decode(_cbcDecrypt(inner, NeteaseCrypto.weapiFirstKey)),
      body,
    );
  });

  test('sorted json keeps keys in ascending order', () {
    expect(
      NeteaseCrypto.sortedJsonEncode({'b': 1, 'a': 2}),
      '{"a":2,"b":1}',
    );
  });
}
