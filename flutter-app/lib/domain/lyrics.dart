/// Time-synced lyric model and LRC parser.
///
/// Mirrors the data shape used by MeloX's `LyricLine` / `PlayerLyricsView`:
/// a primary line with an optional translation and romanization, each aligned
/// on a millisecond timeline. NetEase returns three LRC tracks (`lrc`,
/// `tlyric`, `romalrc`) which are merged here by timestamp.
library;

/// One timed syllable inside a word-timed (YRC / QRC) lyric line.
class LyricSyllable {
  const LyricSyllable({
    required this.start,
    required this.end,
    required this.text,
  });

  final Duration start;
  final Duration end;
  final String text;
}

class LyricLine {
  const LyricLine({
    required this.time,
    required this.text,
    this.translation,
    this.romanization,
    this.end,
    this.syllables = const [],
  });

  final Duration time;
  final String text;
  final String? translation;
  final String? romanization;

  /// Line end when known (YRC carries it); null for plain LRC lines.
  final Duration? end;

  /// Word/syllable timing. Empty when only line-level LRC is available.
  final List<LyricSyllable> syllables;

  bool get hasWordTiming => syllables.isNotEmpty;

  bool get hasTranslation =>
      translation != null && translation!.trim().isNotEmpty;
  bool get hasRomanization =>
      romanization != null && romanization!.trim().isNotEmpty;
}

class LyricSheet {
  const LyricSheet({
    this.lines = const [],
    this.offset = Duration.zero,
    this.error,
  });

  final List<LyricLine> lines;
  final Duration offset;
  final String? error;

  bool get isEmpty => lines.isEmpty;

  /// Index of the line active at [position], or -1 before the first line.
  int activeIndex(Duration position) {
    var lo = 0;
    var hi = lines.length - 1;
    var result = -1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      if (lines[mid].time <= position) {
        result = mid;
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return result;
  }
}

class LrcParser {
  /// Matches `[mm:ss.xx]`, `[mm:ss:xx]` and `[mm:ss]`.
  static final RegExp _timeTag = RegExp(
    r'\[(\d{1,3}):(\d{2})(?:[.:](\d{1,3}))?\]',
  );
  static final RegExp _offsetTag = RegExp(
    r'\[offset:([+-]?\d+)\]',
    caseSensitive: false,
  );

  /// Parse [main] and merge [translation] / [romanization] tracks by the
  /// closest millisecond timestamp (NetEase uses the same timeline for all).
  static LyricSheet parse(
    String? main, {
    String? translation,
    String? romanization,
    String? error,
  }) {
    final primary = _parseTrack(main);
    final trans = _parseTrack(translation);
    final roma = _parseTrack(romanization);

    var offsetMs = 0;
    final offsetMatch = _offsetTag.firstMatch(main ?? '');
    if (offsetMatch != null) {
      offsetMs = int.tryParse(offsetMatch.group(1) ?? '') ?? 0;
    }

    final keys = primary.keys.toList()..sort();
    final lines = <LyricLine>[];
    for (final key in keys) {
      final text = primary[key]!;
      if (text.trim().isEmpty) continue;
      lines.add(
        LyricLine(
          time: Duration(milliseconds: key + offsetMs),
          text: text,
          translation: _closest(trans, key),
          romanization: _closest(roma, key),
        ),
      );
    }

    // A translation-only track with no primary text: fall back to translation
    // as the visible line so the page is never blank.
    if (lines.isEmpty && trans.isNotEmpty) {
      final keys = trans.keys.toList()..sort();
      for (final key in keys) {
        lines.add(
          LyricLine(
            time: Duration(milliseconds: key + offsetMs),
            text: trans[key]!,
          ),
        );
      }
    }

    return LyricSheet(
      lines: lines,
      offset: Duration(milliseconds: offsetMs),
      error: error,
    );
  }

  static String? _closest(Map<int, String> track, int key) {
    if (track.isEmpty) return null;
    final exact = track[key];
    if (exact != null) return exact;
    int? bestKey;
    var bestDist = 1 << 30;
    for (final k in track.keys) {
      final d = (k - key).abs();
      if (d < bestDist) {
        bestDist = d;
        bestKey = k;
      }
    }
    // Only attach when timestamps are within half a second of each other.
    if (bestKey != null && bestDist <= 500) return track[bestKey];
    return null;
  }

