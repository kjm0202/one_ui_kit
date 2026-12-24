import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';

/// Arrangement of the actions at the bottom of a [OneUiDialog].
enum OneUiDialogActionsAxis {
  /// Places actions side by side in reading order when they fit.
  horizontal,

  /// Stacks full-width actions from top to bottom.
  vertical,
}

/// An action displayed at the foot of a dialog.
@immutable
class OneUiDialogAction {
  /// Describes an action and its emphasis in a dialog. Use [onPressed] to
  /// close the route or handle the choice in place.
  const OneUiDialogAction({
    required this.label,
    this.onPressed,
    this.isDestructive = false,
    this.isPrimary = false,
    this.autofocus = false,
  });

  /// Visible action text and its accessible name.
  final String label;

  /// Invoked on pointer or keyboard activation. Null displays a disabled
  /// action.
  final VoidCallback? onPressed;

  /// Uses destructive emphasis for actions such as deleting data.
  final bool isDestructive;

  /// Uses primary emphasis for the principal action.
  final bool isPrimary;

  /// Requests initial keyboard focus for this action when it is enabled.
  final bool autofocus;
}

// Use Galaxy's installed system face for Latin text when available.
TextStyle dialogText(TextStyle style) =>
    style.fontFamilyFallback?.contains('sec') == true
    ? style
    : style.copyWith(fontFamilyFallback: ['sec', ...?style.fontFamilyFallback]);

TextStyle dialogHeading(OneUiThemeData theme) =>
    dialogText(theme.textTheme.subheadingEmphasised)
        .copyWith(fontSize: 17, height: 23 / 17);

// Settings sesl_alert_dialog and sesl_alert_dialog_button_bar. Resolve
// qualifiers against the whole window before SafeArea and keyboard insets.
class AlertSpacing {
  const AlertSpacing({
    this.inset = 10,
    this.top = 24,
    this.titleBottom = 12,
    this.messageBottom = 16,
    this.actionsBottom = 20,
  });

  factory AlertSpacing.forWindow(Size size) {
    final width = size.width.round();
    final height = size.height.round();
    if (size.width > size.height) {
      // sw412dp-land outranks w1920dp-land.
      if (height >= 412) {
        return const AlertSpacing(titleBottom: 4, messageBottom: 26);
      }
      if (width >= 1920) {
        return const AlertSpacing(titleBottom: 18, messageBottom: 24);
      }
      return const AlertSpacing(
        top: 12,
        titleBottom: 6,
        messageBottom: 8,
        actionsBottom: 8,
      );
    }
    // Adjacent w+1 and h+1 overrides restore the regular portrait values.
    // w352dp-h307dp-port cannot occur with a portrait Flutter window.
    if ((width == 361 && height == 399) || (width == 399 && height == 441)) {
      return AlertSpacing(
        inset: width == 361 ? 16 : 10,
        top: 12,
        titleBottom: 6,
        actionsBottom: 8,
      );
    }
    return const AlertSpacing();
  }

  final double inset;
  final double top;
  final double titleBottom;
  final double messageBottom;
  final double actionsBottom;
}

class DialogActions extends StatelessWidget {
  const DialogActions({
    super.key,
    required this.actions,
    this.axis = OneUiDialogActionsAxis.horizontal,
    this.horizontalMinHeight = 36,
    this.sesl = true,
  });

  final List<OneUiDialogAction> actions;
  final OneUiDialogActionsAxis axis;
  final double horizontalMinHeight;
  final bool sesl;

  // ButtonBarLayout reads sesl_dialog_button_bar_margin_bottom separately
  // from the padding below the entire group.
  Widget _stack(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final compactLand =
        size.width > size.height &&
        size.height.round() < 412 &&
        size.width.round() < 1920;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, action) in actions.indexed) ...[
          if (i > 0) SizedBox(height: compactLand ? 8 : 16),
          _DialogActionButton(action: action, minHeight: horizontalMinHeight),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (axis == OneUiDialogActionsAxis.vertical) {
      return _stack(context);
    }
    if (actions.length == 1) {
      return _DialogActionButton(
        action: actions.single,
        minHeight: horizontalMinHeight,
      );
    }
    final theme = OneUiTheme.of(context);
    final dividerColor = theme.isDark
        ? const Color(0xFFA3A3A7)
        : const Color(0xFF848487);
    return LayoutBuilder(
      builder: (context, constraints) {
        // Galaxy buttons share the space left over after measuring their labels.
        // The initial wrap_content pass includes button minimums and padding.
        final available = constraints.maxWidth - (actions.length - 1);
        final painter = TextPainter(
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          locale: Localizations.maybeLocaleOf(context),
          maxLines: 1,
        );
        final style = dialogHeading(theme)
            .copyWith(fontSize: actions.length == 3 ? 16 : 17);
        final widths = actions.map((action) {
          painter.text = TextSpan(text: action.label, style: style);
          painter.layout();
          if (!sesl) return painter.width;
          return math.max(
            42.0,
            painter.width + (actions.length == 3 ? 30 : 24),
          );
        }).toList();
        painter.dispose();
        final space =
            (available - widths.reduce((a, b) => a + b)) / actions.length;
        // ButtonBarLayout.onMeasure handles MEASURED_STATE_TOO_SMALL by
        // stacking the visible buttons and hiding the separators.
        if (sesl && actions.length <= 3 && space < 0) return _stack(context);
        return Row(
          children: [
            for (final (i, action) in actions.indexed) ...[
              if (i > 0)
                SizedBox(
                  width: 1,
                  height: 16,
                  child: ColoredBox(
                    color: dividerColor.withValues(alpha: sesl ? .23 : 1),
                  ),
                ),
              SizedBox(
                width: space >= (sesl ? 0 : (actions.length == 3 ? 30 : 24))
                    ? widths[i] + space
                    : (available / actions.length).clamp(0.0, double.infinity),
                child: _DialogActionButton(
                  action: action,
                  minHeight: horizontalMinHeight,
                  threeButtons: actions.length == 3,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _DialogActionButton extends StatelessWidget {
  const _DialogActionButton({
    required this.action,
    this.minHeight = 36,
    this.threeButtons = false,
  });
  final OneUiDialogAction action;
  final double minHeight;
  final bool threeButtons;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final color = action.onPressed == null
        ? colors.disabledColor(colors.onSurface)
        : action.isDestructive
        ? colors.error
        : action.isPrimary
        ? colors.primary
        : colors.onSurface;
    // Clock sesl_dialog_btn_default_borderless_recoil_background_light/dark
    // uses a fixed 26dp mask. Keep circular arcs even when large text makes
    // the button taller than 52dp and the default squircle stops being a pill.
    Widget button = OneUiTappable(
      onTap: action.onPressed,
      hitPadding: const EdgeInsets.symmetric(horizontal: 4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(26)),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight, minWidth: 34),
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: threeButtons ? 11 : 8,
              vertical: 4,
            ),
            child: Text(
              action.label,
              textAlign: TextAlign.center,
              style: dialogHeading(theme)
                  .copyWith(color: color, fontSize: threeButtons ? 16 : 17),
            ),
          ),
        ),
      ),
    );
    if (action.autofocus && action.onPressed != null) {
      button = CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.enter): action.onPressed!,
          const SingleActivator(LogicalKeyboardKey.space): action.onPressed!,
        },
        child: Focus(autofocus: true, skipTraversal: true, child: button),
      );
    }
    return button;
  }
}
