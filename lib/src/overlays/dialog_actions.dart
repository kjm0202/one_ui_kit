import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';

/// Arrangement of the actions at the bottom of a [OneUiDialog].
enum OneUiDialogActionsAxis {
  /// Places actions side by side, in reading order.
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

class DialogActions extends StatelessWidget {
  const DialogActions({
    super.key,
    required this.actions,
    this.axis = OneUiDialogActionsAxis.horizontal,
    this.horizontalMinHeight = 36,
    this.dividerAlpha = 1,
  });

  final List<OneUiDialogAction> actions;
  final OneUiDialogActionsAxis axis;
  final double horizontalMinHeight;
  final double dividerAlpha;

  @override
  Widget build(BuildContext context) {
    if (axis == OneUiDialogActionsAxis.vertical) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, action) in actions.indexed) ...[
            if (i > 0) const SizedBox(height: 16),
            _DialogActionButton(action: action),
          ],
        ],
      );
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
        // Fall back to equal, wrapping slots when the labels cannot fit.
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
          return painter.width;
        }).toList();
        painter.dispose();
        final space =
            (available - widths.reduce((a, b) => a + b)) / actions.length;
        return Row(
          children: [
            for (final (i, action) in actions.indexed) ...[
              if (i > 0)
                SizedBox(
                  width: 1,
                  height: 16,
                  child: ColoredBox(
                    color: dividerColor.withValues(alpha: dividerAlpha),
                  ),
                ),
              SizedBox(
                width: space >= (actions.length == 3 ? 30 : 24)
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
    Widget button = OneUiTappable(
      onTap: action.onPressed,
      borderRadius: const BorderRadius.all(Radius.circular(4)),
      pressScale: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight, minWidth: 42),
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: threeButtons ? 15 : 12,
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
