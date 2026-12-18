part of '../social_pages.dart';

class SongRecognitionPage extends StatefulWidget {
  const SongRecognitionPage({super.key});

  @override
  State<SongRecognitionPage> createState() => _SongRecognitionPageState();
}

class _SongRecognitionPageState extends State<SongRecognitionPage> {
  int _source = 0;
  int _duration = 1;
  int _phase = 0; // 0 ready, 1 listening, 2 fingerprint, 3 matching, 4 no match
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggle() {
    if (_phase == 1) {
      _timer?.cancel();
      setState(() => _phase = 0);
      return;
    }
    setState(() => _phase = 1);
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() => _phase = 2);
      _timer = Timer(const Duration(milliseconds: 800), () {
        if (!mounted) return;
        setState(() => _phase = 3);
        _timer = Timer(const Duration(milliseconds: 800), () {
          if (!mounted) return;
          setState(() => _phase = 4);
        });
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final status = switch (_phase) {
      1 => '正在聆听…',
      2 => '正在生成指纹…',
      3 => '正在与音源匹配…',
      4 => '未识别到歌曲',
      _ => '将设备靠近正在播放的音乐',
    };
    return GlassListPage(
      title: '听歌识曲',
      children: (context, collapse) => [
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH, 8, T.pageH, 4),
          child: GlassSegmentedControl(
            segments: const [
              GlassSegment(label: '麦克风'),
              GlassSegment(label: '手机内部音频'),
            ],
            selectedIndex: _source,
            onSegmentSelected: (i) => setState(() {
              _source = i;
              _phase = 0;
            }),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(T.pageH, 8, T.pageH, 4),
          child: GlassSegmentedControl(
            segments: const [
              GlassSegment(label: '3 秒'),
              GlassSegment(label: '6 秒'),
              GlassSegment(label: '9 秒'),
              GlassSegment(label: '持续识别'),
            ],
            selectedIndex: _duration,
            onSegmentSelected: (i) => setState(() => _duration = i),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 8),
          child: MeiCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                SfIcon(
                  _phase == 1 ? SfSymbols.waveform : SfSymbols.microphone,
                  size: 42,
                  color: _phase == 1 ? T.accentOf(context) : T.contentOf(context),
                ),
                const SizedBox(height: 12),
                Text(status,
                    style: T.songTitleOf(context).copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                if (_phase == 4)
                  Text('可以播放歌曲中较清晰的片段后重试。',
                      textAlign: TextAlign.center, style: T.rowSubtitleOf(context)),
                if (_source == 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '在手机上播放要识别的音乐\n同意 Android 采集授权后，可以识别允许采集的应用所播放的音频。MeiloX 只采集声音。',
                      textAlign: TextAlign.center,
                      style: T.footerHintOf(context),
                    ),
                  ),
                const SizedBox(height: 12),
                Text('音频只在本机处理，仅向音源发送设备端生成的音频指纹。',
                    textAlign: TextAlign.center, style: T.footerHintOf(context)),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: MeiButton(
                    icon: SfIcon(
                      _phase == 1 ? SfSymbols.square : SfSymbols.microphone,
                      size: 18,
                      color: T.contentOf(context),
                    ),
                    label: _phase == 1 ? '停止' : '开始聆听',
                    onTap: _toggle,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_phase == 4)
          const MeiGroup(
            children: [
              MeiRow(
                title: '未识别到歌曲',
                subtitle: '可以播放歌曲中较清晰的片段后重试。',
                icon: SfSymbols.musicNote,
                showDisclosure: false,
              ),
            ],
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// about — 关于
// ---------------------------------------------------------------------------
