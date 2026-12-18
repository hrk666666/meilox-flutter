import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// Push a screen using the library's page route, so transitions keep the
/// rounded-corner clipping and swipe-back behaviour of the design system.
Future<T?> pushGlassRoute<T>(
  BuildContext context,
  WidgetBuilder builder, {
  bool fullscreenDialog = false,
}) {
  return Navigator.of(context).push<T>(
    GlassPageRoute(builder: builder, fullscreenDialog: fullscreenDialog),
  );
}
