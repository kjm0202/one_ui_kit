import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';

/// Three heart-shaped activity tracks, ordered from outside to inside.
///
/// Pass fractions between zero and one. Each ring starts at the upper
/// center and fills clockwise. Changes animate from the current values.
class OneUiActivityRings extends StatelessWidget {
  /// Creates three concentric goal indicators. Pass fractions from zero to
  /// one for steps, active time, and calories.
  const OneUiActivityRings({
    super.key,
    required this.steps,
    required this.activeTime,
    required this.calories,
    this.size = 110,
    this.semanticsLabel,
  }) : assert(steps >= 0 && steps <= 1),
       assert(activeTime >= 0 && activeTime <= 1),
       assert(calories >= 0 && calories <= 1),
       assert(size > 0 && size < double.infinity);

  /// Fraction of the step goal.
  final double steps;

  /// Fraction of the active time goal.
  final double activeTime;

  /// Fraction of the active calorie goal.
  final double calories;

  /// Preferred side length in logical pixels.
  final double size;

  /// Localized summary of all three goals for assistive technology.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final dark = OneUiTheme.of(context).isDark;
    final contrast = MediaQuery.highContrastOf(context);
    String percent(double value) => '${(value * 100).round()}%';
    return Semantics(
      label:
          semanticsLabel ??
          'Steps ${percent(steps)}, active time ${percent(activeTime)}, '
              'active calories ${percent(calories)}',
      child: TweenAnimationBuilder<_Fractions>(
        tween: _ActivityTween((steps, activeTime, calories)),
        duration: OneUiMotion.resolveDuration(context, OneUiMotion.medium),
        curve: OneUiMotion.standard,
        builder: (context, progress, _) => CustomPaint(
          size: Size.square(size),
          painter: _ActivityPainter(progress, dark, contrast),
        ),
      ),
    );
  }
}

typedef _Fractions = (double, double, double);

class _ActivityTween extends Tween<_Fractions> {
  _ActivityTween(_Fractions target) : super(end: target);

  @override
  _Fractions lerp(double t) {
    final a = begin!;
    final b = end!;
    double mix(double x, double y) => x + (y - x) * t;
    return (mix(a.$1, b.$1), mix(a.$2, b.$2), mix(a.$3, b.$3));
  }
}

class _ActivityPainter extends CustomPainter {
  _ActivityPainter(this.progress, this.dark, this.contrast);

  final _Fractions progress;
  final bool dark;
  final bool contrast;

  // The 330 px drawing area on the S25 contains three 20 px strokes.
  // Give each path its own curvature to keep the gaps evenly spaced
  // through both the upper cleft and the rounded point.
  static Path _heart(double width, double start, double top, double bottom) {
    final shoulder = width * .48;
    final turn = width * .3;
    final bend = bottom - turn * .33;
    const side = -28.0;
    return Path()
      ..moveTo(0, start)
      ..cubicTo(shoulder, top, width, top + 23, width, side)
      ..cubicTo(
        width,
        side + width * .39,
        width * .57,
        bottom - width * .3,
        turn,
        bend,
      )
      ..quadraticBezierTo(0, bottom + bottom - bend, -turn, bend)
      ..cubicTo(
        -width * .57,
        bottom - width * .3,
        -width,
        side + width * .39,
        -width,
        side,
      )
      ..cubicTo(-width, top + 23, -shoulder, top, 0, start)
      ..close();
  }

  static final _tracks = [
    _heart(139, -121, -141, 119),
    _heart(114, -95, -116, 95),
    _heart(89, -66, -93, 70),
  ];
  static final _metrics = [
    for (final track in _tracks) track.computeMetrics().first,
  ];

  static const _dim = [Color(0xFF495C2E), Color(0xFF195162), Color(0xFF4A286D)];
  static const _bright = [
    Color(0xFFB5F454),
    Color(0xFF32D3FA),
    Color(0xFFB66CFF),
  ];
  static const _deep = [
    Color(0xFF548900),
    Color(0xFF0078B7),
    Color(0xFF8229BF),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final values = [progress.$1, progress.$2, progress.$3];
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 20
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.shortestSide / 330);
    for (var i = 0; i < _tracks.length; i++) {
      final accent = dark ? _bright[i] : _deep[i];
      paint.color = contrast
          ? (dark ? const Color(0xFF363639) : const Color(0xFFE1E1E4))
          : dark
          ? _dim[i]
          : accent.withValues(alpha: .18);
      canvas.drawPath(_tracks[i], paint);
      if (values[i] <= 0) continue;
      final metric = _metrics[i];
      paint.color = contrast
          ? Color.lerp(
              accent,
              dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000),
              .32,
            )!
          : accent;
      if (values[i] == 1) {
        canvas.drawPath(_tracks[i], paint);
      } else {
        canvas.drawPath(
          metric.extractPath(0, metric.length * values[i]),
          paint,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ActivityPainter oldDelegate) =>
      progress != oldDelegate.progress ||
      dark != oldDelegate.dark ||
      contrast != oldDelegate.contrast;
}
