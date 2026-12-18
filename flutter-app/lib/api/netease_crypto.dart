import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pointycastle/export.dart';

/// NetEase Cloud Music request encryption.
///
/// Ported from MeloX's `NeteaseDirectClient.swift`
/// (`MeloX/Core/Networking/NeteaseDirectClient.swift`) — the iOS counterpart
/// of the same protocol MeiloX reaches through its private SDK.
///
/// eapi payload : "{uri}-36cd479b6b5-{json}-36cd479b6b5-{md5}"
/// eapi cipher  : AES-128-ECB / PKCS7, key "e82ckenh8dichen8", hex upper
/// weapi cipher : AES-128-CBC (IV 0102030405060708) + RSA-1024 random secret
abstract final class NeteaseCrypto {
  /// 16 bytes — `kCCKeySizeAES128`.
  static const String eapiKey = 'e82ckenh8dichen8';
  static final Uint8List _eapiKeyBytes = Uint8List.fromList(utf8.encode(eapiKey));
  static const String eapiSeparator = '-36cd479b6b5-';
  /// Message layout: "nobody{uri}use{json}md5forencrypt".
  static const String eapiSalt = 'nobody{}use{}md5forencrypt';
  static const String weapiIv = '0102030405060708';

  /// JSON with deterministically sorted keys — the eapi signature depends on
  /// the exact byte sequence.
  static String sortedJsonEncode(Object? value) {
    if (value is Map) {
      final keys = value.keys.map((dynamic k) => k.toString()).toList()..sort();
      final parts = <String>[];
      for (final k in keys) {
        parts.add('${jsonEncode(k)}:${sortedJsonEncode(value[k])}');
      }
      return '{${parts.join(',')}}';
    }
    if (value is List) {
      return '[${value.map(sortedJsonEncode).join(',')}]';
    }
    return jsonEncode(value);
  }

  static String md5Hex(String input) =>
      md5.convert(utf8.encode(input)).toString();

  /// AES-128-ECB with PKCS7 padding.
  static Uint8List _aesEcbEncrypt(Uint8List data, Uint8List key) {
    final engine = AESEngine()..init(true, KeyParameter(key));
    final padded = _pkcs7Pad(data, engine.blockSize);
    final out = Uint8List(padded.length);
    for (var off = 0; off < padded.length; off += engine.blockSize) {
      engine.processBlock(padded, off, out, off);
    }
    return out;
  }

  static Uint8List _pkcs7Pad(Uint8List data, int blockSize) {
    final padLen = blockSize - (data.length % blockSize);
    final padded = Uint8List(data.length + padLen);
    padded.setRange(0, data.length, data);
    for (var i = data.length; i < padded.length; i++) {
      padded[i] = padLen;
    }
    return padded;
  }

  /// Builds the `params` form field for an eapi call.
  static String eapiParams(String uri, Map<String, dynamic> data) {
    final json = sortedJsonEncode(data);
    final digest = md5Hex(
      eapiSalt.replaceFirst('{}', uri).replaceFirst('{}', json),
    );
    final payload = '$uri$eapiSeparator$json$eapiSeparator$digest';
    final encrypted = _aesEcbEncrypt(utf8.encode(payload), _eapiKeyBytes);
    return encrypted
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join()
        .toUpperCase();
  }

  /// AES-128-ECB decrypt with PKCS7 padding (eapi response bodies).
  static Uint8List decryptEApiBytes(Uint8List data) {
    final engine = AESEngine()..init(false, KeyParameter(_eapiKeyBytes));
    if (data.isEmpty || data.length % engine.blockSize != 0) return data;
    final out = Uint8List(data.length);
    for (var off = 0; off < data.length; off += engine.blockSize) {
      engine.processBlock(data, off, out, off);
    }
    final pad = out.last;
    if (pad < 1 || pad > engine.blockSize) return out;
    return Uint8List.sublistView(out, 0, out.length - pad);
  }

  /// `/api/xxx` -> `/eapi/xxx`
  static String eapiPath(String uri) => uri.replaceFirst('/api/', '/eapi/');

  static String eapiUrl(
    String uri, {
    String domain = 'https://interface.music.163.com',
  }) => '$domain${eapiPath(uri)}';

  // ---- weapi ------------------------------------------------------------
  //
  // Ported from the original `NeteaseWireCodec.encodeRequest` (weapi branch)
  // and `utils/encrypt/RSA.kt`: AES-128-CBC/PKCS5 with the fixed IV
  // 0102030405060708, a first pass under the shared key and a second pass
  // under the per-request secret, then `encSecKey` = RSA(secret) with the
  // public modulus below. The plugin supplies the 16-char secret.

  static const String weapiFirstKey = '0CoJUm6Qyw8W8jud';
  static const String _rsaExponent = '010001';
  static const String _rsaModulus =
      '00e0b509f6259df8642dbc35662901477df22677ec152b5ff68ace615bb7b725'
      '152b3ab17a876aea8a5aa76d2e417629ec4ee341f56135fccf695280104e0312'
      'ecbda92557c93870114af6c9d05c4f7f0c3685b7a46bee255932575cce10b424'
      'd813cfe4875d3e82047b97ddef52741d546b8e289dc6935b3ece0462db0a22b8e7';

  static final Uint8List _weapiIvBytes =
      Uint8List.fromList(utf8.encode(weapiIv));

  static Uint8List _aesCbcEncrypt(Uint8List data, String key) {
    final cipher = CBCBlockCipher(AESEngine())
      ..init(
        true,
        ParametersWithIV(
          KeyParameter(Uint8List.fromList(utf8.encode(key))),
          _weapiIvBytes,
        ),
      );
    final padded = _pkcs7Pad(data, cipher.blockSize);
    final out = Uint8List(padded.length);
    for (var off = 0; off < padded.length; off += cipher.blockSize) {
      cipher.processBlock(padded, off, out, off);
    }
    return out;
  }

  /// `RSA.kt`: reverse the secret, treat it as a big-endian integer, raise it
  /// to `010001` modulo the public modulus and left-pad the hex to 256.
  static String rsaEncrypt(String text) {
    final reversed = String.fromCharCodes(text.runes.toList().reversed);
    final hex = utf8
        .encode(reversed)
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    final value = BigInt.parse(hex, radix: 16);
    final exponent = BigInt.parse(_rsaExponent, radix: 16);
    final modulus = BigInt.parse(_rsaModulus, radix: 16);
    return value.modPow(exponent, modulus).toRadixString(16).padLeft(256, '0');
  }

  /// The `params` / `encSecKey` form fields for a weapi call.
  static Map<String, String> weapiFields(String json, String secret) {
    final first = base64.encode(
      _aesCbcEncrypt(Uint8List.fromList(utf8.encode(json)), weapiFirstKey),
    );
    final second = base64.encode(
      _aesCbcEncrypt(Uint8List.fromList(utf8.encode(first)), secret),
    );
    return <String, String>{'params': second, 'encSecKey': rsaEncrypt(secret)};
  }
}
