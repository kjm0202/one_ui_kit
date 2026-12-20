import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../foundation/tooltip.dart';
import '../icons/icons.dart';

/// Visual treatment for an icon-only button.
enum OneUiIconButtonStyle {
  /// Draws a glyph without a background fill.
  plain,

  /// Fills the circle with the theme's neutral component color.
  tonal,

  /// Wraps the glyph in a circular glass surface.
  encapsulated,

  /// Uses the theme accent fill and its contrasting foreground.
  accent,
}

/// A circular action with an optional badge and tooltip.
class OneUiIconButton extends StatelessWidget {
  /// Creates a circular button. Supply exactly one of [icon] and
  /// [iconWidget], and use [tooltip] or [semanticsLabel] to name the action.
  const OneUiIconButton({
    super.key,
    this.icon,
    this.iconWidget,
    this.onPressed,
    this.onLongPress,
    this.style = OneUiIconButtonStyle.plain,
    this.size = 48,
    this.iconSize = 24,
    this.color,
    this.badge,
    this.tooltip,
    this.semanticsLabel,
  }) : assert((icon == null) != (iconWidget == null)),
       assert(size >= 40 && size < double.infinity),
       assert(iconSize > 0 && iconSize <= size);

  /// One UI glyph displayed at the center of the button.
  final OneUiIconData? icon;

  /// Custom glyph that inherits both the Flutter and One UI icon themes.
  final Widget? iconWidget;

  /// Called on tap or keyboard activation. The button is disabled when
  /// neither this nor [onLongPress] is set.
  final VoidCallback? onPressed;

  /// Handles a long press and takes precedence over the long-press tooltip
  /// trigger.
  final VoidCallback? onLongPress;

  /// Background treatment and default foreground of the circle.
  final OneUiIconButtonStyle style;

  /// Diameter of the circle and its tap target in logical pixels. Must be at
  /// least 40.
  final double size;

  /// Glyph size in logical pixels. Must be positive and no larger than
  /// [size].
  final double iconSize;

  /// Overrides the glyph tint chosen for [style].
  final Color? color;

  /// Non-interactive badge at the top, reading-direction end of the target.
  final Widget? badge;

  /// Hint shown on hover, or on long press when the button has no long-press
  /// action.
  final String? tooltip;

  /// Accessible name of the action. Defaults to [tooltip] or the glyph name.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final enabled = onPressed != null || onLongPress != null;
    final fg =
        color ??
        (style == OneUiIconButtonStyle.accent
            ? colors.onPrimary
            : colors.onSurface);
    const shape = CircleBorder();
    final glyph = IconTheme.merge(
      data: IconThemeData(size: iconSize, color: fg),
      child: OneUiIconTheme.merge(
        data: OneUiIconThemeData(size: iconSize, color: fg),
        child: iconWidget ?? OneUiIcon(icon!, size: iconSize, color: fg),
      ),
    );
    final accessibleLabel = semanticsLabel ?? tooltip ?? icon?.name;
    final content = Center(
      child: accessibleLabel == null ? glyph : ExcludeSemantics(child: glyph),
    );
    Widget surface = style == OneUiIconButtonStyle.encapsulated
        ? OneUiBlurSurface(
            shape: shape,
            sigma: OneUiBlur.subtleSigma,
            width: size,
            height: size,
            child: content,
          )
        : Container(
            width: size,
            height: size,
            decoration: ShapeDecoration(
              shape: shape,
              color: switch (style) {
                OneUiIconButtonStyle.tonal => colors.component,
                OneUiIconButtonStyle.accent => colors.primary,
                _ => const Color(0x00000000),
              },
            ),
            child: content,
          );
    if (badge != null) {
      surface = Stack(
        clipBehavior: Clip.none,
        children: [
          surface,
          PositionedDirectional(
            top: 0,
            end: 0,
            child: IgnorePointer(child: badge!),
          ),
        ],
      );
    }
    final result = OneUiTappable(
      shape: shape,
      onTap: onPressed,
      onLongPress: onLongPress,
      semanticsLabel: accessibleLabel,
      child: Opacity(opacity: enabled ? 1 : 0.4, child: surface),
    );
    return withSeslTooltip(
      context,
      tooltip: tooltip,
      triggerMode: onLongPress == null
          ? TooltipTriggerMode.longPress
          : TooltipTriggerMode.manual,
      child: result,
    );
  }
}