  static Map<int, String> _parseTrack(String? lrc) {
    final result = <int, String>{};
    if (lrc == null || lrc.isEmpty) return result;
    for (final line in lrc.split(RegExp(r'\r?\n'))) {
      final matches = _timeTag.allMatches(line).toList();
      if (matches.isEmpty) continue; // metadata / offset / blank lines
      final text = line.substring(matches.last.end).trim();
      if (text.isEmpty) continue;
      for (final m in matches) {
        final min = int.tryParse(m.group(1) ?? '') ?? 0;
        final sec = int.tryParse(m.group(2) ?? '') ?? 0;
        final ms = _fractionToMs(m.group(3));
        result[min * 60000 + sec * 1000 + ms] = text;
      }
    }
    return result;
  }

  /// LRC fractions are hundredths (`12.34`) or thousandths (`12.345`).
  static int _fractionToMs(String? frac) {
    if (frac == null || frac.isEmpty) return 0;
    if (frac.length == 1) return int.parse(frac) * 100;
    if (frac.length == 2) return int.parse(frac) * 10;
    return int.parse(frac.substring(0, 3));
  }
}


/// Parser for NetEase word-timed lyrics (`yrc`).
///
/// Mirrors MeiloX's `YRCParser`: each line is `[lineStart,lineDuration]content`
/// and each syllable is `(start,duration,0)text`, all in milliseconds.
/// Translation (`ytlrc` → `tlyric`) and romanization (`yromalrc` →
/// `romalrc`) are merged by line start time, same as the LRC merger.
class YrcParser {
  static final RegExp _line = RegExp(r'^\[(\d+),(\d+)\](.*)$');
  static final RegExp _syllable = RegExp(r'\((\d+),(\d+),(-?\d+)\)');
  static final RegExp _meta = RegExp(r'^\[[a-zA-Z]+:');

  static bool canParse(String? text) =>
      text != null &&
      text.isNotEmpty &&
      text.split(RegExp(r'\r?\n')).any((l) {
        final t = l.trim();
        return _line.hasMatch(t) && _syllable.hasMatch(t);
      });

  static LyricSheet parse(
    String yrc, {
    String? translation,
    String? romanization,
  }) {
    final trans = LrcParser._parseTrack(translation);
    final roma = LrcParser._parseTrack(romanization);
    final lines = <LyricLine>[];
    for (final raw in yrc.split(RegExp(r'\r?\n'))) {
      final t = raw.trim();
      if (t.isEmpty || t.startsWith('{') || _meta.hasMatch(t)) continue;
      final m = _line.firstMatch(t);
      if (m == null) continue;
      final lineStart = int.tryParse(m.group(1) ?? '') ?? 0;
      final lineDur = int.tryParse(m.group(2) ?? '') ?? 0;
      final body = m.group(3) ?? '';
      final matches = _syllable.allMatches(body).toList();
      if (matches.isEmpty) continue;
      final syllables = <LyricSyllable>[];
      final buffer = StringBuffer();
      for (var i = 0; i < matches.length; i++) {
        final sm = matches[i];
        final start = int.tryParse(sm.group(1) ?? '') ?? lineStart;
        final dur = int.tryParse(sm.group(2) ?? '') ?? 0;
        final endPos = i + 1 < matches.length ? matches[i + 1].start : body.length;
        final text = body.substring(sm.end, endPos);
        if (text.isEmpty) continue;
        buffer.write(text);
        syllables.add(
          LyricSyllable(
            start: Duration(milliseconds: start),
            end: Duration(milliseconds: start + dur),
            text: text,
          ),
        );
      }
      final text = buffer.toString().trim();
      if (text.isEmpty || syllables.isEmpty) continue;
      lines.add(
        LyricLine(
          time: Duration(milliseconds: lineStart),
          end: Duration(milliseconds: lineStart + lineDur),
          text: text,
          translation: LrcParser._closest(trans, lineStart),
          romanization: LrcParser._closest(roma, lineStart),
          syllables: syllables,
        ),
      );
    }
    lines.sort((a, b) => a.time.compareTo(b.time));
    return LyricSheet(lines: lines);
  }
}
