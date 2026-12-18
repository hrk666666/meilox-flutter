import 'package:flutter_test/flutter_test.dart';
import 'package:meilox/domain/lyrics.dart';

void main() {
  test('parses primary LRC with mm:ss.xx timestamps', () {
    const lrc = '''
[ti:Test Song]
[ar:Artist]
[00:00.00]第一句
[00:12.34]第二句
[01:03.50]第三句
''';
    final sheet = LrcParser.parse(lrc);
    expect(sheet.lines.length, 3);
    expect(sheet.lines[0].text, '第一句');
    expect(sheet.lines[0].time, Duration.zero);
    expect(sheet.lines[1].time.inMilliseconds, 12340);
    expect(sheet.lines[2].time.inMilliseconds, 63500);
  });

  test('merges translation and romanization tracks by timestamp', () {
    const main = '[00:10.00]你好\n[00:20.00]世界';
    const trans = '[00:10.00]Hello\n[00:20.00]World';
    const roma = '[00:10.00]ni hao\n[00:20.00]shi jie';
    final sheet = LrcParser.parse(main, translation: trans, romanization: roma);
    expect(sheet.lines.length, 2);
    expect(sheet.lines[0].translation, 'Hello');
    expect(sheet.lines[0].romanization, 'ni hao');
    expect(sheet.lines[1].translation, 'World');
    expect(sheet.lines[1].hasTranslation, isTrue);
  });

  test('handles multiple timestamps on one line and offset tag', () {
    const lrc = '''
[offset:500]
[00:05.00][01:05.00]重复句
''';
    final sheet = LrcParser.parse(lrc);
    expect(sheet.lines.length, 2);
    expect(sheet.offset.inMilliseconds, 500);
    expect(sheet.lines[0].time.inMilliseconds, 5500);
    expect(sheet.lines[1].time.inMilliseconds, 65500);
    expect(sheet.lines[0].text, '重复句');
  });

  test('activeIndex is correct at boundaries and before first line', () {
    final sheet = LrcParser.parse('[00:10.00]A\n[00:20.00]B\n[00:30.00]C');
    expect(sheet.activeIndex(const Duration(seconds: 5)), -1);
    expect(sheet.activeIndex(const Duration(seconds: 10)), 0);
    expect(sheet.activeIndex(const Duration(seconds: 19)), 0);
    expect(sheet.activeIndex(const Duration(seconds: 20)), 1);
    expect(sheet.activeIndex(const Duration(seconds: 35)), 2);
  });

  test('empty / metadata-only lyrics yield an empty sheet', () {
    expect(LrcParser.parse(null).isEmpty, isTrue);
    expect(LrcParser.parse('[ti:X]\n[ar:Y]').isEmpty, isTrue);
  });
}
