import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../domain/models.dart';
import '../motion/collapsing.dart';

import '../tokens/device_info.dart';
import '../navigation/bottom_chrome_reservation.dart';
import '../tokens/tokens.dart';
import 'list_tile.dart';
import '../icons/sf_icon.dart';

/// Shared building blocks that mirror Glasmio's grouped-list vocabulary
/// (`MeiloXPinnedListPage`, `GlasmioGroupedList`, `GlasmioListRow`,
/// `GlasmioSectionTitle`, `SettingsToggleRow`, `SettingsSliderRow`).
///
/// Every screen composes these instead of hand-rolling chrome, so metrics,
/// typography and glass materials stay identical across the 66 routes.

/// A pinned large-title page (MeiloX `MeiloXPinnedListPage`).
class GlassListPage extends StatelessWidget {
  const GlassListPage({
    super.key,
    required this.title,
    required this.children,
    this.actions = const [],
    this.bottomBar,
    this.verticalSpacing = 10,
    this.onRefresh,
  });

  final String title;
  final List<Widget> Function(
    BuildContext context,
    ValueListenable<double> collapse,
  )
  children;
  final List<Widget> actions;
  final Widget? bottomBar;
  final double verticalSpacing;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final wide = deviceInfoOf(context).usesWideLayout;
    final page = CollapsingGlassPage(
      title: title,
      showsLargeTitle: !wide,
      background: ColoredBox(color: T.bgOf(context)),
      appBarActions: actions,
      bottomBar: bottomBar,
      bodyBuilder: (context, controller, collapse) {
        final items = [
          if (!wide) FadingLargeTitle(text: title, collapse: collapse),
          const SizedBox(height: 8),
          ...children(context, collapse),
        ];
        final top =
            MediaQuery.paddingOf(context).top + (wide ? T.toolbarH : 44) + 4;
        final bottom = (bottomBar != null
                ? bottomChromeReservation(context) + 16
                : 40.0) +
            MediaQuery.paddingOf(context).bottom;
        if (onRefresh == null) {
          return ListView(
            controller: controller,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(top: top, bottom: bottom),
            children: items,
          );
        }
        return CustomScrollView(
          controller: controller,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            CupertinoSliverRefreshControl(onRefresh: onRefresh),
            SliverPadding(
              padding: EdgeInsets.only(top: top, bottom: bottom),
              sliver: SliverList(delegate: SliverChildListDelegate(items)),
            ),
          ],
        );
      },
    );
    return page;
  }
}

/// A grouped card with an optional section title and footer
/// (Glasmio `GlasmioGroupedList` + `GlasmioSectionTitle` +
/// `GlasmioGroupedTableFooter`).
class MeiGroup extends StatelessWidget {
  const MeiGroup({
    super.key,
    this.title,
    this.footer,
    required this.children,
    this.margin = const EdgeInsets.symmetric(horizontal: T.pageH, vertical: 8),
  });

  final String? title;
  final String? footer;
  final List<Widget> children;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(T.pageH + 20, 8, T.pageH, 2),
            child: Text(title!, style: T.sectionHintOf(context)),
          ),
        Padding(
          padding: EdgeInsets.zero,
          child: GlassGroupedSection(
            margin: margin,
            surfaceStyle: GlassSurfaceStyle.solid,
            children: children,
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              T.pageH + 16,
              0,
              T.pageH + 16,
              8,
            ),
            child: Text(footer!, style: T.footerHintOf(context)),
          ),
      ],
    );
  }
}

/// A grouped row (Glasmio `GlasmioListRow`).
class MeiRow extends StatelessWidget {
  const MeiRow({
    super.key,
    required this.title,
    this.subtitle,
    this.detail,
    this.icon,
    this.iconColor,
    this.leading,
    this.trailing,
    this.onTap,
    this.showDisclosure,
    this.titleColor,
    this.enabled = true,
    this.selected = false,
  });

