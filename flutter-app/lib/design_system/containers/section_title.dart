import 'package:cupertino_ui/cupertino_ui.dart';

import '../tokens/tokens.dart';

/// Section header used between rails and lists.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.subtitle, this.trailing});
  final String text;

  /// Small secondary line under the title (e.g. "来自网易云音乐" under
  /// "为你推荐" on the original home feed, screenshot 01-home).
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        T.pageH,
        T.sectionSpacing,
        T.pageH,
        T.sectionTitlePad,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(text, style: T.sectionOf(context)),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(subtitle!, style: T.sectionHintOf(context)),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// The floating capsule in the top-right corner.
///
/// The MeiloX reference shows three slots in one capsule: a music glyph, a
/// sort/filter glyph, and the account avatar.
