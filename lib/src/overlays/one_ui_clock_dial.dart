import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';

/// A sixty-mark stopwatch or countdown face with a customizable readout.
///
/// Feed the dial and [child] the same time sample. The dial does not start a
/// timer or interpolate between samples, so a paused or hidden clock can be
/// entirely idle. The readout provides the accessible time and its units.
class OneUiClockDial extends StatelessWidget {
  /// Displays the second hand, a numeric readout and an optional lap hand.
  /// Both hands wrap after one minute and include fractions of a second.
  /// Pass [child] to provide a custom readout.
  const OneUiClockDial.stopwatch({
    super.key,
    required Duration this._elapsed,
    this._lastLap,
    this._child,
    this.diameter = 258,
    this.color,
  }) : assert(diameter > 0 && diameter < double.infinity),
       _remaining = null;

  /// Displays [progress] of the original duration remaining, from 1 to 0.
  /// Ticks disappear clockwise starting at twelve o'clock.
  const OneUiClockDial.timer({
    super.key,
    required double progress,
    required Widget this._child,
    this.diameter = 272,
    this.color,
  }) : assert(progress >= 0 && progress <= 1),
       assert(diameter > 0 && diameter < double.infinity),
       _remaining = progress,
       _elapsed = null,
       _lastLap = null;

  /// Preferred size in logical pixels, subject to parent constraints.
  final double diameter;

  /// Color of the second hand or remaining ticks.
  final Color? color;

  /// Content of the inner disc. Long readouts scale down to fit.
  Widget get child {
    if (_child case final custom?) return custom;
    final elapsed = _elapsed!;
    final time = elapsed.abs();
    String pair(int value) => value.toString().padLeft(2, '0');
    TextSpan group(int value, {String prefix = ''}) {
      final digits = '$prefix${pair(value)}';
      return TextSpan(
        children: [
          TextSpan(text: digits.substring(0, digits.length - 1)),
          TextSpan(
            text: digits[digits.length - 1],
            style: const TextStyle(letterSpacing: 4 / 3),
          ),
        ],
      );
    }

    const separator = TextStyle(letterSpacing: 13 / 6);
    return Text.rich(
      TextSpan(
        children: [
          group(time.inMinutes, prefix: elapsed.isNegative ? '-' : ''),
          const TextSpan(text: ':', style: separator),
          group(time.inSeconds % 60),
          const TextSpan(text: '.', style: separator),
          TextSpan(text: pair(time.inMilliseconds ~/ 10 % 100)),
        ],
      ),
      textDirection: TextDirection.ltr,
    );
  }

  final Duration? _elapsed;
  final Duration? _lastLap;
  final double? _remaining;
  final Widget? _child;

