import 'package:cupertino_ui/cupertino_ui.dart';

import '../../api/music_repository.dart';
import '../../design_system/design_system.dart';
import '../../domain/models.dart';
import '../../pages/track_actions.dart';
import 'model/feed_section.dart';
import '../../state/playback_state.dart';
import 'sections/section_builder.dart';
import 'widgets/home_greeting.dart';

/// The home feed shell.
///
/// The page owns only chrome and data loading; every content block is a
/// section built from [HomeFeed] via [buildFeedSection]. The upstream
/// counterpart is `HomeScreen.kt` -> `SourceFeedScreen(FeedKind.HOME)`,
/// which is a 10-line shell over a data-driven feed.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.tabIndex,
    required this.onTabSelected,
    required this.onOpenPlayer,
  });

  final int tabIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onOpenPlayer;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _repo = MusicRepository();
  late Future<LoadState<List<Track>>> _feed;
  late Future<LoadState<List<Playlist>>> _playlists;
  late Future<LoadState<List<HeroCard>>> _hero;
  late Future<LoadState<List<Playlist>>> _albums;
  late Future<LoadState<List<Artist>>> _artists;
  late Future<LoadState<List<Playlist>>> _grid;

  /// Section order is data, not code: swap this for a provider-supplied
  /// [HomeFeed] and the page layout follows.
  final HomeFeed _layout = HomeFeed.defaultLayout;

  @override
  void initState() {
    super.initState();
    _feed = _repo.homeTracks();
    _playlists = _repo.playlists();
    _hero = _repo.heroCards();
    _albums = _repo.albums();
    _artists = _repo.artists();
    _grid = _repo.categoryPlaylists('全部');
  }

  void _openPlaylist(Playlist playlist) {
    // The id travels as a route argument; no global state is written.
    Navigator.of(context).pushNamed('playlist', arguments: playlist.id);
  }

  @override
  Widget build(BuildContext context) {
    final device = deviceInfoOf(context);
    final showsLargeTitle = !device.usesWideLayout;
    final data = HomeSectionContext(
      hero: _hero,
      playlists: _playlists,
      tracks: _feed,
      albums: _albums,
      artists: _artists,
      gridPlaylists: _grid,
      onOpenEveryday: () => Navigator.of(context).pushNamed('everyday'),
      onOpenPlayer: widget.onOpenPlayer,
      onOpenPlaylist: _openPlaylist,
      onPlayTrack: (track) {
        playTrack(track, autoplay: true);
        widget.onOpenPlayer();
      },
      onShowTrackActions: (ctx, track) => showTrackActions(ctx, track),
      onOpenAlbum: (id) =>
          Navigator.of(context).pushNamed('album', arguments: id),
      onOpenArtist: (id) =>
          Navigator.of(context).pushNamed('artist', arguments: id),
    );

    // Reference screenshot 01-home shows the greeting as the page's large
    // title ("夜深了"), not the tab label; the original swaps the first HERO
    // section title with `DateUtils.getGreeting()` (SourceBrowseScreen.kt:362).
    final greeting = HomeGreeting.greetingFor(DateTime.now().hour);
    return CollapsingGlassPage(
      title: greeting,
      showsLargeTitle: showsLargeTitle,
      showBack: false,
      appBarActions: const [AccountPill()],
      bottomBar: buildRootTabBar(
        context,
        index: widget.tabIndex,
        onSelected: widget.onTabSelected,
        accessory: ValueListenableBuilder<Track>(
          valueListenable: currentTrack,
          builder: (_, t, _) => MiniPlayer(
            track: t,
            onTap: widget.onOpenPlayer,
            wide: device.topBarMode,
          ),
        ),
      ),
      bodyBuilder: (context, controller, collapse) {
        final children = <Widget>[
          if (showsLargeTitle)
            FadingLargeTitle(text: greeting, collapse: collapse),
        ];
        for (final spec in _layout.sections) {
          children.addAll(buildFeedSection(context, spec, data));
        }
        children.add(
          // Reserve room for the floating mini player and tab bar so the last
          // row is never covered.
          SizedBox(height: bottomChromeReservation(context) + 12),
        );
        return ListView(
          controller: controller,
          padding: EdgeInsets.only(
            top:
                MediaQuery.paddingOf(context).top +
                (showsLargeTitle ? 44 : T.toolbarH),
            bottom:
                bottomChromeReservation(context) +
                MediaQuery.paddingOf(context).bottom,
          ),
          children: children,
        );
      },
    );
  }
}
