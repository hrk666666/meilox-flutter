import 'package:cupertino_ui/cupertino_ui.dart';
import '../../../design_system/design_system.dart';
import '../../../state/playback_state.dart';
import '../../../state/sleep_timer.dart';

Future<void> showSleepTimerSheet(BuildContext context) =>
    GlassModalSheet.show<void>(
      context: context,
      initialState: GlassSheetState.full,
      detents: const {GlassSheetDetent.large},
      horizontalMargin: 8,
      bottomMargin: 8,
      showDragIndicator: false,
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (_) => const _SleepSheet(),
    );

class _SleepSheet extends StatefulWidget {
  const _SleepSheet();
  @override
  State<_SleepSheet> createState() => _SleepSheetState();
}

class _SleepSheetState extends State<_SleepSheet> {
  int selected = sleepTimer.option ?? 30;
  int? previous = sleepTimer.option;

  @override
  void initState() {
    super.initState();
    sleepTimer.addListener(_refresh);
  }

  void _refresh() {
    setState(() {
      if (previous != sleepTimer.option) {
        previous = sleepTimer.option;
        selected = previous ?? 30;
      }
    });
  }

  @override
  void dispose() {
    sleepTimer.removeListener(_refresh);
    super.dispose();
  }

  Widget _choice(int minutes) {
    final chosen = selected == minutes;
    final label = minutes == SleepTimer.endOfTrack
        ? '播放完当前歌曲后停止'
        : '$minutes 分钟';
    return Semantics(
      selected: chosen,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => selected = minutes),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.center,
          constraints: const BoxConstraints(minHeight: 48),
          decoration: BoxDecoration(
            color: chosen
                ? T.accentOf(context)
                : T.secondaryOf(context).withValues(alpha: .1),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Text(
            label,
            style: T
                .bodyOf(context)
                .copyWith(
                  color: chosen
                      ? const Color(0xffffffff)
                      : T.contentOf(context),
                ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = sleepTimer.option != null;
    final running = active && selected == sleepTimer.option;
    final untilEnd = sleepTimer.option == SleepTimer.endOfTrack;
    final stop = DateTime.now().add(Duration(seconds: sleepTimer.seconds));
    final time =
        '${stop.hour.toString().padLeft(2, '0')}:${stop.minute.toString().padLeft(2, '0')}';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CupertinoButton(
                  onPressed: () => Navigator.pop(context),
                  child: Semantics(
                    label: '关闭睡眠定时',
                    child: const SfIcon(SfSymbols.xmark, size: 18),
                  ),
                ),
                Expanded(
                  child: Text(
                    '睡眠定时',
                    textAlign: TextAlign.center,
                    style: T
                        .bodyOf(context)
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 64),
              ],
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SfIcon(
                        const SfSymbol('moon.fill'),
                        size: 18,
                        color: T.accentOf(context),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        active ? '睡眠定时已开启' : '睡眠定时未开启',
                        style: T.rowSubtitleOf(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      active
                          ? (untilEnd ? '本曲结束后停止' : sleepTimer.label)
                          : '让音乐陪你入睡',
                      key: ValueKey(sleepTimer.option),
                      textAlign: TextAlign.center,
                      style: T
                          .bodyOf(context)
                          .copyWith(
                            fontSize: active && !untilEnd ? 44 : 24,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    active
                        ? (untilEnd
                              ? currentTrack.value.title
                              : '将于 $time 停止播放')
                        : (selected == SleepTimer.endOfTrack
                              ? '本曲结束后停止'
                              : '$selected 分钟后停止播放'),
                    textAlign: TextAlign.center,
                    style: T.rowSubtitleOf(context),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    active ? '调整时长' : '停止播放时间',
                    style: T.rowSubtitleOf(context),
                  ),
                  for (final row in const [
                    [5, 10, 15],
                    [30, 45, 60],
                  ]) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (final m in row) ...[
                          if (m != row.first) const SizedBox(width: 8),
                          Expanded(child: _choice(m)),
                        ],
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  _choice(SleepTimer.endOfTrack),
                ],
              ),
            ),
            MeiButton(
              label: !active
                  ? '开始计时'
                  : running
                  ? '计时中'
                  : '更新定时',
              primary: true,
              onTap: running ? null : () => sleepTimer.start(selected),
            ),
            if (active) ...[
              const SizedBox(height: 10),
              MeiButton(label: '取消定时', onTap: sleepTimer.clear),
            ],
          ],
        ),
      ),
    );
  }
}