  // Compare the fractional remainder in the original units. Rounding up
  // (31 / 60) * 60 directly would retain an extra tick at that boundary.
  static int _activeTicks(double progress) {
    final full = (progress * 60).floor();
    return progress > full / 60 ? full + 1 : full;
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final accent =
        color ??
        (theme.isDark ? const Color(0xFFA6A7FF) : const Color(0xFF6060E6));
    final elapsed = _elapsed;
    final remaining = _remaining;
    final defaultReadout = _child == null;
    final hands = elapsed == null
        ? null
        : CustomPaint(
            painter: _Hands(
              elapsed: elapsed,
              lap: _lastLap,
              accent: accent,
              ghost: theme.colorScheme.onSurface.withValues(alpha: .22),
              shadow: theme.isDark
                  ? const Color(0x66000000)
                  : const Color(0x40000019),
            ),
          );
    final Widget readout = defaultReadout
        ? Padding(
            padding: EdgeInsets.only(bottom: diameter * .26, left: 2 / 3),
            child: SizedBox(
              width: diameter * .657,
              child: FittedBox(fit: BoxFit.scaleDown, child: child),
            ),
          )
        : child;
    return SizedBox.square(
      dimension: diameter,
      child: Center(
        child: AspectRatio(
          aspectRatio: 1,
          child: Stack(
            alignment: Alignment.center,
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: CustomPaint(
                  painter: _DialFace(
                    dark: theme.isDark,
                    accent: accent,
                    ticksLeft: remaining == null
                        ? null
                        : _activeTicks(remaining),
                  ),
                ),
              ),
              if (hands != null && !defaultReadout) hands,
              Center(
                child: FractionallySizedBox(
                  widthFactor: .68,
                  heightFactor: .46,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: DefaultTextStyle.merge(
                      style: theme.textTheme.title.copyWith(
                        fontSize: elapsed == null
                            ? 38
                            : (defaultReadout ? 32 : 30),
                        fontFamily:
                            defaultReadout &&
                                theme.fontFamily ==
                                    OneUiTypography.defaultFontFamily
                            ? OneUiTypography.fixedNumericFontFamily
                            : null,
                        fontVariations: defaultReadout
                            ? [
                                FontVariation(
                                  'wght',
                                  MediaQuery.boldTextOf(context) ? 700 : 600,
                                ),
                              ]
                            : null,
                        height: 1.1,
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      child: readout,
                    ),
                  ),
                ),
              ),
              if (hands != null && defaultReadout) IgnorePointer(child: hands),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialFace extends CustomPainter {
  const _DialFace({
    required this.dark,
    required this.accent,
    required this.ticksLeft,
  });

  final bool dark;
  final Color accent;
  final int? ticksLeft;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final ink = dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
    final timer = ticksLeft != null;
    final idle = ink.withValues(alpha: dark ? .20 : (timer ? .12 : .104));
    final major = ink.withValues(alpha: dark ? .85 : .865);
    final disc = dark ? const Color(0x33262638) : const Color(0x91FFFFFF);
    final inner = radius * (ticksLeft == null ? .812 : .85);
    final paint = Paint()..color = disc;
    canvas.drawCircle(center, inner, paint);
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = .67
      ..color = const Color(0xFFFFFFFF).withValues(alpha: dark ? .08 : .96);
    canvas.drawCircle(center, inner, paint);
    final remaining = ticksLeft;
    // The large and small stopwatch marks have slightly different origins.
    final majorCenter = timer ? center : center + Offset(radius * .0012, 0);
    final minorCenter = timer
        ? center
        : center + const Offset(-.0034, -.0046) * radius;
    paint.strokeWidth = radius * .017;
    for (var i = 0; i < 60; i++) {
      final isMajor = i % 5 == 0;
      final tickCenter = isMajor ? majorCenter : minorCenter;
      final unit = Offset.fromDirection((i - 15) * math.pi / 30);
      paint.color = remaining == null
          ? (isMajor ? major : idle)
          : (i >= 60 - remaining ? accent : idle);
      final start = timer ? .935 : .937;
      final end = timer ? 1.0 : (isMajor ? .999 : .9985);
      canvas.drawLine(
        tickCenter + unit * (radius * start),
        tickCenter + unit * (radius * end),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DialFace oldDelegate) =>
      dark != oldDelegate.dark ||
      accent != oldDelegate.accent ||
      ticksLeft != oldDelegate.ticksLeft;
}

class _Hands extends CustomPainter {
  const _Hands({
    required this.elapsed,
    required this.lap,
    required this.accent,
    required this.ghost,
    required this.shadow,
  });

  final Duration elapsed;
  final Duration? lap;
  final Color accent;
  final Color ghost;
  final Color shadow;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = radius * .016;
    Offset handVector(Duration sample) {
      const minute = Duration.microsecondsPerMinute;
      final turns = (sample.inMicroseconds % minute) / minute;
      return Offset.fromDirection(2 * math.pi * (turns - .25), radius);
    }

    final vector = handVector(elapsed);
    final pivot = center - vector * .012;
    final tail = center - vector * .093;
    final shoulder = center + vector * .033;
    final tip = center + vector * .968;
    final tailWidth = radius * .024;
    final shadowOffset = Offset(0, radius * .012);
    final shadowLine = Path()
      ..moveTo(shoulder.dx, shoulder.dy)
      ..lineTo(tip.dx, tip.dy);
    final shadowPaint = Paint()
      ..color = shadow
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * .016)
      ..style = PaintingStyle.stroke
      ..strokeWidth = paint.strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(shadowLine.shift(shadowOffset), shadowPaint);
    shadowPaint.strokeWidth = tailWidth;
    canvas.drawLine(tail + shadowOffset, shoulder + shadowOffset, shadowPaint);
    shadowPaint.style = PaintingStyle.fill;
    canvas.drawCircle(pivot + shadowOffset, radius * .039, shadowPaint);

    if (lap case final previous?) {
      final lapVector = handVector(previous);
      paint.color = ghost;
      canvas.drawLine(
        center - lapVector * .09,
        center + lapVector * .965,
        paint,
      );
    }
    paint
      ..color = accent
      ..strokeWidth = tailWidth;
    canvas.drawLine(tail, shoulder, paint);
    paint.strokeWidth = radius * .016;
    canvas.drawLine(shoulder, tip, paint);
    canvas.drawCircle(pivot, radius * .037, paint);
  }

  @override
  bool shouldRepaint(_Hands oldDelegate) =>
      elapsed != oldDelegate.elapsed ||
      lap != oldDelegate.lap ||
      accent != oldDelegate.accent ||
      ghost != oldDelegate.ghost ||
      shadow != oldDelegate.shadow;
}
