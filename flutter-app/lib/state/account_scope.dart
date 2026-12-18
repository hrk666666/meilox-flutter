import 'settings_store.dart';

/// Account scope written into every [MediaRef.accountId].
///
/// Mirrors the original `SourceAccountRef.instanceId / accountId`: media
/// resolved while signed in carries the provider account id (NetEase uid);
/// anonymous browsing carries an empty id. Queue snapshots and identity
/// comparisons are keyed by this value, so accounts never collide.
String accountScopeId() {
  final uid = SettingsStore.I.s('account.accountId', '');
  if (uid.isNotEmpty) return uid;
  if (SettingsStore.I.b('account.loggedIn', false)) return 'cookie';
  return '';
}
