part of '../content_pages.dart';

final _store = SettingsStore.I;

final _repo = MusicRepository();

String formatDuration(Duration d) {
  final m = d.inMinutes;
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$m:$s';
}

const searchCategories = <(String, SfSymbol, Color, Color)>[
  ('排行榜', SfSymbols.musicNoteList, Color(0xFF5B5CE2), Color(0xFF9A6BFF)),
  (
    '播客',
    SfSymbols.dotRadiowavesLeftAndRight,
    Color(0xFFDB4B83),
    Color(0xFFFF8B6A),
  ),
  ('华语', SfSymbols.musicNote, Color(0xFF158CBA), Color(0xFF45D6C6)),
  ('欧美', SfSymbols.safari, Color(0xFF1776D2), Color(0xFF55B4FF)),
  ('日语', SfSymbols.sparkles, Color(0xFFE4568E), Color(0xFFFFA4C5)),
  ('韩语', SfSymbols.sparkles, Color(0xFF7E55D9), Color(0xFFC185FF)),
  ('粤语', SfSymbols.waveform, Color(0xFF008B8B), Color(0xFF43D6B2)),
  ('流行', SfSymbols.starFill, Color(0xFFFF7B39), Color(0xFFFFC34D)),
  ('摇滚', SfSymbols.musicNote, Color(0xFFB92B27), Color(0xFFEB5757)),
  ('民谣', SfSymbols.musicNote, Color(0xFF458C4B), Color(0xFF9CCB5B)),
  ('电子', SfSymbols.waveform, Color(0xFF3155C6), Color(0xFF4AC4FF)),
  ('说唱', SfSymbols.microphone, Color(0xFF46318A), Color(0xFF8F68DC)),
  ('R&B/Soul', SfSymbols.musicNote, Color(0xFF984EAB), Color(0xFFD98EDC)),
  ('古典', SfSymbols.musicNoteList, Color(0xFF8B633B), Color(0xFFD5A86A)),
  ('ACG', SfSymbols.sparkles, Color(0xFFE34B74), Color(0xFFFFA14A)),
  ('影视原声', SfSymbols.musicNote, Color(0xFF40506C), Color(0xFF7D9BC7)),
  ('学习', SfSymbols.musicNoteList, Color(0xFF2B7A78), Color(0xFF6BCB9E)),
  ('工作', SfSymbols.clock, Color(0xFF52616B), Color(0xFF8EA7B5)),
  ('放松', SfSymbols.waveform, Color(0xFF348F50), Color(0xFF56B4D3)),
  ('夜晚', SfSymbols.clock, Color(0xFF24243E), Color(0xFF5D5D9B)),
];

const hotSearches = <String>[
  '周杰伦',
  '晴天',
  '七里香',
  '稻香',
  '告白气球',
  '夜曲',
  '青花瓷',
  '简单爱',
];

// ---------------------------------------------------------------------------
// search — 搜索落地页
// ---------------------------------------------------------------------------

class WeiGroupedTracks extends StatelessWidget {
  const WeiGroupedTracks({
    super.key,
    required this.tracks,
    this.numbered = false,
  });
  final List<Track> tracks;
  final bool numbered;

  @override
  Widget build(BuildContext context) {
    return MeiGroup(
      children: [
        for (var i = 0; i < tracks.length; i++)
          MeiTrackRow(
            track: tracks[i],
            index: numbered ? i + 1 : null,
            onTap: () {
              playTrack(tracks[i], autoplay: true);
              openPlayer(context);
            },
          ),
      ],
    );
  }
}

class MeiTrackRow extends StatelessWidget {
  const MeiTrackRow({
    super.key,
    required this.track,
    this.index,
    this.onTap,
    this.subtitleOverride,
  });

  final Track track;
  final int? index;
  final VoidCallback? onTap;
  final String? subtitleOverride;

  @override
  Widget build(BuildContext context) {
    return GlassListTile(
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (index != null)
            SizedBox(
              width: 26,
              child: Text(
                '$index',
                style: T
                    .rowSubtitleOf(context)
                    .copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          SizedBox(
            width: T.tileCover,
            height: T.tileCover,
            child: Artwork(
              palette: track.palette,
              glyph: track.glyph,
              imageUrl: track.artworkUrl,
              radius: T.rTileCover,
            ),
          ),
        ],
      ),
      title: Text(
        track.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: T.songTitleOf(context).copyWith(fontSize: 16),
      ),
      subtitle: Text(
        subtitleOverride ?? '${track.artist} · ${track.album}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: T.rowSubtitleOf(context),
      ),
      trailing: TrackMenuButton(
        track: track,
        size: 18,
        color: T.secondaryOf(context),
      ),
      onTap: onTap,
    );
  }
}

// ---------------------------------------------------------------------------
// playlist_category — 歌单分类
// ---------------------------------------------------------------------------
