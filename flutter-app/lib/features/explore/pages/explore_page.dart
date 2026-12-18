import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../api/music_repository.dart';
import '../../../domain/models.dart';
import '../../../state/playback_state.dart';
import '../../../state/settings_store.dart';
import '../../../design_system/design_system.dart';
import '../../../pages/shell.dart';
import '../../../design_system/icons/sf_icon.dart';

class _Category {
  const _Category(this.label, this.glyph, this.a, this.b, this.icon);
  final String label;
  final String glyph;
  final Color a;
  final Color b;
  final SfSymbol icon;
}

const _categories = <_Category>[
  _Category(
    '排行榜',
    '',
    Color(0xFF8E7BFF),
    Color(0xFF6A5AE0),
    SfSymbols.chartBarXaxis,
  ),
  _Category(
    '播客',
    '',
    Color(0xFFE86A6A),
    Color(0xFFCC4B4B),
    SfSymbols.dotRadiowavesLeftAndRight,
  ),
  _Category(
    '华语',
    '',
    Color(0xFF4FB8C8),
    Color(0xFF2E8FA0),
    SfSymbols.musicNote,
  ),
  _Category(
    '欧美',
    '',
    Color(0xFF5B8DEF),
    Color(0xFF3A63C8),
    SfSymbols.safari,
  ),
  _Category(
    '日语',
    '',
    Color(0xFFE87BAF),
    Color(0xFFC8558A),
    SfSymbols.sparkles,
  ),
  _Category(
    '韩语',
    '',
    Color(0xFF9B7BE8),
    Color(0xFF7554C8),
    SfSymbols.sparkles,
  ),
  _Category(
    '粤语',
    '',
    Color(0xFF6FC8A0),
    Color(0xFF3E9C74),
    SfSymbols.musicNoteList,
  ),
  _Category(
    '流行',
    '',
    Color(0xFFE8A05B),
    Color(0xFFC87A33),
    SfSymbols.rectangleStack,
  ),
];

class ExplorePage extends StatefulWidget {
  const ExplorePage({
    super.key,
    required this.tabIndex,
    required this.onTabSelected,
    required this.onOpenPlayer,
  });

  final int tabIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onOpenPlayer;

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final _repo = MusicRepository();
  late final Future<LoadState<List<HeroCard>>> _hero = _repo.heroCards();

  @override
  Widget build(BuildContext context) {
    return CollapsingGlassPage(
      title: '发现',
      // MeiloX: `showsLargeTitle = !device.usesWideLayout`.
      showsLargeTitle: !deviceInfoOf(context).usesWideLayout,
      showBack: false,
      background: ColoredBox(color: T.bgOf(context)),
      appBarActions: [
        GlassIconButton(
          icon: const SfIcon(SfSymbols.magnifyingglass, size: 20),
          onPressed: () => Navigator.of(context).pushNamed('search'),
        ),
        const SizedBox(width: 8),
      ],
      bottomBar: buildRootTabBar(
        context,
        index: widget.tabIndex,
        onSelected: widget.onTabSelected,
        accessory: ValueListenableBuilder<Track>(
        valueListenable: currentTrack,
        builder: (_, t, _) => MiniPlayer(track: t, onTap: widget.onOpenPlayer),
      ),
      ),
      bodyBuilder: (context, controller, collapse) => ListView(
        controller: controller,
        padding: EdgeInsets.only(
          top: MediaQuery.paddingOf(context).top +
              (deviceInfoOf(context).usesWideLayout ? T.toolbarH : 44),
          bottom: bottomChromeReservation(context),
        ),
        children: [
          const SizedBox(height: 4),
          FadingLargeTitle(text: '发现', collapse: collapse),
          SizedBox(
            height: T.heroH + 16,
            child: FutureBuilder<LoadState<List<HeroCard>>>(
              future: _hero,
              builder: (context, snap) {
                final state = snap.data;
                final cards = state is LoadData<List<HeroCard>>
                    ? state.value
                    : const <HeroCard>[];
                if (cards.isEmpty) return const SizedBox.shrink();
                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(T.pageH, 16, T.pageH, 0),
                  itemCount: cards.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => HeroTile(
                    card: cards[i],
                    onTap: i == 0
                        ? () => Navigator.of(context).pushNamed('everyday')
                        : widget.onOpenPlayer,
                  ),
                );
              },
            ),
          ),
          const SectionTitle('浏览类别'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: T.pageH),
            child: GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: 96,
              ),
              itemCount: _categories.length,
              itemBuilder: (_, i) => GestureDetector(
                onTap: () {
                  final c = _categories[i];
                  if (c.label == '播客') {
                    Navigator.of(context).pushNamed('podcasts');
                  } else {
                    SettingsStore.I.set('playlist.category', c.label);
                    Navigator.of(context).pushNamed('playlist_category');
                  }
                },
                child: _CategoryCard(c: _categories[i]),
              ),
            ),
          ),
          SizedBox(height: bottomChromeReservation(context) + 12),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.c});
  final _Category c;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(T.rCard),
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [c.a, c.b],
              ),
            ),
          ),
          Positioned(
            right: -6,
            top: -10,
            child: SfIcon(
              c.icon,
              size: 84,
              color: const Color(0xFFFFFFFF).withValues(alpha: 0.16),
            ),
          ),
          Positioned(
            left: 14,
            bottom: 12,
            child: Text(
              c.label,
              style: const TextStyle(
                fontFamily: T.font,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Color(0xFFFFFFFF),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
