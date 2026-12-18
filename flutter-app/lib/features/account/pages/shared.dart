part of '../account_pages.dart';

final _s = SettingsStore.I;
bool get _loggedIn => _s.b('account.loggedIn', false);

// ---------------------------------------------------------------------------
// account/login — 网易云登录
// ---------------------------------------------------------------------------
