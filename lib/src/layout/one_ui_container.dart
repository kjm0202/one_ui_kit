import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';

/// A themed content surface with continuous rounded corners.
class OneUiContainer extends StatelessWidget {
  /// Creates a solid or blurred One UI container.
  const OneUiContainer({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(OneUiSpacing.lg),
    this.margin,
    this.width,
    this.height,
    this.constraints,
    this.alignment,
    this.color,
    this.border,
    this.borderRadius = OneUiRadius.cardBorder,
    this.shape,
    this.useBlur = false,
    this.clipBehavior = Clip.antiAlias,
  });

  /// Content displayed inside the container.
  final Widget child;

  /// Insets between the surface and its content.
  final EdgeInsetsGeometry? padding;

  /// Space outside the surface.
  final EdgeInsetsGeometry? margin;

  /// Optional surface width, excluding margin.
  final double? width;

  /// Optional surface height, excluding margin.
  final double? height;

  /// Additional size constraints, excluding margin.
  final BoxConstraints? constraints;

  /// Optional alignment of the child within the surface.
  final AlignmentGeometry? alignment;

  /// Overrides the theme's solid surface color or blurred tint.
  final Color? color;

  /// Optional outline around the surface.
  final BorderSide? border;

  /// Corner radii of the squircle.
  final BorderRadiusGeometry borderRadius;

  /// Optional outline that takes precedence over [borderRadius].
  final OutlinedBorder? shape;

  /// Uses a translucent surface when theme blur is enabled.
  final bool useBlur;

  /// Clips solid content to the surface; blurred surfaces always clip.
  final Clip clipBehavior;

  @override
  Widget build(BuildContext context) {
    final colors = OneUiTheme.of(context).colorScheme;
    final surfaceShape =
        shape ?? OneUiSquircleBorder(borderRadius: borderRadius);
    final Widget surface;
    if (useBlur) {
      surface = OneUiBlurSurface(
        shape: surfaceShape,
        color: color,
        borderSide: border,
        padding: padding,
        width: width,
        height: height,
        constraints: constraints,
        alignment: alignment,
        child: child,
      );
    } else {
      surface = Container(
        padding: padding,
        width: width,
        height: height,
        constraints: constraints,
        alignment: alignment,
        decoration: ShapeDecoration(
          color: color ?? colors.containerBackground,
          shape: surfaceShape,
        ),
        foregroundDecoration: border == null
            ? null
            : ShapeDecoration(shape: surfaceShape.copyWith(side: border)),
        clipBehavior: clipBehavior,
        child: child,
      );
    }
    return margin == null ? surface : Padding(padding: margin!, child: surface);
  }
}
