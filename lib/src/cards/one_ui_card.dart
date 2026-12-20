import 'package:flutter/widgets.dart';

import '../foundation/one_ui_shapes.dart';
import '../foundation/one_ui_spacing.dart';
import '../foundation/one_ui_tappable.dart';
import '../layout/one_ui_container.dart';

/// A standalone One UI card with a continuous rounded surface.
class OneUiCard extends StatelessWidget {
  /// Creates a card, optionally exposing tap and long-press actions.
  const OneUiCard({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.enabled = true,
    this.padding = OneUiSpacing.cardPadding,
    this.margin = EdgeInsets.zero,
    this.color,
    this.borderRadius = OneUiRadius.cardBorder,
    this.border,
    this.clipBehavior = Clip.antiAlias,
    this.semanticsLabel,
  });

  /// Content displayed within the card.
  final Widget child;

  /// Invoked when the card is tapped or activated with the keyboard.
  final VoidCallback? onTap;

  /// Invoked on a long press.
  final VoidCallback? onLongPress;

  /// Whether card interaction is enabled.
  final bool enabled;

  /// Insets between the surface edge and content.
  final EdgeInsetsGeometry padding;

  /// Space outside the card surface.
  final EdgeInsetsGeometry margin;

  /// Custom surface color; defaults to the theme container background.
  final Color? color;

  /// Continuous corner radii of the card.
  final BorderRadiusGeometry borderRadius;

  /// Optional outline of the card.
  final BorderSide? border;

  /// How content is clipped to the card surface.
  final Clip clipBehavior;

  /// Accessible label for the card.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final shape = OneUiSquircleBorder.card(borderRadius: borderRadius);
    Widget surface = OneUiContainer(
      padding: padding,
      color: color,
      shape: shape,
      border: border,
      clipBehavior: clipBehavior,
      child: child,
    );

    if (onTap != null || onLongPress != null) {
      surface = OneUiTappable(
        onTap: onTap,
        onLongPress: onLongPress,
        enabled: enabled,
        pressScale: 0.98,
        shape: shape,
        semanticsLabel: semanticsLabel,
        child: surface,
      );
    } else if (semanticsLabel != null || !enabled) {
      surface = Semantics(
        label: semanticsLabel,
        enabled: enabled ? null : false,
        child: surface,
      );
    }

    if (!enabled) {
      surface = ExcludeFocus(child: IgnorePointer(child: surface));
    }
    return Padding(padding: margin, child: surface);
  }
}
