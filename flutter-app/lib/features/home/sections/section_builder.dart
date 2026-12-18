import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../design_system/design_system.dart';
import '../../../domain/models.dart';
import '../../../api/music_repository.dart';
import '../model/feed_section.dart';
import 'album_section.dart';
import 'artist_section.dart';
import 'grid_section.dart';
import 'hero_section.dart';
import 'playlist_section.dart';
import 'track_section.dart';

/// Everything the home shell has to hand to its sections.
class HomeSectionContext {
  const HomeSectionContext({
    required this.hero,
    required this.playlists,
    required this.tracks,
    required this.albums,
    required this.artists,
    required this.gridPlaylists,
    required this.onOpenEveryday,
    required this.onOpenPlayer,
    required this.onOpenPlaylist,
    required this.onPlayTrack,
    required this.onShowTrackActions,
    required this.onOpenAlbum,
    required this.onOpenArtist,
  });

  final Future<LoadState<List<HeroCard>>> hero;
  final Future<LoadState<List<Playlist>>> playlists;
  final Future<LoadState<List<Track>>> tracks;
  final Future<LoadState<List<Playlist>>> albums;
  final Future<LoadState<List<Artist>>> artists;
  final Future<LoadState<List<Playlist>>> gridPlaylists;
  final VoidCallback onOpenEveryday;
  final VoidCallback onOpenPlayer;
  final void Function(Playlist playlist) onOpenPlaylist;
  final void Function(Track track) onPlayTrack;
  final void Function(BuildContext context, Track track) onShowTrackActions;
  final void Function(int id) onOpenAlbum;
  final void Function(int id) onOpenArtist;
}

/// Dispatches one [FeedSectionSpec] to its section builder.
///
/// This is the single switch the shell knows about: adding a section type
/// means adding a case here and a section widget beside it, never editing
/// the page.
List<Widget> buildFeedSection(
  BuildContext context,
  FeedSectionSpec spec,
  HomeSectionContext data,
) {
  switch (spec.kind) {
    case FeedSectionKind.hero:
      return [
        if (spec.title != null)
          SectionTitle(spec.title!, subtitle: spec.subtitle),
        HeroSection(
          future: data.hero,
          height: spec.height ?? 300,
          onOpenEveryday: data.onOpenEveryday,
          onOpenPlayer: data.onOpenPlayer,
        ),
      ];
    case FeedSectionKind.playlists:
      return [
        if (spec.title != null) SectionTitle(spec.title!),
        PlaylistSection(
          future: data.playlists,
          height: spec.height ?? 200,
          onOpenPlaylist: data.onOpenPlaylist,
        ),
      ];
    case FeedSectionKind.tracks:
      return [
        if (spec.title != null) SectionTitle(spec.title!),
        TrackSection(
          future: data.tracks,
          onPlay: data.onPlayTrack,
          onShowActions: data.onShowTrackActions,
        ),
      ];
    case FeedSectionKind.albums:
      return [
        if (spec.title != null) SectionTitle(spec.title!),
        AlbumSection(
          future: data.albums,
          height: spec.height ?? 200,
          onOpenAlbum: data.onOpenAlbum,
        ),
      ];
    case FeedSectionKind.artists:
      return [
        if (spec.title != null) SectionTitle(spec.title!),
        ArtistSection(
          future: data.artists,
          height: spec.height ?? 178,
          onOpenArtist: data.onOpenArtist,
        ),
      ];
    case FeedSectionKind.grid:
      return [
        if (spec.title != null) SectionTitle(spec.title!),
        GridSection(
          future: data.gridPlaylists,
          onOpenPlaylist: (id) => data.onOpenPlaylist(
            Playlist(
              id: id,
              title: '',
              subtitle: '',
              palette: const Palette(Color(0xFF000000), Color(0xFF111111)),
              glyph: '',
            ),
          ),
        ),
      ];
  }
}
