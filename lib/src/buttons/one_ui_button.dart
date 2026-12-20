import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../icons/icons.dart';
import '../overlays/one_ui_progress_indicator.dart';

/// Visual treatment of a One UI button.
enum OneUiButtonVariant {
  /// Solid theme accent with a contrasting label for the primary action.
  accent,

  /// Neutral component fill for a secondary action.
  tonal,

  /// Transparent fill with a visible border.
  outlined,

  /// Text or icon action on an unfilled surface.
  text,

  /// Gradient-filled accent treatment for Galaxy AI actions.
  galaxyAi,

  /// Neutral rounded Android DeviceDefault button with a bounded ripple.
  deviceDefault,
}

/// Small (36), medium (48), or large (60) logical pixel minimum height.
/// The medium [OneUiButtonVariant.deviceDefault] button is 52 logical pixels.
enum OneUiButtonSize {
  /// Compact button with a 36 logical pixel minimum height by default.
  small,

  /// Standard button with a 48 logical pixel minimum height, or 52 for the
  /// DeviceDefault variant.
  medium,

  /// Large button with a 60 logical pixel minimum height by default.
  large,
}

/// An action with One UI press and keyboard feedback.
class OneUiButton extends StatelessWidget {
  /// Creates a button with a label, a custom child, or icon content. [label]
  /// and [child] are mutually exclusive, as are [icon] and [iconWidget].
  const OneUiButton({
    super.key,
    this.label,
    this.labelStyle,
    this.child,
    this.icon,
    this.iconWidget,
    this.trailingIcon,
    this.onPressed,
    this.onLongPress,
    this.variant = OneUiButtonVariant.accent,
    this.size = OneUiButtonSize.medium,
    this.padding,
    this.minHeight,
    this.expanded = false,
    this.loading = false,
    this.backgroundColor,
    this.foregroundColor,
    this.semanticsLabel,
  }) : assert(
         label != null ||
             child != null ||
             icon != null ||
             iconWidget != null ||
             trailingIcon != null,
       ),
       assert(minHeight == null || minHeight >= 0),
       assert(label == null || child == null),
       assert(icon == null || iconWidget == null);

  /// Visible button text. Use [child] for custom label content.
  final String? label;

  /// Merged with the variant's text style when [label] is supplied.
  final TextStyle? labelStyle;

  /// Custom content in the button's label position.
  final Widget? child;

  /// One UI glyph before the label or child.
  final OneUiIconData? icon;

  /// Custom widget in place of the leading [icon].
  final Widget? iconWidget;

  /// Optional glyph after the label or child.
  final OneUiIconData? trailingIcon;

  /// Called on tap or keyboard activation when the button is enabled.
  final VoidCallback? onPressed;

  /// Optional independent gesture for holding down the button.
  final VoidCallback? onLongPress;

  /// Surface, typography, and feedback treatment.
  final OneUiButtonVariant variant;

  /// Preset for the content padding, label size, and minimum height.
  final OneUiButtonSize size;

  /// Content insets. Defaults to the insets for [size].
  final EdgeInsetsGeometry? padding;

  /// Minimum height of the button. Enlarged text may increase the height.
  final double? minHeight;

  /// Fills the horizontal space supplied by a bounded parent.
  final bool expanded;

  /// Replaces the leading icon with four dots tinted to match the label.
  /// While loading, the button ignores taps and long presses.
  final bool loading;

  /// Overrides the variant's fill and replaces its gradient when supplied.
  final Color? backgroundColor;

  /// Overrides the default text and icon tint.
  final Color? foregroundColor;

