import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../icons/icons.dart';

/// A tabular clock display using the platform's 12 or 24 hour preference.
///
/// [time] is already in the desired time zone. The parent updates it whenever
/// the displayed minute (or second) changes.
class OneUiClockReadout extends StatelessWidget {
  /// Creates a clock for a city card or a second-precision header.
  const OneUiClockReadout({
    super.key,
    required this.time,
    this.dayPeriod,
    this.seconds = false,
    this.fontWeight = FontWeight.w600,
    this.color,
  });

  /// The wall time to display, without any time zone conversion.
  final DateTime time;

  /// Localized prefix in 12 hour mode. Defaults to a trailing AM or PM.
  final String? dayPeriod;

  /// Whether to display seconds with fixed-width digits.
  final bool seconds;

  /// Weight of the numerals. The day period always uses semibold.
  final FontWeight fontWeight;

  /// Foreground override for the digits and day period.
  final Color? color;

  /// Preferred width for a time without seconds, including its day period.
  static double preferredWidth(BuildContext context) {
    // Reserve two hour digits even before 10:00. Android may scale the
    // day period differently from the numerals.
    final scaler = MediaQuery.textScalerOf(context);
    final fullDay = MediaQuery.alwaysUse24HourFormatOf(context);
    final periodSize = MediaQuery.sizeOf(context).shortestSide >= 512
        ? 18.0
        : 16.0;
    return scaler.scale(40) * 2.85 +
        (fullDay ? 0 : scaler.scale(periodSize) * 2.4);
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final wide = MediaQuery.sizeOf(context).shortestSide >= 512;
    final fullDay = MediaQuery.alwaysUse24HourFormatOf(context);
    String two(int value) => value.toString().padLeft(2, '0');
    final hour = fullDay ? two(time.hour) : '${(time.hour + 11) % 12 + 1}';
    final digits =
        '$hour:${two(time.minute)}${seconds ? ':${two(time.second)}' : ''}';
    final prefix = dayPeriod;
    final period = TextStyle(
      fontSize: wide && !seconds ? 18 : 16,
      fontWeight: FontWeight.w600,
    );
    return Text.rich(
      TextSpan(
        children: [
          if (!fullDay && prefix != null)
            TextSpan(text: '$prefix ', style: period),
          TextSpan(text: digits),
          if (!fullDay && prefix == null)
            TextSpan(text: time.hour < 12 ? ' AM' : ' PM', style: period),
        ],
      ),
      maxLines: 1,
      style: theme.textTheme.heading.copyWith(
        fontSize: seconds && !wide ? 36 : 40,
        fontFamily:
            seconds && theme.fontFamily == OneUiTypography.defaultFontFamily
            ? OneUiTypography.fixedNumericFontFamily
            : null,
        height: 1.08,
        color: color ?? theme.colorScheme.onSurface,
        fontWeight: fontWeight,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// A translucent city clock with a time-dependent tint.
///
/// Pass the city's wall time. The card transitions to its night appearance
/// at 18:00 and back to daylight at 06:00. It stacks the clock below the
/// city when the available width or accessibility text size requires it.
class OneUiWorldClockCard extends StatelessWidget {
  /// Creates a full city row. The caller provides localized descriptive text.
  const OneUiWorldClockCard({
    super.key,
    required this.city,
    required this.time,
    this.dayPeriod,
    this.difference,
    this.weatherIcon,
    this.temperature,
    this.weatherLabel,
    this.backdropGroupKey,
    this.onTap,
  }) : _converter = false,
       isLocal = false,
       relativeDay = null;

  /// Creates a compact city for a time zone converter.
  const OneUiWorldClockCard.converter({
    super.key,
    required this.city,
    required this.time,
    this.dayPeriod,
    this.isLocal = false,
    this.relativeDay,
    this.backdropGroupKey,
    this.onTap,
  }) : _converter = true,
       difference = null,
       weatherIcon = null,
       temperature = null,
       weatherLabel = null;

  /// City or local clock label.
  final String city;

  /// The city's wall time, as supplied to [OneUiClockReadout].
  final DateTime time;

  /// Localized prefix for 12 hour mode. Defaults to a trailing AM or PM.
  final String? dayPeriod;

  /// Time difference relative to the user's location.
  final String? difference;

  /// Optional weather glyph.
  final OneUiIconData? weatherIcon;

  /// Formatted temperature, including the unit.
  final String? temperature;

  /// Accessible description of the weather and temperature.
  final String? weatherLabel;

  /// Whether the converter shows the location marker for this clock.
  final bool isLocal;

  /// Optional previous or next day label in the converter.
  final String? relativeDay;

  /// May be shared between cards that never overlap.
  final BackdropKey? backdropGroupKey;

  /// Invoked on tap or keyboard activation.
  final VoidCallback? onTap;

  final bool _converter;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final night = time.hour < 6 || time.hour >= 18;
    final highContrast = MediaQuery.highContrastOf(context);
    final ink = night
        ? const Color(0xFFFCFCFF)
        : theme.isDark
        ? const Color(0xFFFAFAFA)
        : const Color(0xFF010102);
    final differenceInk = switch ((night, theme.isDark)) {
      (true, _) => const Color(0xFFE9E9EC),
      (false, true) => const Color(0xFF99999E),
      (false, false) => const Color(0xFF8C8C91),
    };
    // WeatherInfoView uses its own temperature ink on the daylight card.
    final temperatureInk = night
        ? differenceInk
        : theme.isDark
        ? const Color(0xFFFAFAFA)
        : const Color(0xFF252525);
    // World Clock's day/night drawables tint the screen backdrop once.
    // The content layer stays transparent, including during a time change.
    final daylight = theme.isDark
        ? const Color(0x4DCBCBCB)
        : const Color(0xB3FCFCFF);
    // drawable-night/list_item_content_area_night supplies the same fill
    // as the light theme, independently of the local time zone animation.
    final moonlight = theme.blurEnabled
        ? const Color(0x660B0B3D)
        : const Color(0xFF30324A);
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(26)),
    );
    final title = Text(
      city,
      style: theme.textTheme.subheadingEmphasised.copyWith(
        color: ink,
        fontSize: _converter ? 17 : 22,
        fontWeight: FontWeight.w600,
      ),
    );
    final digits = OneUiClockReadout(
      time: time,
      dayPeriod: dayPeriod,
      color: ink,
    );
    final card = TweenAnimationBuilder<double>(
      tween: Tween(end: night ? 1.0 : 0.0),
      // WorldclockViewHolder transitions only the stacked converter cards.
      duration:
          !_converter || highContrast || OneUiMotion.reduceMotionOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      builder: (context, darkness, child) => OneUiBlurSurface(
        shape: shape,
        backdropGroupKey: backdropGroupKey,
        sigma: OneUiBlur.subtleSigma,
        color: highContrast
            ? (night || theme.isDark
                  ? const Color(0xFF404951)
                  : const Color(0xFFFCFCFF))
            : Color.lerp(daylight, moonlight, darkness),
        borderSide: BorderSide(
          color: Color.lerp(
            const Color(0xCCFFFFFF),
            const Color(0x26FFFFFF),
            theme.isDark ? 1 : darkness,
          )!,
        ),
        shadows: isLocal
            ? const []
            : const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
        // The regular row wraps its content. Keep the S25 single-line
        // height as a floor and let multiline or scaled text grow.
        constraints: BoxConstraints(minHeight: _converter ? 0 : 116),
        // The slider uses worldclock_list_item_layout_converter and
        // timezone_converter_local_card_layout, both with weighted titles.
        padding: _converter
            ? const EdgeInsets.symmetric(horizontal: 22, vertical: 16)
            : EdgeInsetsDirectional.fromSTEB(
                18,
                34,
                weatherIcon != null || temperature != null ? 16 : 18,
                34,
              ),
        child: child!,
      ),
      child: _converter
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Expanded(child: title),
                    const SizedBox(width: 3),
                    OneUiIcon(
                      isLocal
                          ? OneUiIcons.locationOutline
                          : night
                          ? OneUiIcons.darkMode
                          : OneUiIcons.lightMode,
                      // timezone_converter_local_card_layout places the 25 dp
                      // location drawable in a 20 dp ImageView.
                      size: 20,
                      color: isLocal
                          ? (night || theme.isDark
                                ? const Color(0xFFFCFCFF)
                                : const Color(0xFF000000))
                          : night
                          ? const Color(0xFFD5E6F5)
                          : const Color(0xFFEBAF39),
                    ),
                  ],
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: digits,
                ),
                if (relativeDay case final day?)
                  Text(
                    day,
                    style: theme.textTheme.body.copyWith(
                      color: ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
              ],
            )
          : _summary(
              context,
              title,
              digits,
              highContrast ? ink : differenceInk,
              highContrast ? ink : temperatureInk,
            ),
    );
    return onTap == null
        ? card
        : OneUiTappable(shape: shape, onTap: onTap, child: card);
  }

  Widget _summary(
    BuildContext context,
    Widget title,
    Widget digits,
    Color secondary,
    Color temperatureInk,
  ) {
    final theme = OneUiTheme.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final style = theme.textTheme.body.copyWith(
      fontWeight: FontWeight.w400,
      color: secondary,
    );
    final details = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title,
        // The city and time-difference text boxes touch. Their line metrics
        // already separate the two baselines.
        if (difference case final label?)
          Text(label, style: style.copyWith(fontSize: 13)),
      ],
    );
    final hasWeather = weatherIcon != null || temperature != null;
    final weatherWidth = math.max(25.0, scaler.scale(16) * 25 / 16);
    final weather = Semantics(
      label: weatherLabel,
      excludeSemantics: weatherLabel != null,
      child: SizedBox(
        width: weatherWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (weatherIcon case final icon?)
              OneUiIcon(
                icon,
                size: 25,
                color: MediaQuery.highContrastOf(context)
                    ? secondary
                    : const Color(0xFFBDE4FF),
              ),
            if (temperature case final value?)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: style.copyWith(
                    fontSize: 16,
                    fontWeight: MediaQuery.highContrastOf(context)
                        ? FontWeight.w400
                        : FontWeight.w300,
                    color: temperatureInk,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    final digitWidth = OneUiClockReadout.preferredWidth(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        // Preserve enough space for a city name and its time difference.
        final stacked =
            constraints.maxWidth <
            scaler.scale(22) * 4.5 +
                digitWidth +
                10 +
                (hasWeather ? weatherWidth + 10 : 0);
        final clock = FittedBox(
          fit: BoxFit.scaleDown,
          alignment: stacked
              ? AlignmentDirectional.centerStart
              : AlignmentDirectional.centerEnd,
          // The One UI Sans digit ink sits about 3.5 dp above the centre
          // of a 43 dp line. Keep this correction proportional when scaled.
          child: theme.fontFamily == OneUiTypography.defaultFontFamily
              ? FractionalTranslation(
                  translation: const Offset(0, .08),
                  child: digits,
                )
              : digits,
        );
        final readout = Row(
          children: [
            if (stacked)
              Expanded(child: clock)
            else ...[
              Expanded(child: details),
              const SizedBox(width: 10),
              SizedBox(width: digitWidth, child: clock),
            ],
            if (hasWeather) ...[
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: math.max(0, constraints.maxWidth / 2 - 10),
                ),
                child: weather,
              ),
            ],
          ],
        );
        if (!stacked) return readout;
        return Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [details, const SizedBox(height: 8), readout],
        );
      },
    );
  }
}
