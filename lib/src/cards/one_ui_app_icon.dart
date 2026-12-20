import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';

/// The three supported app icon sizes.
enum OneUiAppIconSize {
  /// 64 logical pixels.
  small(64),

  /// 68 logical pixels.
  medium(68),

  /// 74 logical pixels.
  large(74);

  const OneUiAppIconSize(this.extent);

  /// Width and height in logical pixels.
  final double extent;
}

/// A Samsung-style app icon with continuous, rounded corners.
class OneUiAppIcon extends StatelessWidget {
  /// Creates an app icon with an optional image, glyph, or custom content.
  const OneUiAppIcon({
    super.key,
    this.child,
    this.icon,
    this.size = OneUiAppIconSize.large,
    this.backgroundColor,
    this.gradient,
    this.badge,
    this.onTap,
    this.semanticsLabel,
  }) : image = null,
       assert(child == null || icon == null);

  /// Displays a complete launcher image, including its original alpha mask.
  ///
  /// Pass pre-shaped artwork here. For a rectangular cover that needs a
  /// squircle mask, pass an [Image] as [child] to the default constructor.
  const OneUiAppIcon.image({
    super.key,
    required ImageProvider this.image,
    this.size = OneUiAppIconSize.large,
    this.badge,
    this.onTap,
    this.semanticsLabel,
  }) : child = null,
       icon = null,
       backgroundColor = null,
       gradient = null;

  /// Full-color artwork drawn without a second clip or background.
  final ImageProvider? image;

  /// Content filling the icon surface, clipped to the squircle.
  final Widget? child;

  /// A glyph or other widget centered inside the icon surface.
  final Widget? icon;

  /// The app icon size.
  final OneUiAppIconSize size;

  /// Solid background for the app icon.
  final Color? backgroundColor;

  /// Optional gradient painted over the solid background.
  final Gradient? gradient;

  /// Optional badge in the top trailing corner, outside the icon mask.
  final Widget? badge;

  /// Invoked when the icon is tapped or activated with the keyboard.
  final VoidCallback? onTap;

  /// Accessible label for the icon.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size.extent,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final extent = math.min(
          size.extent,
          math.min(constraints.maxWidth, constraints.maxHeight),
        );
        return Center(child: _surface(extent));
      },
    ),
  );

  Widget _surface(double extent) {
    final shape = OneUiSquircleBorder(
      borderRadius: BorderRadius.circular(extent * 0.35),
      smoothing: 0.8,
    );
    final contents = image == null ? child ?? Center(child: icon) : null;
    Widget surface = SizedBox.square(
      dimension: extent,
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          if (image case final artwork?)
            Image(
              image: artwork,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            )
          else
            ClipPath(
              clipper: ShapeBorderClipper(shape: shape),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: backgroundColor ?? const Color(0xFFD9D9D9),
                  gradient: gradient,
                ),
                child: semanticsLabel == null
                    ? contents
                    : ExcludeSemantics(child: contents),
              ),
            ),
          if (badge != null)
            PositionedDirectional(top: 0, end: 0, child: badge!),
        ],
      ),
    );
    if (onTap != null) {
      surface = OneUiTappable(
        shape: shape,
        onTap: onTap,
        semanticsLabel: semanticsLabel,
        child: surface,
      );
    } else if (semanticsLabel != null) {
      surface = Semantics(label: semanticsLabel, child: surface);
    }
    return surface;
  }
}
