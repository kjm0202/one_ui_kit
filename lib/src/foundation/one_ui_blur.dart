import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';

import 'one_ui_shapes.dart';
import 'one_ui_theme.dart';
import 'popup_backdrop.dart';

/// Flutter backdrop filter approximations in logical pixels.
///
/// Samsung's native blur presets apply a radius together with a color curve
/// and saturation. Those radius values are not Gaussian sigmas.
abstract final class OneUiBlur {
  /// Blur radius for the Figma sync plugin.
  static const double figmaRadius = 48.0;

  /// Gaussian sigma for the default backdrop filter.
  static const double sigma = 24.0;

  /// A lighter blur for smaller surfaces.
  static const double subtleSigma = 12.0;

  /// Gaussian sigma used by floating navigation bars and their docked actions.
  static const double navigationSigma = 14.0;
}

/// Supplies an optional pre-blurred background for popups over a static page.
///
/// Wrap the context used to open the popup. [builder] runs inside the popup
/// with the surface bounds, below its tint and content. Return null to use
/// live blur, for example when the viewport or the background has changed.
/// Ordinary page surfaces and opaque or high-contrast fallbacks are unaffected.
class OneUiPopupBackdrop extends InheritedTheme {
  /// Supplies a pre-blurred background to popups opened from [child]'s
  /// context.
  const OneUiPopupBackdrop({
    super.key,
    required this.builder,
    required super.child,
  });

  /// Builds a backdrop below the popup's content and tint. Return null when
  /// live blur should be used instead.
  final Widget? Function(BuildContext context) builder;

  @override
  Widget wrap(BuildContext context, Widget child) =>
      OneUiPopupBackdrop(builder: builder, child: child);

  @override
  bool updateShouldNotify(OneUiPopupBackdrop oldWidget) =>
      builder != oldWidget.builder;

  static Widget _resolve(
    BuildContext context,
    bool cache,
    double sigma,
    Widget live,
  ) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<OneUiPopupBackdrop>();
    if (scope != null && ModalRoute.of(context) is PopupRoute) {
      return scope.builder(context) ?? live;
    }
    return cache ? PopupBackdrop.wrap(context, sigma, live) : live;
  }
}

/// A clipped translucent surface with a non-blurred fallback.
class OneUiBlurSurface extends StatelessWidget {
  /// Creates a blurred surface using the current One UI theme.
  const OneUiBlurSurface({
    super.key,
    required this.child,
    this.borderRadius = OneUiRadius.cardBorder,
    this.shape,
    this.sigma = OneUiBlur.sigma,
    this.color,
    this.fallbackColor,
    this.borderSide,
    this.shadows,
    this.enableBlur,
    this.cacheDuringTransition = false,
    this.backdropGroupKey,
    this.padding,
    this.alignment,
    this.width,
    this.height,
    this.constraints,
  }) : assert(sigma >= 0 && sigma < double.infinity);

  /// Content displayed over the surface.
  final Widget child;

  /// Default squircle radii when [shape] is omitted.
  final BorderRadiusGeometry borderRadius;

  /// Optional shape overriding the default squircle.
  final OutlinedBorder? shape;

  /// Gaussian blur standard deviation.
  final double sigma;

  /// Optional custom tint.
  final Color? color;

  /// Explicit fill when backdrop blur is disabled, including selector alpha.
  final Color? fallbackColor;

  /// Optional outline overriding the shape's side.
  final BorderSide? borderSide;

  /// Optional drop shadows, clipped out of the translucent surface interior.
  final List<BoxShadow>? shadows;

  /// Overrides the theme's blur preference.
  final bool? enableBlur;

  /// Reuse a blurred page image while a One UI popup enters or exits.
  /// The live filter resumes at rest. Explicit popup backgrounds take priority.
  final bool cacheDuringTransition;

  /// Share a backdrop only between non-overlapping surfaces.
  final BackdropKey? backdropGroupKey;

  /// Insets around the child.
  final EdgeInsetsGeometry? padding;

  /// Alignment of the child.
  final AlignmentGeometry? alignment;

  /// Optional surface width.
  final double? width;

  /// Optional surface height.
  final double? height;

  /// Additional layout constraints.
  final BoxConstraints? constraints;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final blur = enableBlur ?? theme.blurEnabled;
    final base = shape ?? OneUiSquircleBorder(borderRadius: borderRadius);
    final outline =
        borderSide ??
        (blur || base.side != BorderSide.none
            ? base.side
            : BorderSide(color: colors.border, width: 0.5));
    final surfaceShape = base.copyWith(side: outline);
    final tint = blur
        ? color ?? colors.blurTint
        : fallbackColor ??
              Color.alphaBlend(
                color ?? colors.containerBackground,
                colors.containerBackground.withValues(alpha: 1),
              );
    final content = Container(
      width: width,
      height: height,
      constraints: constraints,
      padding: padding,
      alignment: alignment,
      decoration: ShapeDecoration(
        color: tint,
        shape: base.copyWith(side: BorderSide.none),
      ),
      foregroundDecoration: ShapeDecoration(shape: surfaceShape),
      child: child,
    );
    final direction = Directionality.maybeOf(context);
    final surfaceShadows = shadows;
    // Paint exterior shadows last so they aren't sampled into the glass.
    // Change only the background layer as blur is toggled. A field or scroll
    // view in the foreground must keep its element, focus and position.
    return CustomPaint(
      foregroundPainter: surfaceShadows == null || surfaceShadows.isEmpty
          ? null
          : _OuterShadowPainter(base, direction, surfaceShadows),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: base, textDirection: direction),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            if (blur && sigma > 0 && tint.a < 1)
              Positioned.fill(
                child: OneUiPopupBackdrop._resolve(
                  context,
                  cacheDuringTransition && backdropGroupKey == null,
                  sigma,
                  BackdropFilter(
                    backdropGroupKey: backdropGroupKey,
                    filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            content,
          ],
        ),
      ),
    );
  }
}

class _OuterShadowPainter extends CustomPainter {
  const _OuterShadowPainter(this.shape, this.textDirection, this.shadows);

  final OutlinedBorder shape;
  final TextDirection? textDirection;
  final List<BoxShadow> shadows;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final shapePath = shape.getOuterPath(rect, textDirection: textDirection);
    final exterior = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Rect.largest)
      ..addPath(shapePath, Offset.zero);

    canvas.save();
    canvas.clipPath(exterior);
    for (final shadow in shadows) {
      final bounds = rect.inflate(shadow.spreadRadius).shift(shadow.offset);
      if (bounds.isEmpty) continue;
      canvas.drawPath(
        shape.getOuterPath(bounds, textDirection: textDirection),
        shadow.toPaint(),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OuterShadowPainter oldDelegate) =>
      shape != oldDelegate.shape ||
      textDirection != oldDelegate.textDirection ||
      !listEquals(shadows, oldDelegate.shadows);
}