  final String title;
  final String? subtitle;
  final String? detail;
  final SfSymbol? icon;
  final Color? iconColor;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool? showDisclosure;
  final Color? titleColor;
  final bool enabled;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final disclosure = showDisclosure ?? (onTap != null && trailing == null);
    final accent = T.accentOf(context);
    final color = titleColor ?? T.contentOf(context);
    Widget? lead = leading;
    if (lead == null && icon != null) {
      // Glasmio `GlasmioListRow(systemName=...)`: plain accent glyph, 24dp,
      // placed in a 34dp leading column (no filled icon tile).
      lead = SizedBox(
        width: 30,
        height: 30,
        child: Center(child: SfIcon(icon!, size: 22, color: iconColor ?? accent)),
      );
    }
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: GlassListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        leading: lead,
        title: Text(title, style: T.bodyOf(context).copyWith(color: color)),
        subtitle: subtitle == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(subtitle!, style: T.rowSubtitleOf(context)),
              ),
        trailing:
            trailing ??
            (disclosure
                ? SfIcon(
                    SfSymbols.chevronRight,
                    size: 15,
                    color: T.tertiaryOf(context),
                  )
                : null),
        onTap: enabled ? onTap : null,
      ),
    );
  }
}

/// A row with a trailing checkmark — Glasmio's `selectable` quality row.
class MeiCheckRow extends StatelessWidget {
  const MeiCheckRow({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MeiRow(
      title: title,
      subtitle: subtitle,
      onTap: onTap,
      trailing: selected
          ? SfIcon(SfSymbols.checkmark, size: 19, color: T.accentOf(context))
          : const SizedBox(width: 19),
    );
  }
}

/// `SettingsToggleRow` — title + optional description + switch.
class MeiToggle extends StatelessWidget {
  const MeiToggle({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.description,
    this.icon,
    this.enabled = true,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;
  final String? description;
  final SfSymbol? icon;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return MeiRow(
      title: title,
      subtitle: description,
      icon: icon,
      enabled: enabled,
      trailing: GlassSwitch(
        value: value,
        activeColor: T.accentOf(context),
        onChanged: enabled ? onChanged : (_) {},
      ),
      onTap: enabled ? () => onChanged(!value) : null,
      showDisclosure: false,
    );
  }
}

/// A row holding a segmented choice (Glasmio `GlasmioSegmentedControl`).
class MeiSegmentedRow<V> extends StatelessWidget {
  const MeiSegmentedRow({
    super.key,
    required this.title,
    required this.items,
    required this.selected,
    required this.onSelected,
    this.icon,
  });

  final String title;
  final List<({V value, String label})> items;
  final V selected;
  final ValueChanged<V> onSelected;
  final SfSymbol? icon;

  @override
  Widget build(BuildContext context) {
    final index = items.indexWhere((e) => e.value == selected);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                SfIcon(icon!, size: 18, color: T.accentOf(context)),
                const SizedBox(width: 8),
              ],
              Text(title, style: T.bodyOf(context)),
            ],
          ),
          const SizedBox(height: 8),
          GlassSegmentedControl(
            segments: [for (final e in items) GlassSegment(label: e.label)],
            selectedIndex: index < 0 ? 0 : index,
            onSegmentSelected: (i) => onSelected(items[i].value),
          ),
        ],
      ),
    );
  }
}

/// A labeled slider row (Glasmio `SettingsSliderRow` + `GlasmioSlider`).
class MeiSliderRow extends StatefulWidget {
  const MeiSliderRow({
    super.key,
    required this.title,
    required this.value,
    required this.min,
    required this.max,
    required this.valueLabel,
    required this.onChanged,
    this.divisions,
    this.icon,
  });

  final String title;
  final double value;
  final double min;
  final double max;
  final String Function(double) valueLabel;
  final ValueChanged<double> onChanged;
  final int? divisions;
  final SfSymbol? icon;

  @override
  State<MeiSliderRow> createState() => _MeiSliderRowState();
}

class _MeiSliderRowState extends State<MeiSliderRow> {
  double? _draft;

  @override
  Widget build(BuildContext context) {
    final v = (_draft ?? widget.value).clamp(widget.min, widget.max);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (widget.icon != null) ...[
                SfIcon(widget.icon!, size: 18, color: T.accentOf(context)),
                const SizedBox(width: 8),
              ],
              Expanded(child: Text(widget.title, style: T.bodyOf(context))),
              Text(widget.valueLabel(v), style: T.rowSubtitleOf(context)),
            ],
          ),
          const SizedBox(height: 4),
          GlassSlider(
            value: v.toDouble(),
            min: widget.min,
            max: widget.max,
            divisions: widget.divisions,
            activeColor: T.accentOf(context),
            onChanged: (nv) => setState(() => _draft = nv),
            onChangeEnd: (nv) {
              setState(() => _draft = null);
              widget.onChanged(nv);
            },
          ),
        ],
      ),
    );
  }
}

/// One entry of an anchored liquid-glass pop-up menu.
class MeiMenuEntry {
  const MeiMenuEntry(
    this.label, {
    this.onTap,
    this.icon,
    this.destructive = false,
    this.selected = false,
    this.subtitle,
    this.submenu,
    this.enabled = true,
    this.separatorBefore = false,
  });

