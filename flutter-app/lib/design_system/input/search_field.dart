import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../containers/mei_ui.dart';
import '../tokens/tokens.dart';

/// Search field, using the library's own GlassSearchBar.
class SearchField extends StatelessWidget {
  const SearchField({super.key, this.hint = '搜索', this.onTap});
  final String hint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: T.pageH),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: MeiSearchBar(placeholder: hint, enabled: false),
      ),
    );
  }
}

/// Horizontal category chips, using the library's GlassToggle.button.
