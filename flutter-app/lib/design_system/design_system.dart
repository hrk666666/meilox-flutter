/// The single import surface for the design system.
///
/// Feature code must never import `package:liquid_glass_widgets/...` or
/// `package:meilox/design_system/...` sub-paths directly — only this file.
/// That keeps the glass library swappable and the quality tiers centralised.
library;

// The glass library's public surface that feature code may use. Re-exported
// here so `lib/pages/` never imports the package directly.
export 'package:liquid_glass_widgets/liquid_glass_widgets.dart'
    show
        GlassConfirmationDialogAction,
        GlassDialog,
        GlassDialogAction,
        GlassAppBar,
        GlassAppBarSurfaceStyle,
        GlassButton,
        GlassContainer,
        GlassDivider,
        GlassDisclosureGroup,
        GlassEditButton,
        GlassEditMenu,
        GlassEditScope,
        GlassGroupedSection,
        GlassIconButton,
        GlassListTile,
        GlassBackdropGroup,
        GlassMaterialize,
        GlassMenu,
        GlassMenuAlignment,
        GlassMenuItem,
        GlassMenuDivider,
        GlassMorphTrigger,
        GlassMorphController,
        GlassModalSheet,
        GlassSheetState,
        GlassSheetDetent,
        GlassSheetMode,
        GlassMorphAnchor,
        GlassNavigationShell,
        GlassNavigationLink,
        GlassNavigationStack,
        GlassPageRoute,
        GlassPopover,
        GlassPullDownButton,
        GlassQuality,
        GlassReorderableList,
        GlassScaffold,
        GlassSearchBar,
        GlassSegment,
        GlassSegmentedControl,
        GlassSlider,
        GlassStepper,
        GlassSwitch,
        GlassSwipeActionScope,
        GlassSwipeActions,
        GlassTab,
        GlassTabBar,
        GlassTabBarExtraButton,
        GlassTextField,
        GlassToast,
        GlassTextMagnifier,
        GlassToggle,
        GlassBadge,
        GlassContextMenu,
        GlassContextMenuAction,
        showGlassContextMenu,
        GlassDatePicker,
        LiquidGlassWidgets,
        LiquidRoundedSuperellipse,
        ProgressiveBlur,
        ProgressiveBlurDirection,
        GlassSurfaceStyle,
        showGlassConfirmationDialog,
        showGlassDatePicker;

export 'containers/list_tile.dart';
export 'motion/collapsing.dart';
export 'motion/springs.dart';
export 'navigation/glass_route.dart';
export 'navigation/bottom_bar_collapse.dart';
export 'navigation/bottom_chrome_reservation.dart';
export 'navigation/navigation_config.dart';
export 'navigation/navigation_presentation.dart';
export 'surfaces/blurred_cover.dart';
export 'icons/sf_icon.dart';
export 'containers/media_cards.dart';
export 'containers/section_title.dart';
export 'containers/mei_ui.dart';
export 'controls/filter_chips.dart';
export 'input/search_field.dart';
export 'surfaces/account_pill.dart';
export 'surfaces/cover_tint.dart';
export 'surfaces/compact_bottom_bar.dart';
export 'surfaces/artwork.dart';
export 'surfaces/mini_player.dart';
export 'surfaces/root_tab_bar.dart';
export 'tokens/tokens.dart';
export 'tokens/device_info.dart';
export 'navigation/wide_top_navigation.dart';
export 'navigation/wide_sidebar.dart';
