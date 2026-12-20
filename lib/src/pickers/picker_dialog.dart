import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../overlays/one_ui_dialog.dart';

/// Solid SESL picker windows use the dialog colorBackground through
/// sesl_dialog_inset_background. Preserve an explicit host surface override.
Color pickerSurface(OneUiColorScheme colors) {
  final dark = colors.brightness == Brightness.dark;
  final defaultCard = dark
      ? OneUiColors.darkContainerBackground
      : OneUiColors.lightContainerBackground;
  if (colors.containerBackground != defaultCard) {
    return colors.containerBackground;
  }
  return colors.foreground;
}

/// The time and color pickers supply their own surfaces and action rows.
Future<T?> showPickerDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  required String barrierLabel,
  required bool barrierDismissible,
  double? landscapePhoneWidth,
}) => showOneUiDialog<T>(
  context: context,
  barrierLabel: barrierLabel,
  barrierDismissible: barrierDismissible,
  builder: (context) {
    final screen = MediaQuery.sizeOf(context);
    final landscapePhone =
        screen.width > screen.height && screen.shortestSide < 600;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      minimum: EdgeInsets.only(bottom: keyboard > 0 ? 12 : 8),
      child: Padding(
        padding: EdgeInsets.fromLTRB(10, 8, 10, keyboard),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: landscapePhone ? landscapePhoneWidth ?? 372 : 372,
            ),
            child: SingleChildScrollView(child: builder(context)),
          ),
        ),
      ),
    );
  },
);
