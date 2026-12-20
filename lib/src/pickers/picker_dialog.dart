import 'package:flutter/widgets.dart';

import '../overlays/one_ui_dialog.dart';

/// The time and color pickers supply their own surfaces and action rows.
Future<T?> showPickerDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  required String barrierLabel,
  required bool barrierDismissible,
}) => showOneUiDialog<T>(
  context: context,
  barrierLabel: barrierLabel,
  barrierDismissible: barrierDismissible,
  builder: (context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      minimum: EdgeInsets.only(bottom: keyboard > 0 ? 12 : 8),
      child: Padding(
        padding: EdgeInsets.fromLTRB(10, 8, 10, keyboard),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 372),
            child: SingleChildScrollView(child: builder(context)),
          ),
        ),
      ),
    );
  },
);
