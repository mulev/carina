/// Carina's design system: the theme tokens every carina surface is drawn
/// from, and the components built on them.
///
/// Phase 3 fills the tokens and the theme; Phases 8 and 9 add the component
/// set.
library;

export 'src/design_system/theme/carina_theme.dart';
export 'src/design_system/theme/colors.dart';
export 'src/design_system/theme/radii.dart';
export 'src/design_system/theme/shadows.dart';
export 'src/design_system/theme/spacing.dart';
export 'src/design_system/theme/theme_overrides.dart';
export 'src/design_system/theme/typography.dart';

// Components — input & surfaces (Phase 8)
export 'src/design_system/components/app_bar.dart';
export 'src/design_system/components/bottom_sheet.dart';
export 'src/design_system/components/button.dart';
export 'src/design_system/components/chip.dart';
export 'src/design_system/components/dialog.dart';
export 'src/design_system/components/icon_button.dart';
export 'src/design_system/components/search_field.dart';
export 'src/design_system/components/setting_switch_row.dart';
export 'src/design_system/components/text_field.dart';

// Components — feedback & overlays (Phase 9)
export 'src/design_system/components/anchored_menu_layout.dart';
export 'src/design_system/components/empty_state.dart';
export 'src/design_system/components/fab.dart';
export 'src/design_system/components/fab_action_row.dart';
export 'src/design_system/components/filter_menu.dart';
export 'src/design_system/components/filter_section.dart';
export 'src/design_system/components/frame_safe_notifier.dart';
export 'src/design_system/components/loading_indicator.dart';
export 'src/design_system/components/skeleton_card.dart';
export 'src/design_system/components/skeleton_row.dart';
export 'src/design_system/components/toast.dart';
export 'src/design_system/components/toast_body.dart';
export 'src/design_system/components/toast_card.dart';
export 'src/design_system/components/toast_offsets.dart';
