import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Provider-scoped identity of a media object.
///
/// Mirrors the original multi-source model where every reference carries the
/// provider identity, the provider *instance* (a configured source) and the
/// account it was resolved under, plus an opaque string id — never a bare
/// integer that collides across providers.
@immutable
class MediaRef {
  const MediaRef({
    this.providerId = 'netease',
    this.instanceId = 'default',
    this.accountId = '',
    required this.sourceId,
  });

  final String providerId;
  final String instanceId;
  final String accountId;

  /// Opaque, provider-defined id string (never parsed as a number).
  final String sourceId;

  /// Canonical, collision-free identity used by queues and persistence.
  String get opaqueId => '$providerId|$instanceId|$accountId|$sourceId';

  @override
  bool operator ==(Object other) => other is MediaRef && other.opaqueId == opaqueId;

  @override
  int get hashCode => opaqueId.hashCode;

  @override
  String toString() => 'MediaRef($opaqueId)';
}

class Palette {
  const Palette(this.a, this.b, [this.c]);
  final Color a;
  final Color b;
  final Color? c;
}

class Track {
  const Track({
    required this.title,
    required this.artist,
    required this.palette,
    required this.glyph,
    this.id = 0,
    this.album = '',
    this.albumId = 0,
    this.artistId = 0,
    this.artworkUrl,
    this.localUri,
    this.duration = const Duration(minutes: 3, seconds: 24),
    this.ref,
  });

  /// The NetEase song id — 0 for the bundled sample data.
  final int id;
  final String title;
  final String artist;
  final String album;

  /// Provider ids of the album / primary artist (0 when unknown).
  final int albumId;
  final int artistId;
  final Palette palette;
  final String glyph;

  /// The cover image URL, when the track came from the service.
  final String? artworkUrl;
  final String? localUri;
  final Duration duration;

  /// Provider-scoped identity; falls back to the legacy numeric id.
  final MediaRef? ref;
  MediaRef get identity => ref ?? MediaRef(sourceId: '$id');
}

class Playlist {
  const Playlist({
    this.id = 0,
    required this.title,
    required this.subtitle,
    required this.palette,
    required this.glyph,
    this.coverUrl,
    this.playCount = 0,
    this.ref,
  });
  final int id;
  final MediaRef? ref;
  MediaRef get identity => ref ?? MediaRef(sourceId: '$id');
  final String title;
  final String subtitle;
  final Palette palette;
  final String glyph;

  /// The real cover image, when the playlist came from the service.
  final String? coverUrl;

  /// Play count for the discovery cards.
  final int playCount;
}

class HeroCard {
  const HeroCard({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.palette,
    required this.art,
    this.artLabel = '',
    this.imageUrl,
    this.iconUrl,
  });
  final String kind;
  final String title;
  final String subtitle;
  final Palette palette;
  final String art;
  final String artLabel;

  /// The real artwork, when the card came from the service.
  final String? imageUrl;
  final String? iconUrl;
}

class Artist {
  const Artist({
    this.id = 0,
    required this.name,
    required this.palette,
    this.avatarUrl,
    this.subtitle = '',
    this.ref,
  });
  final int id;
  final MediaRef? ref;
  MediaRef get identity => ref ?? MediaRef(sourceId: '$id');
  final String name;
  final Palette palette;
  final String? avatarUrl;
  final String subtitle;
}
