part of '../social_pages.dart';

final _s = SettingsStore.I;

// ---------------------------------------------------------------------------
// private_messages — 私信
// ---------------------------------------------------------------------------

class MessagePeer {
  const MessagePeer({
    required this.id,
    required this.name,
    this.avatarUrl,
    this.official = false,
  });
  final int id;
  final String name;
  final String? avatarUrl;
  final bool official;

  static MessagePeer? fromSource(Object? value, {bool official = false}) {
    if (value is! Map) return null;
    final id = int.tryParse(value['id'].toString());
    if (id == null || id <= 0) return null;
    final remark = value['remarkName']?.toString().trim() ?? '';
    return MessagePeer(
      id: id,
      name: remark.isNotEmpty ? remark : value['nickname']?.toString() ?? '',
      avatarUrl: value['avatarUrl'] as String?,
      official: official,
    );
  }
}

Future<Object?> _messageFeature(
  String action,
  Map<String, dynamic> parameters,
) => BundledNeteaseSource.feature('messages', action, parameters);

List<Map<String, dynamic>> _messageRows(Object? value) =>
    value is List ? value.whereType<Map<String, dynamic>>().toList() : [];

String _messageTime(Object? time, {bool showDate = false}) {
  if (time is! num || time <= 0) return '';
  final date = DateTime.fromMillisecondsSinceEpoch(time.toInt());
  final now = DateTime.now();
  final hours = date.hour.toString().padLeft(2, '0');
  final minutes = date.minute.toString().padLeft(2, '0');
  if (date.year == now.year && date.month == now.month && date.day == now.day) {
    return '$hours:$minutes';
  }
  final day = '${date.month}月${date.day}日';
  return showDate ? '$day $hours:$minutes' : day;
}

Widget _messageAvatar(MessagePeer person) => SizedBox(
  width: 44,
  height: 44,
  child: Artwork(
    palette: const Palette(Color(0xFF687488), Color(0xFFA3B0C3)),
    glyph: person.name.characters.firstOrNull ?? '',
    imageUrl: person.avatarUrl,
    radius: 22,
  ),
);