  final String label;
  final SfSymbol? icon;
  final VoidCallback? onTap;
  final bool destructive;

  /// Mirrors `GlasmioCascadingMenuItem.checked` — leading checkmark.
  final bool selected;

  /// Mirrors `GlasmioCascadingMenuItem.subtitle` (e.g. album name).
  final String? subtitle;

  /// Mirrors `GlasmioCascadingMenuItem.children` — opens a submenu level.
  final List<MeiMenuEntry>? submenu;

  final bool enabled;

  /// Mirrors `GlasmioCascadingMenuItem.separatorBefore` — a hairline divider
  /// above this row.
  final bool separatorBefore;
}

/// An anchored pop-up menu — Glasmio's `GlasmioMenu` / `GlasmioPopUpButton`.
///
/// The menu opens as a small liquid-glass panel right next to the trigger
/// (238dp wide, 44dp rows, leading 20dp icon/checkmark column) and morphs out
/// of it; it is not a centred dialog. Choice menus pass a leading checkmark
/// on the selected row, matching `GlasmioMenuItem(checked = ...)`.
class MeiMenuButton extends StatelessWidget {
  const MeiMenuButton({
    super.key,
    required this.triggerBuilder,
    required this.entries,
    this.width = 238,
    this.alignment,
    this.semanticLabel,
    this.itemHeight = 44,
  });

  /// Builds the trigger; call [open] from its tap handler so the menu toggles
  /// from the button itself (a nested tappable inside [GlassMenu.trigger]
  /// would otherwise win the gesture arena and never open the menu).
  final Widget Function(BuildContext context, VoidCallback open) triggerBuilder;
  final List<MeiMenuEntry> entries;
  final double width;
  final GlassMenuAlignment? alignment;
  final String? semanticLabel;
  final double itemHeight;

  @override
  Widget build(BuildContext context) {
    return GlassMenu(
      menuWidth: width,
      menuBorderRadius: 34,
      autoAdjustToScreen: true,
      menuPadding: const EdgeInsets.all(10),
      menuAlignment: alignment,
      semanticLabel: semanticLabel,
      triggerBuilder: triggerBuilder,
      items: [
        for (final e in entries) ...[
          if (e.separatorBefore) const GlassMenuDivider(),
          GlassMenuItem(
            title: e.label,
            height: itemHeight,
            isDestructive: e.destructive,
            isSelected: e.selected,
            enabled: e.enabled,
            subtitle: e.subtitle,
            titleStyle: TextStyle(fontFamily: T.font, fontSize: 17),
            onTap: e.onTap ?? () {},
            icon: e.selected
                ? const SfIcon(SfSymbol('checkmark'), size: 20)
                : e.icon == null
                    ? null
                    : SfIcon(e.icon!, size: 20),
            // Glasmio shows the row icon *and* a disclosure chevron on rows
            // that open a submenu level (`arrow.down.circle` + children).
            trailing: e.submenu == null
                ? null
                : const SfIcon(SfSymbol('chevron.right'), size: 14),
            submenu: e.submenu
                ?.map(
                  (c) => GlassMenuItem(
                    title: c.label,
                    height: itemHeight,
                    isDestructive: c.destructive,
                    enabled: c.enabled,
                    titleStyle: TextStyle(fontFamily: T.font, fontSize: 17),
                    onTap: c.onTap ?? () {},
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }
}

/// A row that opens an in-place pop-up menu to pick one value
/// (Glasmio `SettingsChoice` -> `GlasmioListRow(trailing = GlasmioPopUpButton)`).
///
/// The row's trailing value is the anchor: accent-coloured label + 14dp
/// `chevron.up.chevron.down` (18sp), 44dp tall; the menu is 238dp wide with
/// 44dp rows and a leading checkmark on the current value.
class MeiChoiceRow<V> extends StatelessWidget {
  const MeiChoiceRow({
    super.key,
    required this.title,
    required this.value,
    required this.items,
    required this.onSelected,
    this.icon,
  });

  final String title;
  final V value;
  final List<({V value, String label})> items;
  final ValueChanged<V> onSelected;
  final SfSymbol? icon;

  @override
  Widget build(BuildContext context) {
    final label =
        items.where((e) => e.value == value).map((e) => e.label).firstOrNull ??
        '';
    final accent = T.accentOf(context);
    return MeiRow(
      title: title,
      icon: icon,
      showDisclosure: false,
      trailing: GlassMenu(
        menuWidth: 238,
        menuBorderRadius: 34,
        autoAdjustToScreen: true,
        menuPadding: const EdgeInsets.all(10),
        semanticLabel: title,
        triggerBuilder: (context, open) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: open,
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: T.bodyOf(context).copyWith(color: accent),
                ),
                const SizedBox(width: 3),
                SfIcon(SfSymbols.chevronUpChevronDown, size: 14, color: accent),
              ],
            ),
          ),
        ),
        items: [
          for (final e in items)
            GlassMenuItem(
              title: e.label,
              height: 44,
              isSelected: false,
              titleStyle: TextStyle(fontFamily: T.font, fontSize: 17),
              icon: SizedBox(
                width: 20,
                height: 20,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: e.value == value
                      ? SfIcon(SfSymbols.checkmark, size: 12, color: T.contentOf(context))
                      : null,
                ),
              ),
              onTap: () => onSelected(e.value),
            ),
        ],
      ),
    );
  }
}

