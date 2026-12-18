import 'package:cupertino_ui/cupertino_ui.dart';

Widget artworkNetworkImage(String url, {BoxFit fit = BoxFit.cover}) {
  return Image.network(
    url,
    fit: fit,
    errorBuilder: (_, _, _) => const SizedBox.shrink(),
  );
}
