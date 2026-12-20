import 'package:flutter/widgets.dart';

import 'device_font_loader.dart';
import 'one_ui_colors.dart';

/// Base One UI typography, independent of theme colors.
abstract final class OneUiTypography {
  /// Preferred system typeface; the font is not bundled.
  static const String defaultFontFamily = 'One UI Sans APP VF';

  /// Korean companion to [defaultFontFamily] on supported Galaxy devices.
  static const String koreanFontFamily = 'One UI Sans KR VF';

  /// Proportional Galaxy dial-pad digits, including the full-height star.
  static const String numericFontFamily = 'sec-num';

  /// Monospaced Galaxy digits for changing readouts and time wheels.
  static const String fixedNumericFontFamily = 'sec-num-fixed';

  /// Fallback families used when the preferred typeface is unavailable.
  static const List<String> fontFamilyFallback = [
    koreanFontFamily,
    'OneUISans',
    'sec',
    'Roboto',
    'sans-serif',
  ];

  static final _deviceFonts = DeviceFontLoader(
    families: const {
      defaultFontFamily: 'OneUISans-VF.ttf',
      koreanFontFamily: 'OneUISansKR-VF.ttf',
      numericFontFamily: 'SECNum-VF.ttf',
      fixedNumericFontFamily: 'SECNumFixed-VF.ttf',
    },
  );

  /// Registers the One UI faces installed on the current Android device.
  ///
  /// Call once after initializing the binding and before [runApp]. This is
  /// optional. No fonts are bundled, downloaded or written to storage.
  /// Returns false if the primary system face is unavailable. Missing Korean
  /// and numeric faces fall back independently. Repeated calls share the load.
  static Future<bool> loadDeviceFonts() => _deviceFonts.load();

  static final _hangul = RegExp(r'[가-힣ㄱ-ㅎㅏ-ㅣ]');

  /// Whether this system text uses the narrow Hangul metrics found on Galaxy.
  /// Pass [text] to skip the correction for labels without Korean characters.
  static bool usesNarrowHangul(TextStyle style, {String? text}) =>
      style.fontFamily == defaultFontFamily &&
      (text == null || _hangul.hasMatch(text)) &&
      _hangulScale > 1;

  /// Adapts a Korean Settings label to the device's system Hangul metrics.
  ///
  /// Galaxy's narrow Hangul glyphs need a slightly larger type size to occupy
  /// the same space. Keep the design line height, and let the surrounding
  /// [Text] apply the user's text scaler just once. Custom font families keep
  /// their own metrics.
  static TextStyle forHangul(TextStyle style) {
    final size = style.fontSize;
    if (size == null || size <= 0 || !usesNarrowHangul(style)) return style;
    final adjusted = (size * _hangulScale).roundToDouble();
    if (adjusted <= size) return style;
    return style.copyWith(
      fontSize: adjusted,
      height: (style.height ?? 1) * size / adjusted,
    );
  }

  static final double _hangulScale = () {
    final probe = TextPainter(
      text: TextSpan(text: '한', style: body.copyWith(fontSize: 100)),
      textDirection: TextDirection.ltr,
      locale: const Locale('ko'),
    )..layout();
    final width = probe.width;
    probe.dispose();
    // The system face measured 86 logical pixels at this reference size.
    return width > 0 ? (91.4 / width).clamp(1.0, 1.0625) : 1.0;
  }();

  /// 34 logical pixel title text.
  static const TextStyle title = TextStyle(
    fontFamily: defaultFontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 34.0,
    fontWeight: FontWeight.w700,
    height: 1.15,
    letterSpacing: 0,
  );

  /// 24 logical pixel heading text.
  static const TextStyle heading = TextStyle(
    fontFamily: defaultFontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 24.0,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0,
  );

  /// 20 logical pixel subtitle text.
  static const TextStyle subtitle = TextStyle(
    fontFamily: defaultFontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 20.0,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: 0,
  );

  /// 17 logical pixel subheading text.
  static const TextStyle subheading = TextStyle(
    fontFamily: defaultFontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 17.0,
    fontWeight: FontWeight.w400,
    height: 1.3,
    letterSpacing: 0,
  );

  /// 17 logical pixel subheading emphasised text.
  static const TextStyle subheadingEmphasised = TextStyle(
    fontFamily: defaultFontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 17.0,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: 0,
  );

  /// 14 logical pixel body text.
  static const TextStyle body = TextStyle(
    fontFamily: defaultFontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 14.0,
    fontWeight: FontWeight.w400,
    height: 1.4,
    letterSpacing: 0,
  );

  /// 14 logical pixel body emphasised text.
  static const TextStyle bodyEmphasised = TextStyle(
    fontFamily: defaultFontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 14.0,
    fontWeight: FontWeight.w600,
    height: 1.4,
    letterSpacing: 0,
  );

  /// 15 logical pixel label large text.
  static const TextStyle labelLarge = TextStyle(
    fontFamily: defaultFontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 15.0,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0,
  );

  /// 13 logical pixel label medium text.
  static const TextStyle labelMedium = TextStyle(
    fontFamily: defaultFontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 13.0,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0,
  );

  /// 11 logical pixel label small text.
  static const TextStyle labelSmall = TextStyle(
    fontFamily: defaultFontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 11.0,
    fontWeight: FontWeight.w500,
    height: 1.2,
    letterSpacing: 0,
  );

