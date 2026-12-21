import '../../../api/plugin_backed_repository.dart';
import '../../../domain/models.dart';

class HomeFeed {
  const HomeFeed(this.sections, {this.nextCursor});
  final List<FeedSection> sections;
  final String? nextCursor;

  factory HomeFeed.fromSource(Object? response) {
    if (response is! Map<String, dynamic> || response['sections'] is! List) {
      throw const FormatException('首页数据格式无效');
    }
    final cursor = response['nextCursor'];
    return HomeFeed(
      [
            for (final row
                in (response['sections'] as List)
                    .whereType<Map<String, dynamic>>())
              FeedSection.fromSource(row),
          ]
          .where(
            (section) => section.cards.isNotEmpty || section.tracks.isNotEmpty,
          )
          .toList(),
      nextCursor:
          response['hasMore'] == true && cursor is String && cursor.isNotEmpty
          ? cursor
          : null,
    );
  }
}

class FeedSection {
  const FeedSection({
    required this.id,
    required this.title,
    this.hero = false,
    this.songs = false,
    this.cards = const [],
    this.tracks = const [],
  });

  final String id;
  final String title;
  final bool hero;
  final bool songs;
  final List<FeedCard> cards;
  final List<Track> tracks;

  factory FeedSection.fromSource(Map<String, dynamic> row) {
    final items = (row['items'] as List? ?? [])
        .whereType<Map<String, dynamic>>();
    final tracks = tracksFromPluginResult({
      'items': items.where((item) => item['type'] == 'track').toList(),
    });
    final cards = (row['cards'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(FeedCard.fromSource)
        .where((card) => card.title.isNotEmpty)
        .toList();
    final layout = row['layout'];
    return FeedSection(
      id: row['id']?.toString() ?? '',
      title: row['title']?.toString() ?? '',
      hero: layout == 'HERO',
      songs: layout == 'TRACKS',
      cards: cards.isNotEmpty
          ? cards
          : items.map(FeedCard.fromItem).nonNulls.toList(),
      tracks: tracks,
    );
  }
}

class FeedCard {
  const FeedCard({
    required this.title,
    required this.target,
    this.subtitle = '',
    this.artwork,
    this.icon,
    this.caption = '',
    this.titleLines = 2,
    this.playCount,
  });

  final String title;
  final String subtitle;
  final String? artwork;
  final String? icon;
  final String caption;
  final int titleLines;
  final int? playCount;

  String? get contentType {
    final ref = target['contentRef'];
    return ref is Map ? ref['type'] as String? : null;
  }

  int? get contentId {
    final ref = target['contentRef'];
    return ref is Map ? int.tryParse(ref['contentId'].toString()) : null;
  }

  final Map<String, dynamic> target;

  factory FeedCard.fromSource(Map<String, dynamic> row) => FeedCard(
    title: row['title']?.toString() ?? '',
    subtitle: row['subtitle']?.toString() ?? '',
    artwork: row['artworkUrl'] as String?,
    icon: row['iconUrl'] as String?,
    caption: (row['coverCaptions'] as List? ?? []).whereType<String>().join(
      '\n',
    ),
    titleLines: row['titleMaxLines'] == 1 ? 1 : 2,
    target: row['target'] is Map<String, dynamic>
        ? row['target'] as Map<String, dynamic>
        : const {},
  );

  static FeedCard? fromItem(Map<String, dynamic> item) {
    final type = item['type'];
    final value = item[type];
    if (value is! Map<String, dynamic>) return null;
    final id = value['${type}Id'];
    final title = value['title'] ?? value['name'];
    if (id == null || title is! String || title.isEmpty) return null;
    final artists = (value['artists'] as List? ?? []).whereType<Map>();
    final subtitle =
        value['subtitle']?.toString() ??
        value['creatorName']?.toString() ??
        artists.map((artist) => artist['name']).whereType<String>().join(' / ');
    return FeedCard(
      title: title,
      subtitle: subtitle,
      artwork: value['artworkUrl'] as String?,
      playCount: int.tryParse(value['playCount'].toString()),
      target: {
        'kind': 'content',
        'contentRef': {'type': type, 'contentId': id},
      },
    );
  }
}
