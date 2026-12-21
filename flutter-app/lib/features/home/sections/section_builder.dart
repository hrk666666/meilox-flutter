import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../design_system/design_system.dart';
import '../../../domain/models.dart';
import '../../../pages/track_actions.dart';
import '../model/feed_section.dart';

const _palette = Palette(
  Color(0xFF5F6882),
  Color(0xFF8997B6),
  Color(0xFF34405B),
);

class HomeFeedSection extends StatelessWidget {
  const HomeFeedSection({
    super.key,
    required this.section,
    required this.title,
    required this.onCard,
    required this.onPlay,
  });

  final FeedSection section;
  final String title;
  final ValueChanged<FeedCard> onCard;
  final ValueChanged<Track> onPlay;

  @override
  Widget build(BuildContext context) {
    final wide = deviceInfoOf(context).usesWideLayout;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              title,
              style: TextStyle(
                fontFamily: T.font,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: T.contentOf(context),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        if (section.songs && section.tracks.isNotEmpty)
          LayoutBuilder(
            builder: (context, constraints) {
              final width = (constraints.maxWidth - 52).clamp(200.0, 480.0);
              final count = (section.tracks.length / 3).ceil();
              return SizedBox(
                height: 3 * T.rowH,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: count,
                  separatorBuilder: (_, _) => SizedBox(width: wide ? 16 : 12),
                  itemBuilder: (context, page) {
                    final tracks = section.tracks.skip(page * 3).take(3);
                    return SizedBox(
                      width: width,
                      child: Column(
                        children: [
                          for (final track in tracks)
                            SongTile(
                              track: track,
                              trailing: TrackMenuButton(track: track),
                              onTap: () => onPlay(track),
                              onLongPress: () =>
                                  showTrackActions(context, track),
                              showSeparator: false,
                            ),
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          )
        else
          _cards(wide),
      ],
    );
  }

  Widget _cards(bool wide) {
    final cardWidth = wide ? 188.8 : 146.0;
    return SizedBox(
      height: section.hero ? (wide ? 320 : 300) : cardWidth + 66,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: section.cards.length,
        separatorBuilder: (_, _) =>
            SizedBox(width: section.hero ? 24 : (wide ? 16 : 12)),
        itemBuilder: (_, index) {
          final card = section.cards[index];
          if (section.hero) {
            return HeroTile(
              width: wide ? 240 : 225,
              height: wide ? 320 : 300,
              card: HeroCard(
                kind: '',
                title: card.title,
                subtitle: card.subtitle,
                palette: _palette,
                art: '',
                imageUrl: card.artwork,
                iconUrl: card.icon,
              ),
              onTap: () => onCard(card),
            );
          }
          return PlaylistTile(
            width: cardWidth,
            titleLines: card.titleLines,
            coverCaption: card.caption,
            playlist: Playlist(
              title: card.title,
              subtitle: card.subtitle,
              palette: _palette,
              glyph: '',
              coverUrl: card.artwork,
            ),
            onTap: () => onCard(card),
          );
        },
      ),
    );
  }
}
