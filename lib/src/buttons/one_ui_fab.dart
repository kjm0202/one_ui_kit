import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../icons/icons.dart';

/// Floating action button surface.
enum OneUiFabStyle {
  /// Solid theme accent fill with a contrasting glyph.
  primary,

  /// Opaque theme surface with a contrasting glyph.
  surface,

  /// Translucent surface with blur subject to the theme.
  blur,

  /// Floating action with the Galaxy AI gradient.
  galaxyAi,
}

/// Circular or extended floating action button.
class OneUiFloatingActionButton extends StatelessWidget {
  /// Creates a floating action. Omit [label] for a circular button or provide
  /// it for an extended pill.
  const OneUiFloatingActionButton({
    super.key,
    required this.icon,
    this.label,
    this.onPressed,
    this.style = OneUiFabStyle.primary,
    this.mini = false,
    this.semanticsLabel,
  });

  /// Glyph that identifies the primary action.
  final OneUiIconData icon;

  /// Optional visible label for the extended button.
  final String? label;

  /// Called when the action is activated. Null disables the button.
  final VoidCallback? onPressed;

  /// Surface fill and default foreground treatment.
  final OneUiFabStyle style;

  /// Uses the smaller size for a compact floating action.
  final bool mini;

  /// Accessible name of the action. Useful when the button displays only a
  /// glyph.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final diameter = mini ? 44.0 : 56.0;
    final fg = switch (style) {
      OneUiFabStyle.primary => colors.onPrimary,
      OneUiFabStyle.galaxyAi => OneUiColors.white,
      _ => colors.onSurface,
    };
    final content = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: label == null ? 0 : 16,
        vertical: 8,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: diameter - 16,
          minWidth: label == null ? diameter : 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            OneUiIcon(icon, size: mini ? 22 : 28, color: fg),
            if (label != null) ...[
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  label!,
                  style: theme.textTheme.labelLarge.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
    const shape = StadiumBorder();
    final duration = OneUiMotion.resolveDuration(context, OneUiMotion.normal);
    // Keep the animated size inside the painted surface so its outline follows
    // the interpolated width throughout expansion and collapse.
    final animated = AnimatedSize(
      key: ValueKey(duration == Duration.zero),
      duration: duration,
      curve: OneUiMotion.standard,
      child: content,
    );
    Widget surface = style == OneUiFabStyle.blur
        ? OneUiBlurSurface(shape: shape, child: animated)
        : DecoratedBox(
            decoration: ShapeDecoration(
              shape: shape,
              color: switch (style) {
                OneUiFabStyle.primary => colors.primary,
                OneUiFabStyle.surface => colors.containerBackground,
                _ => null,
              },
              gradient: style == OneUiFabStyle.galaxyAi
                  ? colors.galaxyAiGradient
                  : null,
            ),
            child: animated,
          );
    if (semanticsLabel != null) surface = ExcludeSemantics(child: surface);
    return OneUiTappable(
      shape: shape,
      onTap: onPressed,
      semanticsLabel: semanticsLabel ?? (label == null ? icon.name : null),
      child: Opacity(opacity: onPressed == null ? 0.4 : 1, child: surface),
    );
  }
}
