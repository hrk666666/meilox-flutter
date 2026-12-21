import 'bundled_netease_source.dart';

/// Use the bundled source's social contract, including its cursor handling.
class NeteaseSocial {
  static Future<Object?> invoke(
    String action,
    Map<String, dynamic> parameters,
  ) => BundledNeteaseSource.feature('social', action, parameters);
}
