import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

/// Overrides the color, size and opacity of descendant One UI icons.
@immutable
class OneUiIconThemeData {
  /// Creates optional defaults for icon tint, size, and opacity. Null lets
  /// the icon use the next applicable default.
  const OneUiIconThemeData({this.color, this.size, this.opacity})
    : assert(size == null || (size >= 0 && size < double.infinity)),
      assert(opacity == null || (opacity >= 0 && opacity <= 1));

  /// Preferred icon tint.
  final Color? color;

  /// Preferred icon size in logical pixels.
  final double? size;

  /// Alpha multiplier from zero to one.
  final double? opacity;

  /// Returns icon defaults with the supplied non-null properties replaced.
  OneUiIconThemeData copyWith({Color? color, double? size, double? opacity}) =>
      OneUiIconThemeData(
        color: color ?? this.color,
        size: size ?? this.size,
        opacity: opacity ?? this.opacity,
      );

  /// Interpolates the tint, size, and opacity from [a] to [b] using [t].
  static OneUiIconThemeData lerp(
    OneUiIconThemeData a,
    OneUiIconThemeData b,
    double t,
  ) {
    if (t == 0) return a;
    if (t == 1) return b;
    return OneUiIconThemeData(
      color: Color.lerp(a.color, b.color, t),
      size: lerpDouble(a.size, b.size, t)?.clamp(0.0, double.maxFinite),
      opacity: lerpDouble(a.opacity, b.opacity, t)?.clamp(0.0, 1.0),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OneUiIconThemeData &&
          color == other.color &&
          size == other.size &&
          opacity == other.opacity;

  @override
  int get hashCode => Object.hash(color, size, opacity);
}

/// Supplies icon defaults to a subtree without altering Flutter's IconTheme.
class OneUiIconTheme extends InheritedTheme {
  /// Installs icon defaults for [child]. Use [OneUiIconTheme.merge] to
  /// preserve inherited values you leave null.
  const OneUiIconTheme({super.key, required this.data, required super.child});

  /// Default size, color, and opacity for the subtree's One UI icons.
  final OneUiIconThemeData data;

  /// Returns the nearest One UI icon theme data, or null if no theme is
  /// installed.
  static OneUiIconThemeData? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OneUiIconTheme>()?.data;

  /// Returns the nearest One UI icon theme data, or empty defaults when none
  /// is installed.
  static OneUiIconThemeData of(BuildContext context) =>
      maybeOf(context) ?? const OneUiIconThemeData();

  /// Merges non-null properties with the closest One UI icon theme.
  static Widget merge({
    Key? key,
    required OneUiIconThemeData data,
    required Widget child,
  }) => Builder(
    key: key,
    builder: (context) => OneUiIconTheme(
      data: of(context)
          .copyWith(color: data.color, size: data.size, opacity: data.opacity),
      child: child,
    ),
  );

  @override
  bool updateShouldNotify(OneUiIconTheme oldWidget) => data != oldWidget.data;

  @override
  Widget wrap(BuildContext context, Widget child) =>
      OneUiIconTheme(data: data, child: child);
}
