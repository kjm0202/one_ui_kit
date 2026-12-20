import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';

/// A controlled row of weekday toggles for a recurring schedule.
///
/// Days use [DateTime.weekday] values. Each selection is reported immediately.
class OneUiWeekdayPicker extends StatelessWidget {
  /// Creates a controlled weekly schedule row. Rebuild with the set from
  /// [onChanged] after a day is toggled.
  const OneUiWeekdayPicker({
    super.key,
    required this.selectedDays,
    required this.onChanged,
    this.firstDayOfWeek = DateTime.sunday,
    this.locale,
  }) : assert(
         firstDayOfWeek >= DateTime.monday && firstDayOfWeek <= DateTime.sunday,
       );

  /// Selected day values from [DateTime.monday] to [DateTime.sunday].
  final Set<int> selectedDays;

  /// Receives the updated selection. Null disables the row.
  final ValueChanged<Set<int>>? onChanged;

  /// Day at the start of the row in reading order.
  final int firstDayOfWeek;

  /// Overrides the ambient locale for English and Korean weekday labels.
  final Locale? locale;

  static const _names = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _korean = ['월', '화', '수', '목', '금', '토', '일'];
  static const _selectionCurve = Cubic(.33, 0, .40, 1);
  static const _labelCurve = Cubic(.38, .20, 0, .78);

  void _toggle(int day) {
    final result = Set<int>.of(selectedDays);
    if (!result.remove(day)) result.add(day);
    onChanged?.call(Set<int>.unmodifiable(result));
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final korean =
        (locale ?? Localizations.maybeLocaleOf(context))?.languageCode == 'ko';
    final direction = Directionality.maybeOf(context) ?? TextDirection.ltr;
    final enabled = onChanged != null;
    final duration = OneUiMotion.resolveDuration(
      context,
      const Duration(milliseconds: 260),
    );
    final wide = MediaQuery.sizeOf(context).shortestSide >= 512;
    final fontSize = wide ? 15.0 : 13.0;
    // Clock alarm_repeat_btn_select_circle_radius is 15dp or 16dp (sw512dp).
    final size = math.max(
      wide ? 32.0 : 30.0,
      MediaQuery.textScalerOf(context).scale(fontSize) + 8,
    );
    final target = math.max(48.0, size + 8);
    // S25 Clock alarm_repeat_toggle_btn_text_color_normal / _select.
    final highContrast = MediaQuery.highContrastOf(context);
    final dark = theme.isDark;
    final onSurface = theme.colorScheme.onSurface;
    final defaultInk = dark
        ? OneUiColors.darkSettingsTitle
        : OneUiColors.lightSettingsTitle;
    final labelInk = highContrast || onSurface != defaultInk
        ? onSurface
        : dark
        ? OneUiColors.lightForeground
        : OneUiColors.darkBackground;
    final selectedInk = highContrast
        ? OneUiColors.white
        : dark
        ? OneUiColors.darkBackground
        : OneUiColors.lightForeground;
    final font = theme.textTheme.labelMedium.copyWith(
      color: labelInk,
      fontFamily: theme.fontFamily == OneUiTypography.defaultFontFamily
          ? 'sec'
          : null,
      fontSize: fontSize,
      fontWeight: FontWeight.w400,
      height: 1,
    );
    final selectedColor = dark && !highContrast
        ? const Color(0xFF8587FE)
        : const Color(0xFF6060E6);
    final days = [
      for (var index = 0; index < DateTime.daysPerWeek; index++)
        (firstDayOfWeek - 1 + index) % DateTime.daysPerWeek + 1,
    ];

    return FocusTraversalGroup(
      child: Focus(
        canRequestFocus: false,
        onKeyEvent: (_, event) {
          if (!enabled ||
              (event is! KeyDownEvent && event is! KeyRepeatEvent)) {
            return KeyEventResult.ignored;
          }
          final move = switch (event.logicalKey) {
            LogicalKeyboardKey.arrowLeft => TraversalDirection.left,
            LogicalKeyboardKey.arrowRight => TraversalDirection.right,
            _ => null,
          };
          if (move == null) return KeyEventResult.ignored;
          return FocusManager.instance.primaryFocus?.focusInDirection(move) ==
                  true
              ? KeyEventResult.handled
              : KeyEventResult.ignored;
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final minimumWidth = target * DateTime.daysPerWeek;
            final width = constraints.hasBoundedWidth
                ? math.max(minimumWidth, constraints.maxWidth)
                : minimumWidth;
            final row = SizedBox(
              width: width,
              height: target,
              child: Row(
                textDirection: direction,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final day in days)
                    Expanded(
                      key: ValueKey((#weekdaySlot, day)),
                      child: _day(
                        day,
                        theme: theme,
                        korean: korean,
                        size: size,
                        selectedColor: selectedColor,
                        selectedInk: selectedInk,
                        duration: duration,
                        font: font,
                      ),
                    ),
                ],
              ),
            );
            if (!constraints.hasBoundedWidth || width <= constraints.maxWidth) {
              return row;
            }
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: row,
            );
          },
        ),
      ),
    );
  }

  Widget _day(
    int day, {
    required OneUiThemeData theme,
    required bool korean,
    required double size,
    required Color selectedColor,
    required Color selectedInk,
    required Duration duration,
    required TextStyle font,
  }) {
    final selected = selectedDays.contains(day);
    final enabled = onChanged != null;
    final name = korean ? '${_korean[day - 1]}요일' : _names[day - 1];
    final color = switch (day) {
      DateTime.sunday =>
        theme.isDark ? const Color(0xFFFC6C65) : const Color(0xFFD93E36),
      DateTime.saturday =>
        theme.isDark ? const Color(0xFF3AB0FF) : const Color(0xFF216CC8),
      _ => font.color,
    };
    return OneUiTappable(
      key: ValueKey(day),
      enabled: enabled,
      onTap: enabled ? () => _toggle(day) : null,
      semanticsLabel: name,
      semanticsSelected: selected,
      shape: const CircleBorder(),
      pressScale: 1,
      pressedOverlay: const Color(0x00000000),
      child: ExcludeSemantics(
        child: Opacity(
          opacity: enabled ? 1 : .38,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedScale(
                key: ValueKey((#circle, duration == Duration.zero)),
                scale: selected ? 1 : 0,
                duration: duration == Duration.zero
                    ? Duration.zero
                    : selected
                    ? const Duration(milliseconds: 300)
                    : const Duration(milliseconds: 200),
                curve: _selectionCurve,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: selectedColor,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(dimension: size),
                ),
              ),
              AnimatedDefaultTextStyle(
                key: ValueKey((#label, duration == Duration.zero)),
                style: font.copyWith(color: selected ? selectedInk : color),
                duration: selected ? duration : Duration.zero,
                curve: _labelCurve,
                child: Transform.translate(
                  offset: korean ? const Offset(.25, 2 / 3) : Offset.zero,
                  child: Text(korean ? _korean[day - 1] : _names[day - 1][0]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
