import 'package:flutter/widgets.dart';

/// Motion tokens and reduced-motion helpers.
abstract final class OneUiMotion {
  /// 150 millisecond fast transition.
  static const Duration fast = Duration(milliseconds: 150);

  /// 250 millisecond normal transition.
  static const Duration normal = Duration(milliseconds: 250);

  /// 320 millisecond medium transition.
  static const Duration medium = Duration(milliseconds: 320);

  /// 420 millisecond slow transition.
  static const Duration slow = Duration(milliseconds: 420);

  /// Standard transition curve.
  static const Curve standard = Cubic(0.22, 0.25, 0.0, 1.0);

  /// SESL recoil tint release, independent of the scale transition.
  static const Curve sineOut33 = Cubic(0.17, 0.17, 0.67, 1.0);

  /// Smooth decelerating curve (One UI sine-out-80).
  static const Curve sineOut80 = Cubic(0.17, 0.17, 0.2, 1.0);

  /// Symmetric ease curve (One UI sine-in-out-33) used for menu dismissal and seek controls.
  static const Curve sineInOut33 = Cubic(0.33, 0.0, 0.67, 1.0);

  /// SESL sine-in-out-70 used for translation in refresh drawables.
  static const Curve sineInOut70 = Cubic(0.33, 0.0, 0.3, 1.0);

  /// One UI sine-in-out-80 curve used for seek bar track expansion.
  static const Curve sineInOut80 = Cubic(0.33, 0.0, 0.2, 1.0);

  /// One UI sine-in-out-90 curve used for seek bar release, snapping, and fades.
  static const Curve sineInOut90 = Cubic(0.33, 0.0, 0.1, 1.0);

  /// One UI checkbox and radio outer-ring press curve (133ms).
  static const Curve checkPress = Cubic(0.5, 0.0, 0.82, 1.0);

  /// One UI checkbox and radio outer-ring release curve (150ms).
  static const Curve checkRelease = Cubic(0.1, 0.0, 0.12, 1.0);

  /// One UI radio inner-dot overshoot curve (233ms after 50ms delay).
  static const Curve radioDotOvershoot = Cubic(0.365, 0.483, 0.0, 1.215);

  /// One UI bottom sheet settle curve.
  static const Curve bottomSheet = Cubic(0.1, 0.1, 0.0, 1.0);

  /// Android / One UI activity transition curve (fast_out_extra_slow_in).
  static const Curve activityTransition = ThreePointCubic(
    Offset(0.05, 0.0),
    Offset(0.133333, 0.06),
    Offset(0.166666, 0.4),
    Offset(0.208333, 0.82),
    Offset(0.25, 1.0),
  );

  /// Decelerating entrance curve.
  static const Curve decelerate = Cubic(0.05, 0.7, 0.1, 1.0);

  /// Fifth-power deceleration for calendar pages and chooser dismissal.
  static const Curve quinticDecelerate = _QuinticDeceleration();

  /// Accelerating exit curve.
  static const Curve accelerate = Cubic(0.3, 0.0, 0.8, 0.15);

  /// Whether the platform or parent requests reduced motion.
  static bool reduceMotionOf(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// Removes transition duration when reduced motion is requested.
  static Duration resolveDuration(BuildContext context, Duration duration) =>
      reduceMotionOf(context) ? Duration.zero : duration;
}

class _QuinticDeceleration extends Curve {
  const _QuinticDeceleration();

  @override
  double transformInternal(double t) {
    final rest = 1 - t;
    final squared = rest * rest;
    return 1 - squared * squared * rest;
  }
}
