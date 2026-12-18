import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../design_system/design_system.dart';
import '../../../domain/models.dart';
import '../../../pages/load_state_view.dart';
import '../../../pages/track_actions.dart';
import '../../../api/music_repository.dart';

/// The daily track list: rows with the four request states rendered
/// explicitly (loading shimmer, error + retry, empty, data).
class TrackSection extends StatelessWidget {
  const TrackSection({
    super.key,
    required this.future,
    required this.onPlay,
    required this.onShowActions,
  });

  final Future<LoadState<List<Track>>> future;
  final void Function(Track track) onPlay;
  final void Function(BuildContext context, Track track) onShowActions;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<LoadState<List<Track>>>(
      future: future,
      builder: (context, snapshot) {
        return switch (snapshot.data) {
          null => const LoadStateView(loading: true),
          LoadLoading() => const LoadStateView(loading: true),
          LoadError(:final message, :final retry) => LoadStateView(
            error: message,
            onRetry: retry,
          ),
          LoadEmpty() => const LoadStateView(emptyLabel: '暂时没有推荐'),
          LoadData(:final value) => Column(
            children: [
              for (var i = 0; i < value.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: T.pageH),
                  child: SongTile(
                    track: value[i],
                    trailing: TrackMenuButton(track: value[i]),
                    onTap: () => onPlay(value[i]),
                    showSeparator: i != value.length - 1,
                  ),
                ),
            ],
          ),
        };
      },
    );
  }
}
