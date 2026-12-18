part of '../social_pages.dart';

final _s = SettingsStore.I;
bool get _signedIn => _s.b('account.loggedIn', false);

// ---------------------------------------------------------------------------
// private_messages — 私信
// ---------------------------------------------------------------------------
