import 'package:cupertino_ui/cupertino_ui.dart';

import '../../../design_system/design_system.dart';
import '../../../routes.dart';

/// Index of every route in the app.
///
/// The original has no such page — it exists so that all 66 screens can be
/// enumerated and verified in one place, and so the screenshot tooling can
/// confirm that every route renders.
class RouteIndexPage extends StatelessWidget {
  const RouteIndexPage({super.key});

  static const routeName = '_route_index';

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      background: ColoredBox(color: T.groupedBackgroundOf(context)),
      appBar: GlassAppBar(
        title: Align(
          alignment: Alignment.centerLeft,
          child: Text('页面索引', style: T.navTitleOf(context)),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.only(
          top: MediaQuery.paddingOf(context).top + 44,
          bottom: 60,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(T.pageH, 6, T.pageH, 0),
            child: Text('页面索引', style: T.largeTitleOf(context)),
          ),
          const SizedBox(height: 16),
          for (final r in appRoutes)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: T.pageH),
              child: GlassListTile(
                title: Text(r.title),
                subtitle: Text(r.route),
                trailing: GlassListTile.chevron,
                onTap: () => Navigator.of(context).pushNamed(r.route),
              ),
            ),
        ],
      ),
    );
  }
}