  /// 12 logical pixel caption text.
  static const TextStyle caption = TextStyle(
    fontFamily: defaultFontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 12.0,
    fontWeight: FontWeight.w400,
    height: 1.3,
    letterSpacing: 0,
  );
}

/// Theme-resolved text styles for One UI components.
@immutable
class OneUiTextTheme {
  /// Creates a complete text theme.
  const OneUiTextTheme({
    required this.title,
    required this.heading,
    required this.subtitle,
    required this.subheading,
    required this.subheadingEmphasised,
    required this.body,
    required this.bodyEmphasised,
    required this.labelLarge,
    required this.labelMedium,
    required this.labelSmall,
    required this.caption,
  });

  /// Resolves the base styles against a semantic color scheme.
  factory OneUiTextTheme.fromColorScheme(
    OneUiColorScheme colors, {
    String? fontFamily,
  }) {
    TextStyle resolve(TextStyle style, {bool secondary = false}) =>
        style.copyWith(
          fontFamily: fontFamily ?? OneUiTypography.defaultFontFamily,
          color: secondary ? colors.onSurfaceVariant : colors.onSurface,
        );
    return OneUiTextTheme(
      title: resolve(OneUiTypography.title),
      heading: resolve(OneUiTypography.heading),
      subtitle: resolve(OneUiTypography.subtitle),
      subheading: resolve(OneUiTypography.subheading),
      subheadingEmphasised: resolve(OneUiTypography.subheadingEmphasised),
      body: resolve(OneUiTypography.body),
      bodyEmphasised: resolve(OneUiTypography.bodyEmphasised),
      labelLarge: resolve(OneUiTypography.labelLarge),
      labelMedium: resolve(OneUiTypography.labelMedium),
      labelSmall: resolve(OneUiTypography.labelSmall),
      caption: resolve(OneUiTypography.caption, secondary: true),
    );
  }

  /// The title text style.
  final TextStyle title;

  /// The heading text style.
  final TextStyle heading;

  /// The subtitle text style.
  final TextStyle subtitle;

  /// The subheading text style.
  final TextStyle subheading;

  /// The subheading emphasised text style.
  final TextStyle subheadingEmphasised;

  /// The body text style.
  final TextStyle body;

  /// The body emphasised text style.
  final TextStyle bodyEmphasised;

  /// The label large text style.
  final TextStyle labelLarge;

  /// The label medium text style.
  final TextStyle labelMedium;

  /// The label small text style.
  final TextStyle labelSmall;

  /// The caption text style.
  final TextStyle caption;

  /// Returns a text theme with selected styles replaced.
  OneUiTextTheme copyWith({
    TextStyle? title,
    TextStyle? heading,
    TextStyle? subtitle,
    TextStyle? subheading,
    TextStyle? subheadingEmphasised,
    TextStyle? body,
    TextStyle? bodyEmphasised,
    TextStyle? labelLarge,
    TextStyle? labelMedium,
    TextStyle? labelSmall,
    TextStyle? caption,
  }) => OneUiTextTheme(
    title: title ?? this.title,
    heading: heading ?? this.heading,
    subtitle: subtitle ?? this.subtitle,
    subheading: subheading ?? this.subheading,
    subheadingEmphasised: subheadingEmphasised ?? this.subheadingEmphasised,
    body: body ?? this.body,
    bodyEmphasised: bodyEmphasised ?? this.bodyEmphasised,
    labelLarge: labelLarge ?? this.labelLarge,
    labelMedium: labelMedium ?? this.labelMedium,
    labelSmall: labelSmall ?? this.labelSmall,
    caption: caption ?? this.caption,
  );

  /// Interpolates all text styles.
  static OneUiTextTheme lerp(OneUiTextTheme a, OneUiTextTheme b, double t) {
    if (t == 0) return a;
    if (t == 1) return b;
    return OneUiTextTheme(
      title: TextStyle.lerp(a.title, b.title, t)!,
      heading: TextStyle.lerp(a.heading, b.heading, t)!,
      subtitle: TextStyle.lerp(a.subtitle, b.subtitle, t)!,
      subheading: TextStyle.lerp(a.subheading, b.subheading, t)!,
      subheadingEmphasised: TextStyle.lerp(
        a.subheadingEmphasised,
        b.subheadingEmphasised,
        t,
      )!,
      body: TextStyle.lerp(a.body, b.body, t)!,
      bodyEmphasised: TextStyle.lerp(a.bodyEmphasised, b.bodyEmphasised, t)!,
      labelLarge: TextStyle.lerp(a.labelLarge, b.labelLarge, t)!,
      labelMedium: TextStyle.lerp(a.labelMedium, b.labelMedium, t)!,
      labelSmall: TextStyle.lerp(a.labelSmall, b.labelSmall, t)!,
      caption: TextStyle.lerp(a.caption, b.caption, t)!,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OneUiTextTheme &&
          title == other.title &&
          heading == other.heading &&
          subtitle == other.subtitle &&
          subheading == other.subheading &&
          subheadingEmphasised == other.subheadingEmphasised &&
          body == other.body &&
          bodyEmphasised == other.bodyEmphasised &&
          labelLarge == other.labelLarge &&
          labelMedium == other.labelMedium &&
          labelSmall == other.labelSmall &&
          caption == other.caption;

  @override
  int get hashCode => Object.hash(
    title,
    heading,
    subtitle,
    subheading,
    subheadingEmphasised,
    body,
    bodyEmphasised,
    labelLarge,
    labelMedium,
    labelSmall,
    caption,
  );
}