  /// Accessible name replacing the content's semantics. Supply a localized
  /// name for icon-only actions.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final enabled = !loading && (onPressed != null || onLongPress != null);
    final deviceDefault = variant == OneUiButtonVariant.deviceDefault;
    final flat = variant == OneUiButtonVariant.text;
    final (
      height,
      horizontal,
      vertical,
      fontSize,
      glyphSize,
    ) = deviceDefault || variant == OneUiButtonVariant.galaxyAi
        ? switch (size) {
            OneUiButtonSize.small => (36.0, 14.0, 8.0, 14.0, 18.0),
            OneUiButtonSize.medium => (
              deviceDefault ? 52.0 : 48.0,
              deviceDefault ? 16.0 : 20.0,
              deviceDefault ? 8.0 : 12.0,
              15.0,
              20.0,
            ),
            OneUiButtonSize.large => (60.0, 24.0, 18.0, 20.0, 24.0),
          }
        : flat
        ? switch (size) {
            OneUiButtonSize.small => (36.0, 16.0, 6.0, 15.0, 18.0),
            OneUiButtonSize.medium => (48.0, 16.0, 8.0, 18.0, 20.0),
            OneUiButtonSize.large => (60.0, 16.0, 8.0, 18.0, 24.0),
          }
        : switch (size) {
            OneUiButtonSize.small => (36.0, 16.0, 4.0, 13.0, 18.0),
            OneUiButtonSize.medium => (48.0, 16.0, 10.0, 15.0, 20.0),
            OneUiButtonSize.large => (60.0, 16.0, 14.0, 17.0, 24.0),
          };
    final (background, foreground) = switch (variant) {
      OneUiButtonVariant.accent => (colors.primary, colors.onPrimary),
      OneUiButtonVariant.tonal => (
        colors.containerBackground,
        colors.onSurface,
      ),
      OneUiButtonVariant.outlined ||
      OneUiButtonVariant.text => (const Color(0x00000000), colors.primary),
      OneUiButtonVariant.galaxyAi => (
        const Color(0x00000000),
        OneUiColors.white,
      ),
      OneUiButtonVariant.deviceDefault =>
        theme.isDark
            ? (const Color(0xFF2D2D30), const Color(0xFFFAFAFF))
            : (const Color(0xFFE4E4E7), OneUiColors.darkBackground),
    };
    final fg = foregroundColor ?? foreground;
    final fill = backgroundColor ?? background;
    final opacity = enabled || loading ? 1.0 : .4;
    final shape = deviceDefault
        ? RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              size == OneUiButtonSize.small ? 16 : 18,
            ),
          )
        : StadiumBorder(
            side: variant == OneUiButtonVariant.outlined
                ? BorderSide(color: fg, width: 1)
                : BorderSide.none,
          );
    final textStyle = theme.textTheme.labelLarge.copyWith(
      color: fg,
      fontSize: fontSize,
      fontWeight: deviceDefault
          ? size == OneUiButtonSize.medium &&
                    label != null &&
                    theme.textTheme.labelLarge.fontFamily ==
                        OneUiTypography.defaultFontFamily
                ? FontWeight.w600
                : FontWeight.w500
          : FontWeight.w700,
      height: 1.2,
    );
    final leading =
        iconWidget ??
        (icon == null ? null : OneUiIcon(icon!, size: glyphSize, color: fg));
    Widget? content = child;
    if (label != null) {
      content = Text(label!, textAlign: TextAlign.center, style: labelStyle);
    }
    final row = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          ExcludeSemantics(
            child: OneUiCircularProgressIndicator(size: glyphSize, color: fg),
          )
        else
          ?leading,
        if ((loading || leading != null) && content != null)
          const SizedBox(width: 10),
        if (content != null) Flexible(child: content),
        if (trailingIcon != null) ...[
          if (content != null || leading != null || loading)
            const SizedBox(width: 10),
          OneUiIcon(trailingIcon!, size: glyphSize, color: fg),
        ],
      ],
    );
    Widget surface = Container(
      constraints: BoxConstraints(minHeight: minHeight ?? height),
      padding:
          padding ??
          EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical),
      decoration: ShapeDecoration(
        shape: shape,
        color: variant == OneUiButtonVariant.galaxyAi && backgroundColor == null
            ? null
            : deviceDefault && opacity < 1
            ? fill.withValues(alpha: fill.a * opacity)
            : fill,
        gradient:
            variant == OneUiButtonVariant.galaxyAi && backgroundColor == null
            ? colors.galaxyAiGradient
            : null,
      ),
      child: DefaultTextStyle(
        style: textStyle,
        child: IconTheme.merge(
          data: IconThemeData(color: fg, size: glyphSize),
          child: OneUiIconTheme.merge(
            data: OneUiIconThemeData(color: fg, size: glyphSize),
            // The native fill and label use independent disabled tints.
            child: deviceDefault && opacity < 1
                ? Opacity(opacity: opacity, child: row)
                : row,
          ),
        ),
      ),
    );
    if (expanded) {
      final inner = surface;
      surface = LayoutBuilder(
        builder: (context, constraints) => constraints.hasBoundedWidth
            ? SizedBox(width: constraints.maxWidth, child: inner)
            : inner,
      );
    }
    if (semanticsLabel != null) surface = ExcludeSemantics(child: surface);
    return OneUiTappable(
      onTap: onPressed,
      onLongPress: onLongPress,
      enabled: enabled,
      shape: shape,
      semanticsLabel: semanticsLabel,
      pressRipple: deviceDefault,
      pressedOverlay: deviceDefault && !theme.isDark
          ? const Color(0x1A000000)
          : null,
      child: Opacity(opacity: deviceDefault ? 1 : opacity, child: surface),
    );
  }
}
