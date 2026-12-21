part of '../account_pages.dart';

class AccountListeningStatsPage extends StatefulWidget {
  const AccountListeningStatsPage({super.key});

  @override
  State<AccountListeningStatsPage> createState() =>
      _AccountListeningStatsPageState();
}

class _AccountListeningStatsPageState extends State<AccountListeningStatsPage> {
  final _anchors = <int?>[null];
  int _period = 0;
  int _generation = 0;
  bool _loading = false;
  bool _failed = false;
  int? _totalSeconds;
  Map<String, dynamic>? _report;
  List<Map<String, dynamic>> _years = [];
  String _cookie = '';

  @override
  void initState() {
    super.initState();
    _s.addListener(_accountChanged);
    _accountChanged();
  }

  @override
  void dispose() {
    _s.removeListener(_accountChanged);
    super.dispose();
  }

  void _accountChanged() {
    final version = _s.s('account.cookie', '');
    if (version == _cookie) return;
    _cookie = version;
    _anchors
      ..clear()
      ..add(null);
    _report = null;
    _totalSeconds = null;
    _years = [];
    _load();
  }

  Future<void> _load({bool refresh = false}) async {
    final generation = ++_generation;
    final period = _period;
    final anchor = _anchors.last;
    setState(() {
      _loading = _cookie.isNotEmpty;
      _failed = false;
    });
    if (!_loading) return;

    // A temporary summary failure should not hide the selected report.
    Future<Object?> summary() async {
      try {
        return await BundledNeteaseSource.feature(
          'stats',
          'listeningStatsSummary',
          {},
        );
      } catch (_) {
        return null;
      }
    }

    final total = refresh || _totalSeconds == null
        ? summary()
        : Future<Object?>.value();
    try {
      final result = period == 2
          ? await BundledNeteaseSource.feature(
              'stats',
              'listeningStatsYears',
              {},
            )
          : await BundledNeteaseSource.feature(
              'stats',
              'listeningStatsReport',
              {'period': period == 0 ? 'week' : 'month', 'endTimeMs': ?anchor},
            );
      if (!mounted || generation != _generation) return;
      setState(() {
        if (period == 2) {
          if (result is! List) throw const FormatException();
          _years = result.whereType<Map<String, dynamic>>().toList();
        } else {
          if (result is! Map<String, dynamic>) throw const FormatException();
          _report = result;
        }
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
    final value = await total;
    if (mounted && generation == _generation && value is Map) {
      setState(() => _totalSeconds = (value['totalSeconds'] as num?)?.toInt());
    }
  }

  void _select(int period) {
    if (period == _period) return;
    _period = period;
    _anchors
      ..clear()
      ..add(null);
    _report = null;
    _load();
  }

  void _previous() {
    final start = (_report?['startTimeMs'] as num?)?.toInt();
    if (start == null || start < 2) return;
    final previous = start - 1;
    final anchor = _anchors.last;
    if (anchor != null && previous >= anchor) return;
    _anchors.add(previous);
    _report = null;
    _load();
  }

  void _next() {
    if (_anchors.length <= 1) return;
    _anchors.removeLast();
    _report = null;
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    final total = _totalSeconds;
    return GlassListPage(
      title: '听歌足迹',
      actions: [
        MeiIconAction(
          icon: const SfIcon(SfSymbols.infoCircle, size: 18),
          label: '关于听歌足迹',
          onTap: () => showInfoDialog(
            context,
            title: '关于听歌足迹',
            message: '收听时长同步自你的网易云音乐账号。周、月报告可能稍有延迟，年度足迹将在网易云生成报告后显示。',
            confirm: '完成',
          ),
        ),
        MeiIconAction(
          icon: const SfIcon(SfSymbols.arrowClockwise, size: 18),
          label: '刷新',
          onTap: _loading || _cookie.isEmpty
              ? null
              : () => _load(refresh: true),
        ),
      ],
      onRefresh: _cookie.isEmpty ? null : () => _load(refresh: true),
      children: (context, collapse) => [
        if (total != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              '累计收听 ${_listenDuration(total ~/ 60)}',
              style: T.rowSubtitleOf(context),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: GlassSegmentedControl(
            segments: const [
              GlassSegment(label: '周'),
              GlassSegment(label: '月'),
              GlassSegment(label: '年'),
            ],
            selectedIndex: _period,
            onSegmentSelected: _select,
          ),
        ),
        if (_cookie.isEmpty)
          MeiGroup(
            children: [
              MeiRow(
                title: '登录后查看听歌足迹',
                icon: SfSymbols.personFill,
                onTap: () => go(context, 'account/login'),
              ),
            ],
          )
        else ...[
          if (_period != 2) _periodControls(report),
          if (_period == 2 && _years.isNotEmpty)
            MeiGroup(
              children: [
                for (final year in _years)
                  MeiRow(
                    title: '${year['year']} 年',
                    subtitle: _listenDuration(
                      ((year['totalSeconds'] as num?)?.toInt() ?? 0) ~/ 60,
                    ),
                    detail: '${year['songCount']} 首',
                    showDisclosure: false,
                  ),
              ],
            ),
          if (_period != 2 && report != null)
            _ListeningReport(
              key: ValueKey(report['startTimeMs']),
              report: report,
            ),
          if (_loading)
            const MeiStateView(kind: MeiStateKind.loading)
          else if (_failed)
            MeiStateView(
              kind: MeiStateKind.error,
              message: '加载失败',
              onRetry: _load,
            )
          else if (_period == 2 && _years.isEmpty)
            const MeiStateView(kind: MeiStateKind.empty, message: '年度足迹还未生成'),
        ],
      ],
    );
  }

  Widget _periodControls(Map<String, dynamic>? report) {
    String label = _period == 0 ? '最近一周' : '本月';
    final start = report?['startTimeMs'];
    final end = report?['endTimeMs'];
    if (start is num && end is num) {
      final first = DateTime.fromMillisecondsSinceEpoch(start.toInt());
      final last = DateTime.fromMillisecondsSinceEpoch(end.toInt());
      label = _period == 0
          ? '${_listenDate(first)} – ${_listenDate(last)}'
          : _listenMonth(first);
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          MeiIconAction(
            icon: const SfIcon(SfSymbols.chevronLeft, size: 16),
            label: '上一段时间',
            onTap: _loading || start == null ? null : _previous,
          ),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: T.bodyOf(context),
            ),
          ),
          MeiIconAction(
            icon: const SfIcon(SfSymbols.chevronRight, size: 16),
            label: '下一段时间',
            onTap: _loading || _anchors.length < 2 ? null : _next,
          ),
        ],
      ),
    );
  }
}

