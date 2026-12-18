import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../domain/models.dart';
import '../tokens/tokens.dart';
import 'mini_player.dart';
import '../icons/sf_icon.dart';

/// The compact bottom bar.
///
/// This is the form the original shows when the navigation collapses: a
/// circular glass button on the left, the mini player in the middle, and a
/// circular glass button on the right. The middle tabs are folded away and
/// only the two pinned destinations — home and search — stay on screen.
///
/// Uses official components only: [GlassIconButton] for the two circular
/// controls and [MiniPlayer] for the centre capsule.
class CompactBottomBar extends StatelessWidget {
  const CompactBottomBar({
    super.key,
    required this.track,
    this.onHome,
    this.onSearch,
    this.onOpenPlayer,
  });

  final Track track;
  final VoidCallback? onHome;
  final VoidCallback? onSearch;
  final VoidCallback? onOpenPlayer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        T.pageH,
        0,
        T.pageH,
        T.barBottomMargin,
      ),
      child: Row(
        children: [
          GlassIconButton(
            icon: SfIcon(
              SfSymbols.houseFill,
              size: 20,
              color: T.contentOf(context),
            ),
            size: T.compactControl,
            onPressed: onHome ?? () {},
            semanticLabel: '首页',
          ),
          const SizedBox(width: 10),
          Expanded(
            child: MiniPlayer(track: track, onTap: onOpenPlayer),
          ),
          const SizedBox(width: 10),
          GlassIconButton(
            icon: SfIcon(
              SfSymbols.magnifyingglass,
              size: 20,
              color: T.contentOf(context),
            ),
            size: T.compactControl,
            onPressed: onSearch ?? () {},
            semanticLabel: '搜索',
          ),
        ],
      ),
    );
  }
}
