part of '../setting_pages.dart';

final _s = SettingsStore.I;

/// Helper: rebuild the page when any preference changes.

class PrefBuilder extends StatelessWidget {
  const PrefBuilder({super.key, required this.builder});
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _s,
      builder: (context, _) => builder(context),
    );
  }
}

// ---------------------------------------------------------------------------
// setting — 设置
// ---------------------------------------------------------------------------