/// A text field row (Glasmio `GlasmioTextField` inside a list row).
class MeiFieldRow extends StatelessWidget {
  const MeiFieldRow({
    super.key,
    required this.title,
    required this.controller,
    this.hint,
    this.keyboardType,
  });

  final String title;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          Text(title, style: T.bodyOf(context)),
          const SizedBox(width: 12),
          Expanded(
            child: GlassTextField(
              controller: controller,
              placeholder: hint,
              keyboardType: keyboardType,
            ),
          ),
        ],
      ),
    );
  }
}

/// A prominent / regular action row in a grouped card.
class MeiActionRow extends StatelessWidget {
  const MeiActionRow({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
    this.destructive = false,
  });

  final String title;
  final SfSymbol icon;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? T.destructiveOf(context) : T.contentOf(context);
    return MeiRow(
      title: title,
      titleColor: color,
      icon: icon,
      iconColor: destructive ? color : null,
      onTap: onTap,
      showDisclosure: false,
    );
  }
}

/// Centered loading / empty / error block with the same spacing on every page.
class MeiStateView extends StatelessWidget {
  const MeiStateView({
    super.key,
    required this.kind,
    this.message,
    this.onRetry,
    this.icon,
  });

  final MeiStateKind kind;
  final String? message;
  final VoidCallback? onRetry;
  final SfSymbol? icon;

  @override
  Widget build(BuildContext context) {
    final text =
        message ??
        switch (kind) {
          MeiStateKind.loading => '加载中…',
          MeiStateKind.empty => '暂无内容',
          MeiStateKind.error => '加载失败',
        };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (kind == MeiStateKind.loading)
            const CupertinoActivityIndicator(radius: 14)
          else
            SfIcon(
              icon ??
                  (kind == MeiStateKind.error
                      ? SfSymbols.exclamationmarkTriangle
                      : SfSymbols.musicNoteList),
              size: 36,
              color: T.tertiaryOf(context),
            ),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: T.rowSubtitleOf(context),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            CupertinoButton(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              onPressed: onRetry,
              child: Text(
                '重试',
                style: TextStyle(
                  fontFamily: T.font,
                  color: T.accentOf(context),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

enum MeiStateKind { loading, empty, error }

/// A compact horizontal-rail section title (`MeiSectionHeader`).
class MeiSectionHeader extends StatelessWidget {
  const MeiSectionHeader({
    super.key,
    required this.title,
    this.action,
    this.onAction,
  });

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(T.pageH + 4, 12, T.pageH + 4, 8),
      child: Row(
        children: [
          Expanded(child: Text(title, style: T.sectionOf(context))),
          if (action != null)
            CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: const Size(44, 32),
              onPressed: onAction,
              child: Text(action!, style: T.rowSubtitleOf(context)),
            ),
        ],
      ),
    );
  }
}

/// Inline song list from a list of tracks (48px cover, 64px row).
class MeiSongList extends StatelessWidget {
  const MeiSongList({super.key, required this.tracks, this.onTap, this.onMore});

  final List<Track> tracks;
  final void Function(int index)? onTap;
  final void Function(int index)? onMore;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < tracks.length; i++)
          SongTile(
            track: tracks[i],
            showSeparator: i != tracks.length - 1,
            onTap: onTap == null ? null : () => onTap!(i),
            trailing: CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: const Size(40, 40),
              onPressed: onMore == null ? null : () => onMore!(i),
              child: SfIcon(
                SfSymbols.ellipsis,
                size: 20,
                color: T.secondaryOf(context),
              ),
            ),
          ),
      ],
    );
  }
}

