import 'package:flutter_test/flutter_test.dart';
import 'package:meilox/state/sleep_timer.dart';

void main() {
  late SleepTimer timer;
  late Duration now;
  late int pauses;

  setUp(() {
    now = Duration.zero;
    pauses = 0;
    timer = SleepTimer(() => pauses++, elapsed: () => now);
  });
  tearDown(() => timer.dispose());

  testWidgets('delayed ticks follow the monotonic deadline and pause once', (
    tester,
  ) async {
    timer.start(60);
    expect(timer.label, '60:00');
    now = const Duration(minutes: 59, seconds: 59, milliseconds: 900);
    await tester.pump(const Duration(seconds: 1));
    expect(timer.label, '00:01');
    expect(pauses, 0);
    now = const Duration(minutes: 61);
    await tester.pump(const Duration(seconds: 2));
    expect(timer.option, isNull);
    expect(pauses, 1);
  });

  testWidgets(
    'replacing and cancelling a countdown retire previous deadlines',
    (tester) async {
      timer.start(5);
      now = const Duration(minutes: 4);
      timer.start(10);
      now = const Duration(minutes: 5);
      await tester.pump(const Duration(seconds: 1));
      expect(timer.label, '09:00');
      expect(timer.onTrackTransition(), isFalse);
      timer.clear();
      now = const Duration(minutes: 20);
      await tester.pump(const Duration(seconds: 1));
      expect(pauses, 0);
      expect(timer.option, isNull);
    },
  );

  testWidgets(
    'end of track replaces countdown and consumes just one transition',
    (tester) async {
      timer.start(5);
      timer.start(SleepTimer.endOfTrack);
      now = const Duration(minutes: 6);
      await tester.pump(const Duration(seconds: 1));
      expect(timer.label, '本曲结束');
      expect(pauses, 0);
      expect(timer.onTrackTransition(), isTrue);
      expect(timer.onTrackTransition(), isFalse);
      expect(pauses, 1);
    },
  );

  test('rejects invalid durations', () {
    expect(() => timer.start(0), throwsArgumentError);
    expect(() => timer.start(-2), throwsArgumentError);
  });
}
