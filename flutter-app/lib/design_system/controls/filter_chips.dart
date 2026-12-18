import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../containers/mei_ui.dart';
import '../tokens/tokens.dart';

/// Horizontal category chips, using the library's GlassToggle.button.
class FilterChips extends StatelessWidget {
  const FilterChips({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
  });

  final List<String> items;
  final Set<int> selected;
  final ValueChanged<Set<int>> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: T.filterH,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: T.pageH),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          return MeiChip(
            label: items[i],
            selected: selected.contains(i),
            onTap: () {
              final next = Set<int>.of(selected);
              if (next.contains(i)) {
                next.remove(i);
              } else {
                next.add(i);
              }
              onSelected(next);
            },
          );
        },
      ),
    );
  }
}
