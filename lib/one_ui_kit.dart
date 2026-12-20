/// Flutter widgets and design tokens inspired by Samsung One UI 8.5 and 9.
///
/// Use [OneUiApp] to install the theme, named routes, and scroll behavior for
/// a full application. Give each page a [OneUiScaffold] to lay out its content,
/// navigation, and floating actions around the system bars and keyboard.
///
/// ```dart
/// import 'package:flutter/widgets.dart';
/// import 'package:one_ui_kit/one_ui_kit.dart';
///
/// void main() {
///   runApp(const OneUiApp(
///     title: 'Settings',
///     home: OneUiScaffold(
///       body: OneUiCollapsingList(
///         title: 'Settings',
///         children: [
///           OneUiCardGroup.settings(
///             children: [
///               OneUiListTile.settings(title: 'Language', subtitle: 'English'),
///               OneUiListTile.settings(title: 'Notifications'),
///             ],
///           ),
///         ],
///       ),
///     ),
///   ));
/// }
/// ```
///
/// ## Theme and layout
///
/// Customize the light and dark palettes with [OneUiThemeData.light] and
/// [OneUiThemeData.dark]. To use the kit in part of an existing Flutter app,
/// wrap the subtree in [OneUiTheme] and read its semantic colors and text
/// styles with [OneUiTheme.of]. Use [OneUiSpacing], [OneUiRadius], and
/// [OneUiBreakpoints] when building your own surfaces. For a custom scrolling
/// page, use [OneUiSliverAppBar] inside a scroll view with slivers.
///
/// ## Navigation and input
///
/// Use [OneUiNavigationBar] and [OneUiNavigationRail] to switch among top-level
/// pages. Supply both slots to [OneUiScaffold] for width-adaptive navigation.
/// Use [OneUiTabView] to switch between pages within a single destination or
/// [OneUiIconTabBar] for a strip of icon-only categories. For controls such as
/// [OneUiSwitch] and [OneUiSlider], store the current value in your state and
/// rebuild the control with the new value from its change callback.
/// [OneUiTextFormField] and [OneUiDropdownFormField] integrate with Flutter
/// forms.
///
/// ## Dialogs, pickers, and feedback
///
/// Use [showOneUiDialog] for a decision and [showOneUiBottomSheet] for
/// supplemental content or actions. The dialog and picker helpers, such as
/// [showOneUiDatePicker], return a future with the user's result. Handle a
/// null result when the user dismisses the route without confirming. Use
/// [showOneUiToast] for short feedback over the current page and
/// [OneUiLinearProgressIndicator] for ongoing work.
library;

export 'src/foundation/foundation.dart';
export 'src/icons/icons.dart';
export 'src/app/app.dart';
export 'src/layout/layout.dart';
export 'src/cards/cards.dart';
export 'src/navigation/navigation.dart';
export 'src/buttons/buttons.dart';
export 'src/inputs/inputs.dart';
export 'src/pickers/pickers.dart';
export 'src/overlays/overlays.dart';
