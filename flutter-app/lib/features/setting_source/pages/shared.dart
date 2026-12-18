part of '../setting_source_pages.dart';

final _s = SettingsStore.I;

class SourceEntry {
  const SourceEntry(this.id, this.name, this.subtitle, this.official, this.format);
  final String id;
  final String name;
  final String subtitle;
  final bool official;
  final String format;
}

const sourceCatalog = <SourceEntry>[
  SourceEntry('netease', '网易云音乐', 'MeiloX 官方 · 1.0.0', true, '内置音源'),
  SourceEntry('lx', 'LX 自定义音源', '第三方 · LX 自定义音源 · 备用播放', false, 'LX 自定义音源'),
  SourceEntry('musicfree', 'MusicFree 兼容音源', '第三方 · MusicFree · 搜索与播放', false, 'MusicFree'),
  SourceEntry('qq', 'QQ 音乐', '第三方 · MusicFree · 搜索与播放', false, 'MusicFree'),
  SourceEntry('kugou', '酷狗音乐', '第三方 · LX 自定义音源 · 备用播放', false, 'LX 自定义音源'),
  SourceEntry('kuwo', '酷我音乐', '第三方 · LX 自定义音源 · 备用播放', false, 'LX 自定义音源'),
  SourceEntry('migu', '咪咕音乐', '第三方 · MusicFree · 搜索与播放', false, 'MusicFree'),
];

String _pluginName(String id) =>
    sourceCatalog.where((e) => e.id == id).map((e) => e.name).firstOrNull ?? '音源管理';

// ---------------------------------------------------------------------------
// setting/sources — 音源管理
// ---------------------------------------------------------------------------
