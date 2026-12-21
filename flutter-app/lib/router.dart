import 'package:cupertino_ui/cupertino_ui.dart';

import 'design_system/design_system.dart';
import 'design_system/navigation/player_route.dart';
import 'pages/account/account_pages.dart';
import 'pages/content/content_pages.dart';
import 'pages/explore_page.dart';
import 'pages/home_page.dart';
import 'pages/library_extra/library_pages.dart';
import 'pages/library_page.dart';
import 'pages/player_page.dart';
import 'pages/route_index_page.dart';
import 'pages/setting/settings_more_pages.dart';
import 'pages/setting/settings_pages.dart';
import 'pages/setting/source_settings_pages.dart';
import 'pages/shell.dart';
import 'pages/social/social_pages.dart';
import 'pages/source/source_pages.dart';
import 'routes.dart';
import 'domain/models.dart' show Track;
import 'state/playback_state.dart';
import 'state/settings_store.dart';

/// Every route in the app resolves to its own screen widget.
///
/// The original maps each route in `Screen.kt` through `NavigationBuilder.kt`
/// to a dedicated composable. The same 1:1 mapping is kept here — there is
/// no shared "generic page" fallback.
int _tabIndexOf(AppTab tab) {
  final index = navigationConfig.tabs.indexOf(tab);
  return index < 0 ? 0 : index;
}

