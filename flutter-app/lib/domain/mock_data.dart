import 'package:flutter/painting.dart';

import 'models.dart';

const heroCards = <HeroCard>[
  HeroCard(
    kind: '每日推荐',
    title: '今日限定好歌推荐',
    subtitle: '',
    palette: Palette(Color(0xFF2E5A8C), Color(0xFF6E9FD0), Color(0xFF1B3A61)),
    art: '真夏のバンクリアス',
    artLabel: '真夏のバンクリアス',
  ),
  HeroCard(
    kind: '心动模式',
    title: '红心歌曲和相似推荐',
    subtitle: '',
    palette: Palette(Color(0xFF1F7A5E), Color(0xFF3FBF9A), Color(0xFF0E4A38)),
    art: '初音ミク',
    artLabel: '初音ミクの消失',
  ),
];

const playlistRail = <Playlist>[
  Playlist(
    title: '东方好室Ⅱ',
    subtitle: 'TOU-HOU-SE',
    palette: Palette(Color(0xFFFFD9E8), Color(0xFFFF9EC4), Color(0xFF7B5CFF)),
    glyph: '東方',
  ),
  Playlist(
    title: '东方同音录｜卯酉東海道',
    subtitle: '｜广重36号新干线',
    palette: Palette(Color(0xFFD8DEE6), Color(0xFF8894A6), Color(0xFF3D4A5C)),
    glyph: '卯酉',
  ),
  Playlist(
    title: '作业用BGM',
    subtitle: '专注 学习 工作',
    palette: Palette(Color(0xFFCFE3FF), Color(0xFF9BC0F0), Color(0xFF2F5FA8)),
    glyph: 'BGM',
  ),
];

const librarySongs = <Track>[
  Track(
    title: '群青',
    artist: 'YOASOBI',
    palette: Palette(Color(0xFF2B3A67), Color(0xFF5B7DB1), Color(0xFFE8C36A)),
    glyph: '群青',
  ),
  Track(
    title: 'たぶん',
    artist: 'YOASOBI',
    palette: Palette(Color(0xFF6C8EBF), Color(0xFFBFD4E8), Color(0xFFE86A8A)),
    glyph: 'たぶん',
  ),
  Track(
    title: '霧の中をかけぬけて',
    artist: 'Foxtail-Grass Studio',
    palette: Palette(Color(0xFF9AA7B8), Color(0xFFD4DCE6), Color(0xFF5E6B7C)),
    glyph: '霧',
  ),
  Track(
    title: 'Ruby',
    artist: 'WOOMA',
    palette: Palette(Color(0xFFB32E2E), Color(0xFFE06A5A), Color(0xFF2A0F14)),
    glyph: 'Ruby',
  ),
];

const homeSongs = <Track>[
  Track(
    title: 'Fireworks',
    artist: 'ayame',
    palette: Palette(Color(0xFF2A1B3D), Color(0xFF7B4BA8), Color(0xFFFF7EB6)),
    glyph: 'FW',
  ),
  Track(
    title: 'Dream Again',
    artist: '綾倉盟',
    palette: Palette(Color(0xFF1B2A4A), Color(0xFF3F6BB0), Color(0xFF9FD0FF)),
    glyph: 'DA',
  ),
  Track(
    title: 'Catalysis',
    artist: '空音',
    palette: Palette(Color(0xFF14181F), Color(0xFF44506A), Color(0xFF8FA8D8)),
    glyph: 'CA',
  ),
  Track(
    title: 'pastel',
    artist: 'ClariS',
    palette: Palette(Color(0xFFF3E6F8), Color(0xFFE3B8E8), Color(0xFFB06AC8)),
    glyph: 'pastel',
  ),
  Track(
    title: '琴弦呀，琴弦 O Strings, My Heart',
    artist: 'HOYO-MiX',
    palette: Palette(Color(0xFFBFD8F0), Color(0xFF7FA8D8), Color(0xFF3A5A8C)),
    glyph: '琴弦',
  ),
  Track(
    title: '妖精王Erbaの指先',
    artist: '林本逆羅',
    palette: Palette(Color(0xFFF6E2C8), Color(0xFFE8A87C), Color(0xFF7A3E28)),
    glyph: 'Erba',
  ),
];

// Currently playing (matches the reference player screenshot).
const nowPlaying = Track(
  title: 'Moon Halo',
  artist: '茶理理理 / TETRACALYX / HANSER',
  palette: Palette(Color(0xFF2B1E5C), Color(0xFF6B3FA0), Color(0xFFE8D8FF)),
  glyph: 'Moon Halo',
  duration: Duration(minutes: 3, seconds: 23),
);