/// A glass capsule button with an optional icon and a text label
/// (GlasmioButton): 48dp tall, Capsule, Navigation glass, 17sp w500 label.
class MeiButton extends StatelessWidget {
  const MeiButton({
    super.key,
    this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  final Widget? icon;
  final String label;
  final VoidCallback? onTap;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final color = onTap == null
        ? T.tertiaryOf(context)
        : (primary ? T.accentOf(context) : T.contentOf(context));
    // Official GlassButton.custom owns the glass material, press/stretch and
    // accessibility semantics — no hand-assembled GlassContainer pill.
    return GlassButton.custom(
      onTap: onTap ?? () {},
      enabled: onTap != null,
      height: 48,
      shape: const LiquidRoundedSuperellipse(borderRadius: 24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) icon!,
            if (icon != null && label.isNotEmpty) const SizedBox(width: 4),
            if (label.isNotEmpty)
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: T.font,
                  fontSize: 17,
                  fontWeight: FontWeight.w500,
                  color: color,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Header action: 44dp circular glass icon button (GlasmioIconButton /
/// `meiloxHeaderAction`). The label is kept for semantics only.
class MeiIconAction extends StatelessWidget
    implements PinnedBarActionConvertible {
  const MeiIconAction({
    super.key,
    this.icon,
    this.label = '',
    required this.onTap,
  });

  final Widget? icon;
  final String label;
  final VoidCallback? onTap;

  @override
  GlassBarItem toGlassBarItem() => GlassBarItem.icon(
    icon: icon ?? SfIcon(SfSymbols.ellipsis, size: 20),
    onTap: onTap ?? () {},
    enabled: onTap != null,
    label: label.isEmpty ? null : label,
  );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GlassIconButton(
        icon:
            icon ??
            SfIcon(
              SfSymbols.ellipsis,
              size: 20,
              color: T.contentOf(context),
            ),
        size: 44,
        onPressed: onTap ?? () {},
      ),
    );
  }
}

/// Flat inset-grouped content card (GlasmioCard): elevated solid background,
/// 26dp corner, no glass layer.
class MeiCard extends StatelessWidget {
  const MeiCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.radius = 26,
    this.onTap,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    // Official solid surface card (`GlassContainer.card` with
    // `GlassSurfaceStyle.solid`, SKILL.md §4 Card row): flat grouped card,
    // no refractive glass layer nested inside list chrome.
    final card = GlassContainer.card(
      surfaceStyle: GlassSurfaceStyle.solid,
      shape: LiquidRoundedSuperellipse(borderRadius: radius),
      color: color ?? T.cardOf(context),
      padding: padding ?? EdgeInsets.zero,
      child: child,
    );
    final wrapped = margin == null
        ? card
        : Padding(padding: margin!, child: card);
    if (onTap == null) return wrapped;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: wrapped,
    );
  }
}

/// Flat capsule chip (original category tabs: primary fill when selected,
/// grouped background otherwise — no glass).
class MeiChip extends StatelessWidget {
  const MeiChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? T.accentOf(context) : T.systemGray5Of(context),
          borderRadius: BorderRadius.circular(50),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: T.font,
            fontSize: 15,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? const Color(0xFFFFFFFF) : T.contentOf(context),
          ),
        ),
      ),
    );
  }
}

/// Search bar matching `GlasmioSearchBar`: the resting capsule uses the solid
/// `segmentedControlBackground` (tertiary fill); it switches to the
/// Navigation glass surface once the field takes focus.
class MeiSearchBar extends StatefulWidget {
  const MeiSearchBar({
    super.key,
    this.controller,
    this.placeholder = '搜索',
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    this.focusNode,
  });

  final TextEditingController? controller;
  final String placeholder;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;

  /// Lets a page focus the field from its own header action.
  final FocusNode? focusNode;

  @override
  State<MeiSearchBar> createState() => _MeiSearchBarState();
}

class _MeiSearchBarState extends State<MeiSearchBar> {
  late final FocusNode _focus = widget.focusNode ?? FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  void _onFocus() {
    if (_focused != _focus.hasFocus) {
      setState(() => _focused = _focus.hasFocus);
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    if (widget.focusNode == null) _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassSearchBar(
      controller: widget.controller,
      focusNode: _focus,
      placeholder: widget.placeholder,
      enabled: widget.enabled,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      height: 44,
      surfaceStyle: GlassSurfaceStyle.glass,
    );
  }
}