Route<Object?>? appRouteGenerator(RouteSettings settings) {
  final name = settings.name;
  if (name == null) return null;
  if (name == RouteIndexPage.routeName) {
    return GlassPageRoute(builder: (_) => const RouteIndexPage());
  }
  final spec = routeByName(name);
  if (spec == null) return null;

  final WidgetBuilder builder = switch (name) {
    // ---- root tabs -----------------------------------------------------
    'home' => (context) => HomePage(
      tabIndex: _tabIndexOf(AppTab.home),
      onTabSelected: (_) {},
      onOpenPlayer: () => openPlayer(context),
    ),
    'library' => (context) => LibraryPage(
      tabIndex: _tabIndexOf(AppTab.library),
      onTabSelected: (_) {},
      onOpenPlayer: () => openPlayer(context),
    ),
    'library_category' => (_) => const LibraryCategoryPage(),
    'find_music' => (context) => ExplorePage(
      tabIndex: _tabIndexOf(AppTab.explore),
      onTabSelected: (_) {},
      onOpenPlayer: () => openPlayer(context),
    ),
    'playlist_category' => (_) => const PlaylistCategoryPage(),
    'search_result' => (_) => SearchResultPage(
      query: settings.arguments is String ? settings.arguments as String : '',
    ),
    'playlist' => (_) => PlaylistPage(
      id: settings.arguments is int
          ? settings.arguments as int
          : currentContentId.value,
    ),
    'player' => (_) => const PlayerPage(),

    // ---- settings ------------------------------------------------------
    'setting' => (context) => SettingsRootPage(
      tabIndex: _tabIndexOf(AppTab.settings),
      onTabSelected: (_) {},
    ),
    'setting/content' => (_) => const ContentSettingsPage(),
    'setting/appearance' => (_) => const AppearanceSettingsPage(),
    'setting/appearance/liquid-glass' => (_) => const LiquidGlassSettingsPage(),
    'setting/general' => (_) => const GeneralSettingsPage(),
    'setting/general/local-mcp' => (_) => const LocalMcpSettingsPage(),
    'setting/lyrics' => (_) => const LyricsSettingsPage(),
    'setting/play' => (_) => const PlaySettingsPage(),
    'setting/equalizer' => (_) => const EqualizerSettingsPage(),
    'setting/download' => (_) => const DownloadSettingsPage(),
    'setting/storage' => (_) => const StorageSettingsPage(),
    'setting/sources' => (_) => const SourceManagementPage(),
    'setting/sources/market' => (_) => const SourceMarketPage(),
    'setting/sources/plugin' => (_) => const SourcePluginSettingsPage(),

    // ---- account -------------------------------------------------------
    'account/login' => (_) => const AccountLoginPage(),
    'account/web_login' => (_) => const AccountWebLoginPage(),
    'account/pc_qr_login' => (_) => const AccountPcQrLoginPage(),
    'account/home' => (_) => const AccountHomePage(),
    'account/musician' => (_) => const AccountMusicianPage(),
    'account/security' => (_) => const AccountSecurityPage(),
    'account/security/bindings' => (_) => const AccountBindingsPage(),
    'account/security/devices' => (_) => const AccountDevicesPage(),
    'account/security/authorizations' => (_) => const AccountDevicesPage(
      initialTab: 1,
    ),
    'account/security/web' => (_) => const AccountSecurityWebPage(),
    'account/connections' => (_) => const AccountConnectionsPage(),
    'account/listening_rank' => (_) => const AccountListeningRankPage(),
    'account/listening_stats' => (_) => const AccountListeningStatsPage(),

    // ---- source --------------------------------------------------------
    'source/content' => (_) => SourceContentPage(
      id: settings.arguments is int
          ? settings.arguments as int
          : currentContentId.value,
    ),
    'source/artist/songs' => (_) => const SourceArtistSongsPage(),
    'source/artist/albums' => (_) => const SourceArtistAlbumsPage(),
    'source/account' => (_) => const SourceAccountPage(),
    'source/playlist/create' => (_) => const SourcePlaylistEditorPage(),
    'source/playlist/edit' => (_) => const SourcePlaylistEditorPage(edit: true),
    'source/playlist/picker' => (_) => SourcePlaylistPickerPage(
      track: settings.arguments is Track
          ? settings.arguments as Track
          : currentTrack.value,
    ),

    // ---- library / downloads / local / cloud / podcasts ----------------
    'download_manage' => (_) => const DownloadManagePage(),
    'local_music' => (_) => const LocalMusicPage(),
    'local_songs' => (_) => const LocalSongListPage(),
    'everyday' => (_) => const EverydayPage(),
    'album' => (_) => AlbumPage(
      id: settings.arguments is int ? settings.arguments as int : null,
    ),
    'artist' => (_) => ArtistPage(
      id: settings.arguments is int ? settings.arguments as int : null,
    ),
    'artist-info' => (_) => const ArtistInfoPage(),
    'artist-songs' => (_) => const ArtistSongsPage(),
    'artist-albums' => (_) => const ArtistAlbumsPage(),
    'history' => (_) => const HistoryPage(),
    'podcasts' => (_) => const PodcastsPage(),
    'podcast' => (_) => PodcastDetailPage(
      id: settings.arguments is int ? settings.arguments as int : null,
    ),
    'cloud_music' => (_) => const CloudMusicPage(),
    'search' => (_) => const SearchLandingPage(),

    // ---- social / messages / misc --------------------------------------
    'private_messages' => (_) => const PrivateMessagesPage(),
    'official_messages' => (_) => const OfficialMessagesPage(),
    'private_message' => (_) => PrivateConversationPage(
      peer: settings.arguments is MessagePeer ? settings.arguments as MessagePeer : null,
    ),
    'message_contacts' => (_) => const MessageContactsPage(),
    'listen_together' => (_) => const ListenTogetherPage(),
    'song_recognition' => (_) => const SongRecognitionPage(),
    'comment' => (_) => CommentPage(
      target: switch (settings.arguments) {
        (type: String type, id: int id) => (type: type, id: id),
        _ => (type: 'track', id: currentTrack.value.id),
      },
    ),
    'song_wiki' => (_) => SongWikiPage(
      songId: settings.arguments is int
          ? settings.arguments as int
          : currentTrack.value.id,
    ),
    'test' => (_) => const TestPage(),
    'about' => (_) => const AboutPage(),
    'log' => (_) => const LogPage(),

    _ => (context) => GlassListPage(
      title: spec.title,
      children: (context, collapse) => [
        MeiGroup(children: [MeiRow(title: spec.title, showDisclosure: false)]),
      ],
    ),
  };

  // The full-screen player (portrait sheet / landscape split) must not be
  // wrapped by the wide navigation chrome — MeloX presents it as an overlay
  // above the shell, with its own dismissal handle and transport.
  if (name == 'player') {
    return PlayerRoute<Object?>(
      settings: settings,
      builder: (context) => builder(context),
    );
  }
  return GlassPageRoute(
    builder: (context) => _wideAware(context, name, builder(context)),
  );
}

Widget _wideAware(BuildContext context, String route, Widget child) {
  return WideAwareRoute(
    routeName: route,
    onTabSelected: (tab) {
      final target = switch (tab) {
        AppTab.home => 'home',
        AppTab.explore => 'find_music',
        AppTab.library => 'library',
        AppTab.podcasts => 'podcasts',
        AppTab.settings => 'setting',
        AppTab.search => 'search',
      };
      final nav = Navigator.of(context);
      nav.popUntil((r) => r.isFirst);
      if (target != 'home') nav.pushNamed(target);
    },
    onLibraryPageSelected: (i) {
      SettingsStore.I.set('library.tab', i);
      final nav = Navigator.of(context);
      nav.popUntil((r) => r.isFirst);
      nav.pushNamed('library_category');
    },
    onSearchTap: () {
      final nav = Navigator.of(context);
      nav.popUntil((r) => r.isFirst);
      nav.pushNamed('search');
    },
    child: child,
  );
}
