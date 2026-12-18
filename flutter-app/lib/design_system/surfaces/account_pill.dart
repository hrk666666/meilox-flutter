import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../motion/collapsing.dart';
import '../tokens/tokens.dart';
import '../icons/sf_icon.dart';

/// The account avatar button in the top-right corner.
///
/// Original `globalProfileHeaderAction` (`GlobalProfileAvatarButton.kt`)
/// renders a single circular profile image — no extra glyph slots. The glass
/// capsule is provided by the pinned bar that hosts this item.
class AccountPill extends StatelessWidget
    implements PinnedBarActionConvertible {
  const AccountPill({super.key});

  @override
  GlassBarItem toGlassBarItem() => GlassBarItem.custom(child: this);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Container(
        width: 32,
        height: 32,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFE7E3DC), Color(0xFF9A958C)],
          ),
        ),
        alignment: Alignment.center,
        child: const SfIcon(
          SfSymbols.personFill,
          size: 18,
          color: Color(0xFFFFFFFF),
        ),
      ),
    );
  }
}

/// Search field, using the library's own GlassSearchBar.
