/// Data-driven description of the home feed.
///
/// Mirrors the upstream `SourceFeedLayout` contract
/// (`MeiloX/app/src/main/java/com/ljyh/mei/source/api/SourceContent.kt`):
/// the feed is an ordered list of typed sections, and the page shell only
/// dispatches each section to its builder. A source plugin (or the built-in
/// service adapter) decides which sections appear and in what order.
library;

/// The section types the home feed can render.
///
/// The upstream enum also lists `ALBUMS`, `ARTISTS` and `GRID`; they are
/// declared here so the model is a faithful mirror, and
/// `section_builder.dart` renders them once a provider supplies data for
/// them.
enum FeedSectionKind { hero, playlists, tracks, albums, artists, grid }

/// One section of the feed: a kind, an optional title and an optional fixed
/// height for horizontal rails.
class FeedSectionSpec {
  const FeedSectionSpec({
    required this.kind,
    this.title,
    this.subtitle,
    this.height,
    this.limit,
  });

  final FeedSectionKind kind;
  final String? title;

  /// Optional caption under the section title (original 01-home shows
  /// "为你推荐" with "来自网易云音乐" beneath).
  final String? subtitle;
  final double? height;
  final int? limit;
}

/// The whole feed: an ordered list of sections.
class HomeFeed {
  const HomeFeed(this.sections);

  final List<FeedSectionSpec> sections;

  /// The default layout used when the service returns the built-in feed.
  ///
  /// Order and titles mirror the Android home (`SourceFeedScreen` ->
  /// `SourceFeedLayout`): hero promos, playlist rail, then the daily track
  /// list.
  static const defaultLayout = HomeFeed([
    FeedSectionSpec(
      kind: FeedSectionKind.hero,
      title: '为你推荐',
      subtitle: '来自网易云音乐',
      height: 320,
    ),
    FeedSectionSpec(
      kind: FeedSectionKind.playlists,
      title: '每日推荐',
      height: 200,
    ),
    FeedSectionSpec(kind: FeedSectionKind.albums, title: '新碟上架', height: 200),
    FeedSectionSpec(kind: FeedSectionKind.artists, title: '热门歌手', height: 178),
    FeedSectionSpec(kind: FeedSectionKind.tracks, title: '为你精选'),
    FeedSectionSpec(kind: FeedSectionKind.grid, title: '精选歌单九宫格'),
  ]);
}
