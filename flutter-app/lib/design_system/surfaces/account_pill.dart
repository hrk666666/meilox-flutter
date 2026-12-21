import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../domain/models.dart';
import '../../state/settings_store.dart';
import '../motion/collapsing.dart';
import '../icons/sf_icon.dart';
import 'artwork.dart';

/// Account avatar used in the pinned navigation bar.
class AccountPill extends StatelessWidget
    implements PinnedBarActionConvertible {
  const AccountPill({super.key});

  @override
  GlassBarItem toGlassBarItem() => GlassBarItem.custom(child: this);

  @override
  Widget build(BuildContext context) {
    final settings = SettingsStore.I;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, child) {
        final signedIn = settings.b('account.loggedIn', false);
        final avatar = signedIn ? settings.s('account.avatarUrl', '') : '';
        return Semantics(
          button: true,
          label: signedIn ? '个人主页' : '登录',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () =>
                Navigator.of(context)
                    .pushNamed(signedIn ? 'account/home' : 'account/login'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: SizedBox(
                width: 32,
                height: 32,
                child: avatar.isEmpty
                    ? child
                    : Artwork(
                        palette: const Palette(
                          Color(0xFFE7E3DC),
                          Color(0xFF9A958C),
                        ),
                        glyph: '',
                        imageUrl: avatar,
                        radius: 16,
                      ),
              ),
            ),
          ),
        );
      },
      child: Container(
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
