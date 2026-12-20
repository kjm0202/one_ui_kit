import 'package:flutter/widgets.dart';

import 'one_ui_colors.dart';
import 'one_ui_motion.dart';
import 'one_ui_typography.dart';

/// Immutable configuration for a One UI widget subtree.
@immutable
class OneUiThemeData {
  /// Creates a theme from resolved colors and typography.
  const OneUiThemeData({
    required this.colorScheme,
    required this.textTheme,
    this.blurEnabled = true,
    this.fontFamily = OneUiTypography.defaultFontFamily,
  });

  /// Creates the standard light theme with optional overrides.
  factory OneUiThemeData.light({
    Color? primaryColor,
    String? fontFamily,
    bool blurEnabled = true,
    bool pureWhiteSurface = false,
  }) {
    final colors = OneUiColorScheme.light(
      primary: primaryColor,
      pureWhiteSurface: pureWhiteSurface,
    );
    return OneUiThemeData(
      colorScheme: colors,
      textTheme: OneUiTextTheme.fromColorScheme(colors, fontFamily: fontFamily),
      blurEnabled: blurEnabled,
      fontFamily: fontFamily ?? OneUiTypography.defaultFontFamily,
    );
  }

  /// Creates the standard dark theme with optional overrides.
  factory OneUiThemeData.dark({
    Color? primaryColor,
    String? fontFamily,
    bool blurEnabled = true,
    bool pureBlackBackground = false,
  }) {
    final colors = OneUiColorScheme.dark(
      primary: primaryColor,
      pureBlackBackground: pureBlackBackground,
    );
    return OneUiThemeData(
      colorScheme: colors,
      textTheme: OneUiTextTheme.fromColorScheme(colors, fontFamily: fontFamily),
      blurEnabled: blurEnabled,
      fontFamily: fontFamily ?? OneUiTypography.defaultFontFamily,
    );
  }

  /// Semantic color palette.
  final OneUiColorScheme colorScheme;

  /// Resolved text styles.
  final OneUiTextTheme textTheme;

  /// Whether backdrop blur is enabled by default.
  final bool blurEnabled;

  /// Preferred font family.
  final String fontFamily;

  /// Brightness of the current palette.
  Brightness get brightness => colorScheme.brightness;

  /// Whether this is a dark theme.
  bool get isDark => brightness == Brightness.dark;

  /// Returns a theme with the specified fields replaced.
  OneUiThemeData copyWith({
    OneUiColorScheme? colorScheme,
    OneUiTextTheme? textTheme,
    bool? blurEnabled,
    String? fontFamily,
  }) => OneUiThemeData(
    colorScheme: colorScheme ?? this.colorScheme,
    textTheme: textTheme ?? this.textTheme,
    blurEnabled: blurEnabled ?? this.blurEnabled,
    fontFamily: fontFamily ?? this.fontFamily,
  );

