import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../design_system/design_system.dart';
import '../../../domain/models.dart';
import '../../../api/music_repository.dart';

/// The hero rail: today's recommended song and the first personalised
/// playlist cover, rendered as 225×300 cards in a horizontal list.
///
/// Extracted from the former monolithic `HomePage`; behaviour is unchanged.
class HeroSection extends StatelessWidget {
  const HeroSection({
    super.key,
    required this.future,
    required this.onOpenEveryday,
    required this.onOpenPlayer,
    this.height = 320,
  });

  final Future<LoadState<List<HeroCard>>> future;
  final VoidCallback onOpenEveryday;
  final VoidCallback onOpenPlayer;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: FutureBuilder<LoadState<List<HeroCard>>>(
        future: future,
        builder: (context, snap) {
          final state = snap.data;
          final cards = state is LoadData<List<HeroCard>>
              ? state.value
              : const <HeroCard>[];
          if (cards.isEmpty) return const SizedBox.shrink();
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: T.pageH),
            itemCount: cards.length,
            separatorBuilder: (_, _) => const SizedBox(width: T.heroSpacing),
            itemBuilder: (_, i) => HeroTile(
              card: cards[i],
              onTap: i == 0 ? onOpenEveryday : onOpenPlayer,
            ),
          );
        },
      ),
    );
  }
}
