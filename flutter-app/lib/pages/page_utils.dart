import 'package:cupertino_ui/cupertino_ui.dart';

/// Pushes a named route on the app's navigator.
void go(BuildContext context, String route) {
  Navigator.of(context).pushNamed(route);
}

/// Pushes a named route carrying an explicit argument (e.g. a playlist id),
/// instead of writing it into a global.
void goWith(BuildContext context, String route, Object? argument) {
  Navigator.of(context).pushNamed(route, arguments: argument);
}

/// Shows a Cupertino alert dialog with a single confirm button.
Future<void> showInfoDialog(
  BuildContext context, {
  required String title,
  String? message,
  String confirm = '好',
}) {
  return showCupertinoDialog<void>(
    context: context,
    builder: (ctx) => CupertinoAlertDialog(
      title: Text(title),
      content: message == null ? null : Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(message),
      ),
      actions: [
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(confirm),
        ),
      ],
    ),
  );
}

/// Shows a two-button confirmation dialog.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  String confirm = '确认',
  String cancel = '取消',
  bool destructive = false,
}) async {
  final ok = await showCupertinoDialog<bool>(
    context: context,
    builder: (ctx) => CupertinoAlertDialog(
      title: Text(title),
      content: message == null ? null : Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(message),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(cancel),
        ),
        CupertinoDialogAction(
          isDestructiveAction: destructive,
          isDefaultAction: true,
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return ok ?? false;
}
