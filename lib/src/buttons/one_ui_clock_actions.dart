import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../foundation/pixel_aligned_label.dart';

/// The current interaction state of a stopwatch or countdown.
enum OneUiClockPhase {
  /// The clock is ready to start.
  ready,

  /// The timer or stopwatch is currently counting.
  running,

  /// Counting has paused and may resume.
  paused,
}

/// Circular controls for a stopwatch or countdown.
///
/// The caller supplies localized labels and updates [phase] when the clock
/// changes state. Pass a null callback to disable a visible action.
class OneUiClockActions extends StatelessWidget {
  /// Shows a pair of 16sp actions such as Lap and Start.
  const OneUiClockActions.stopwatch({
    super.key,
    required this.primary,
    required String this.secondary,
    this.onPrimary,
    this.onSecondary,
    this.phase = OneUiClockPhase.ready,
  }) : _timer = false;

  /// Shows 17sp actions. Omit [secondary] for a single centered start button.
  const OneUiClockActions.timer({
    super.key,
    required this.primary,
    this.secondary,
    this.onPrimary,
    this.onSecondary,
    this.phase = OneUiClockPhase.ready,
  }) : assert(secondary != null || onSecondary == null),
       _timer = true;

  /// Trailing action label, or the centered action if it is the only one.
  final String primary;

  /// Leading action label, if present.
  final String? secondary;

  /// Called when the primary action is activated.
  final VoidCallback? onPrimary;

  /// Called when the secondary action is activated.
  final VoidCallback? onSecondary;

  /// Controls the fill, text color and spacing of the actions.
  final OneUiClockPhase phase;

  final bool _timer;

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final initial = phase == OneUiClockPhase.ready;
    final running = phase == OneUiClockPhase.running;
    final contrast = MediaQuery.maybeHighContrastOf(context) ?? false;
    // A disabled lap label uses 60% of the same foreground. The opacity
    // below applies to the whole label, including its edges.
    final ink = theme.colorScheme.onSurface;
    final accent = running
        ? (theme.isDark ? const Color(0xFFFF807A) : const Color(0xFFCA3932))
        : theme.isDark
        ? const Color(0xFFA6A7FF)
        : initial && !contrast
        ? const Color(0xFF4F4FFF)
        : const Color(0xFF494AAB);
    final neutralFill = theme.isDark
        ? const Color(0xBE35353E)
        : initial
        ? const Color(0xFFF7F7F9)
        : const Color(0xADFFFFFF);
    final stopFill = theme.isDark
        ? const Color(0x48EF635E)
        : const Color(0x30DA3437);
    final startFill = theme.isDark
        ? const Color(0x665F60CB)
        : secondary == null
        ? const Color(0xFFCBCBF6)
        : const Color(0xFFC8C8F6);
    Widget action(
      double diameter,
      String label,
      Color color,
      Color fill,
      VoidCallback? onTap, {
      bool elevated = false,
    }) => OneUiTappable(
      semanticsLabel: label,
      onTap: onTap,
      shape: const CircleBorder(),
      pressScale: 1,
      pressDuration: const Duration(milliseconds: 100),
      releaseDuration: const Duration(milliseconds: 300),
      pressCurve: Curves.linear,
      releaseCurve: Curves.linear,
      pressedOverlay: theme.isDark ? null : const Color(0x1A000000),
      child: Container(
        width: diameter,
        height: diameter,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: fill,
          boxShadow: [
            if (elevated)
              const BoxShadow(
                blurRadius: 9,
                offset: Offset(0, 4),
                color: Color(0x21000000),
              )
            else
              const BoxShadow(
                blurRadius: 3,
                offset: Offset(0, 1.5),
                color: Color(0x17000000),
              ),
          ],
        ),
        padding: EdgeInsets.all(math.min(10, diameter / 5)),
        alignment: Alignment.center,
        child: ExcludeSemantics(
          child: PixelAlignedLabel.center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Opacity(
                opacity: onTap == null ? .6 : 1,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: OneUiTheme.withDeviceContrast(
                    context,
                    theme.textTheme.labelMedium.copyWith(
                      color: onTap == null ? ink : color,
                      fontSize: _timer ? 17 : 16,
                      fontWeight: FontWeight.w600,
                    ),
                    text: label,
                    opacity: onTap == null
                        ? .7
                        : _timer
                        ? .9
                        : .4,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        // Give up the side insets before making either circle smaller.
        const preferred = 98.0;
        final width = constraints.maxWidth;
        final count = secondary == null ? 1 : 2;
        final gap = count == 1 ? 0.0 : math.min(12.0, width / 10);
        final diameter = math.min(
          math.min(preferred, constraints.maxHeight),
          (width - gap) / count,
        );
        final spare = width - diameter * count - gap;
        final inset = (spare / 2).clamp(0.0, initial ? 29.0 : 36.0);
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          child: Row(
            mainAxisSize: constraints.hasBoundedWidth
                ? MainAxisSize.max
                : MainAxisSize.min,
            mainAxisAlignment: count == 1
                ? MainAxisAlignment.center
                : MainAxisAlignment.spaceBetween,
            children: [
              if (secondary case final label?) ...[
                action(diameter, label, ink, neutralFill, onSecondary),
                SizedBox(width: gap),
              ],
              action(
                diameter,
                primary,
                accent,
                running
                    ? stopFill
                    : initial
                    ? startFill
                    : neutralFill,
                onPrimary,
                elevated: initial && secondary != null,
              ),
            ],
          ),
        );
      },
    );
  }
}
