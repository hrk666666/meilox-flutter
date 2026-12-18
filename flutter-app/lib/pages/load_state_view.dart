import 'package:cupertino_ui/cupertino_ui.dart';

import '../design_system/design_system.dart';
import '../design_system/icons/sf_icon.dart';

/// The four states a network-backed list can be in.
///
/// The original shows a shimmer while loading and an inline empty state when
/// a list has nothing; this renders the same set, plus the error state with
/// a retry affordance.
class LoadStateView extends StatelessWidget {
  const LoadStateView({
    super.key,
    this.loading = false,
    this.emptyLabel,
    this.error,
    this.onRetry,
    this.itemCount = 6,
  });

  final bool loading;
  final String? emptyLabel;
  final String? error;
  final Future<void> Function()? onRetry;

  /// How many placeholder rows to show while loading.
  final int itemCount;

  @override
  Widget build(BuildContext context) {
    if (loading) return _Shimmer(itemCount: itemCount);
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(T.pageH, 32, T.pageH, 0),
        child: Column(
          children: [
            SfIcon(
              SfSymbols.wifi,
              size: 36,
              color: T.tertiaryContentOf(context),
            ),
            const SizedBox(height: 12),
            Text(
              error!,
              textAlign: TextAlign.center,
              style: T.bodyOf(context).copyWith(
                color: T.secondaryContentOf(context),
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              MeiButton(
                icon: const SfIcon(SfSymbols.arrowClockwise, size: 18),
                label: '重试',
                onTap: () => onRetry!(),
              ),
            ],
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(T.pageH, 48, T.pageH, 0),
      child: Column(
        children: [
          SfIcon(
            SfSymbols.musicNoteList,
            size: 36,
            color: T.tertiaryContentOf(context),
          ),
          const SizedBox(height: 12),
          Text(
            emptyLabel ?? '暂无内容',
            style: T.bodyOf(context).copyWith(
              color: T.secondaryContentOf(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// The loading placeholder.
///
/// The original uses `HomeShimmer` / `PlaylistShimmer` — a soft pulsing
/// gradient rather than a spinner.
class _Shimmer extends StatefulWidget {
  const _Shimmer({required this.itemCount});

  final int itemCount;

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final alpha = 0.35 + 0.35 * _controller.value;
        return Column(
          children: [
            for (var i = 0; i < widget.itemCount; i++)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: T.pageH,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Container(
                      width: T.tileCover,
                      height: T.tileCover,
                      decoration: BoxDecoration(
                        color: T.tertiaryContentOf(context).withValues(
                          alpha: alpha,
                        ),
                        borderRadius: BorderRadius.circular(T.rTileCover),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 14,
                            width: 160,
                            decoration: BoxDecoration(
                              color: T.tertiaryContentOf(context).withValues(
                                alpha: alpha,
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            height: 11,
                            width: 100,
                            decoration: BoxDecoration(
                              color: T.tertiaryContentOf(context).withValues(
                                alpha: alpha * 0.7,
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