class _ListeningReport extends StatefulWidget {
  const _ListeningReport({super.key, required this.report});
  final Map<String, dynamic> report;

  @override
  State<_ListeningReport> createState() => _ListeningReportState();
}

class _ListeningReportState extends State<_ListeningReport> {
  int? _selection;

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final bins = (report['bins'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();
    int minutes(Map<String, dynamic> bin) =>
        (bin['durationMinutes'] as num?)?.toInt() ?? 0;
    final max = bins.fold(
      0,
      (maximum, bin) => minutes(bin) > maximum ? minutes(bin) : maximum,
    );
    final selected =
        _selection ?? bins.indexWhere((bin) => minutes(bin) == max);
    final date = selected < 0 || selected >= bins.length
        ? null
        : bins[selected]['period'];
    final duration = selected < 0 || selected >= bins.length
        ? 0
        : minutes(bins[selected]);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: MeiCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('收听时长', style: T.rowSubtitleOf(context)),
                Text(
                  _listenDuration(
                    (report['totalMinutes'] as num?)?.toInt() ?? 0,
                  ),
                  style: T.sectionOf(context).copyWith(fontSize: 30),
                ),
                Text(
                  '收听 ${report['listenedDays']} 天',
                  style: T.rowSubtitleOf(context),
                ),
                if (max > 0) ...[
                  const SizedBox(height: 12),
                  Text(
                    '$date · ${_listenDuration(duration)}',
                    style: T.rowSubtitleOf(context),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 92,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var i = 0; i < bins.length; i++)
                          Expanded(
                            child: Semantics(
                              button: true,
                              selected: i == selected,
                              label:
                                  '${bins[i]['period']} ${_listenDuration(minutes(bins[i]))}',
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => setState(() => _selection = i),
                                child: Align(
                                  alignment: Alignment.bottomCenter,
                                  child: FractionallySizedBox(
                                    heightFactor: (minutes(bins[i]) / max)
                                        .clamp(0.02, 1),
                                    widthFactor: .64,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: T
                                            .accentOf(context)
                                            .withValues(
                                              alpha: i == selected ? 1 : .4,
                                            ),
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ] else
                  Text('这段时间还没有听歌记录', style: T.rowSubtitleOf(context)),
              ],
            ),
          ),
        ),
        if (max > 0)
          MeiGroup(
            children: [
              for (final bin in bins)
                if (minutes(bin) > 0)
                  MeiRow(
                    title: bin['period'].toString(),
                    detail: _listenDuration(minutes(bin)),
                    showDisclosure: false,
                  ),
            ],
          ),
      ],
    );
  }
}

String _listenDuration(int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return hours > 0 ? '$hours 小时 $rest 分钟' : '$minutes 分钟';
}

String _listenMonth(DateTime date) => '${date.year}年${date.month}月';
String _listenDate(DateTime date) => '${_listenMonth(date)}${date.day}日';
