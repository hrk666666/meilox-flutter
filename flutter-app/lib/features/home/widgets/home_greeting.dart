import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../design_system/design_system.dart';

/// Greeting line above the hero rail ("早上好" / "下午好" ...).
class HomeGreeting extends StatelessWidget {
  const HomeGreeting({super.key, required this.hour});

  /// Hour of day, injected so the widget is deterministic in tests.
  final int hour;

  /// Mirrors `DateUtils.getGreeting()` in the original Android code:
  /// 00:00-06:00 夜深了 / 06-12 早上好 / 12-14 中午好 / 14-18 下午好 / 18-24 晚上好.
  static String greetingFor(int hour) {
    if (hour < 6) return '夜深了';
    if (hour < 12) return '早上好';
    if (hour < 14) return '中午好';
    if (hour < 18) return '下午好';
    return '晚上好';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(T.pageH, 22, T.pageH, 10),
      child: Text(
        greetingFor(hour),
        style: TextStyle(
          fontFamily: T.font,
          fontSize: 17,
          fontWeight: FontWeight.w500,
          color: T.contentOf(context),
        ),
      ),
    );
  }
}