  /// Interpolates colors and text; discrete settings switch at halfway.
  static OneUiThemeData lerp(OneUiThemeData a, OneUiThemeData b, double t) {
    if (t == 0) return a;
    if (t == 1) return b;
    return OneUiThemeData(
      colorScheme: OneUiColorScheme.lerp(a.colorScheme, b.colorScheme, t),
      textTheme: OneUiTextTheme.lerp(a.textTheme, b.textTheme, t),
      blurEnabled: t < 0.5 ? a.blurEnabled : b.blurEnabled,
      fontFamily: t < 0.5 ? a.fontFamily : b.fontFamily,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OneUiThemeData &&
          colorScheme == other.colorScheme &&
          textTheme == other.textTheme &&
          blurEnabled == other.blurEnabled &&
          fontFamily == other.fontFamily;

  @override
  int get hashCode =>
      Object.hash(colorScheme, textTheme, blurEnabled, fontFamily);
}

/// Provides One UI theme data to descendant widgets.
class OneUiTheme extends InheritedTheme {
  /// Installs [data] for [child].
  const OneUiTheme({super.key, required this.data, required super.child});

  /// The inherited configuration.
  final OneUiThemeData data;

  /// Resolves the closest theme or creates a platform-brightness default.
  static OneUiThemeData of(BuildContext context) =>
      maybeOf(context) ??
      ((MediaQuery.maybePlatformBrightnessOf(context) ?? Brightness.light) ==
              Brightness.dark
          ? OneUiThemeData.dark()
          : OneUiThemeData.light());

  /// Returns the closest explicitly installed One UI theme, if any.
  static OneUiThemeData? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OneUiTheme>()?.data;

  /// Matches bright text edges on Galaxy dark surfaces without changing
  /// font weight, advances, or line wrapping. Apply after resolving the color.
  ///
  /// Supply [text] to restrict the adjustment to Korean labels. Omit it for
  /// controls with mixed content, such as a message editor or its counter.
  /// Custom fonts, shadows, variable axes and high contrast take precedence.
  static TextStyle withDeviceContrast(
    BuildContext context,
    TextStyle style, {
    String? text,
    double? opacity,
  }) {
    assert(opacity == null || opacity >= 0 && opacity <= 1);
    final color = style.color;
    if (color == null ||
        color.a < 1 ||
        style.shadows != null ||
        style.fontVariations != null ||
        !of(context).isDark ||
        MediaQuery.maybeHighContrastOf(context) == true ||
        !OneUiTypography.usesNarrowHangul(style, text: text)) {
      return style;
    }
    // Only adjust standard foreground colors unless the component has its
    // own measured palette.
    final semiboldCaption =
        style.fontWeight == FontWeight.w600 && style.fontSize == 13;
    final strength =
        opacity ??
        switch (color) {
          OneUiColors.white => switch (style.fontSize ?? 14) {
            <= 12 => .4,
            > 16 => .5,
            _ when semiboldCaption => .75,
            _ => .9,
          },
          OneUiColors.darkSecondary => .35,
          OneUiColors.darkSettingsTitle => .65,
          const Color(0xffccccce) => .55,
          _ => 0.0,
        };
    if (strength == 0) return style;
    // Keep the edge pass sharp. Even a 0.1 blur made the first frame of
    // a list of Hangul labels expensive on the S25. A subpixel offset keeps
    // this pass visible without changing advances or moving the baseline.
    final edgePixels = switch (style.fontSize) {
      10 => style.fontWeight == FontWeight.w600 ? .625 : .375,
      _ when semiboldCaption => .625,
      _ => .125,
    };
    final density = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    return style.copyWith(
      shadows: [
        Shadow(
          color: color.withValues(alpha: strength),
          offset: Offset(0, edgePixels / density),
        ),
      ],
    );
  }

  @override
  bool updateShouldNotify(OneUiTheme oldWidget) => data != oldWidget.data;

  @override
  Widget wrap(BuildContext context, Widget child) =>
      OneUiTheme(data: data, child: child);
}

/// Animates changes in theme data while respecting reduced motion.
class AnimatedOneUiTheme extends ImplicitlyAnimatedWidget {
  /// Creates an animated theme for [child].
  const AnimatedOneUiTheme({
    super.key,
    required this.data,
    required this.child,
    super.duration = OneUiMotion.normal,
    super.curve = OneUiMotion.standard,
    super.onEnd,
  });

  /// Target theme.
  final OneUiThemeData data;

  /// Subtree receiving interpolated theme data.
  final Widget child;

  @override
  ImplicitlyAnimatedWidgetState<AnimatedOneUiTheme> createState() =>
      _AnimatedOneUiThemeState();
}

class _OneUiThemeDataTween extends Tween<OneUiThemeData> {
  _OneUiThemeDataTween({required OneUiThemeData begin}) : super(begin: begin);

  @override
  OneUiThemeData lerp(double t) => OneUiThemeData.lerp(begin!, end!, t);
}

class _AnimatedOneUiThemeState
    extends AnimatedWidgetBaseState<AnimatedOneUiTheme> {
  _OneUiThemeDataTween? _data;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _data = visitor(
      _data,
      widget.data,
      (value) => _OneUiThemeDataTween(begin: value as OneUiThemeData),
    ) as _OneUiThemeDataTween?;
  }

  void _resolveMotion() {
    final duration = OneUiMotion.resolveDuration(context, widget.duration);
    controller.duration = duration;
    if (duration == Duration.zero && controller.isAnimating) {
      controller.value = 1;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolveMotion();
  }

  @override
  void didUpdateWidget(AnimatedOneUiTheme oldWidget) {
    super.didUpdateWidget(oldWidget);
    _resolveMotion();
  }

  @override
  Widget build(BuildContext context) =>
      OneUiTheme(data: _data!.evaluate(animation), child: widget.child);
}
