import 'dart:math' as math;
import 'dart:ui' as ui show Gradient, SemanticsRole;

import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';

/// A progress arc for a known value, or four orbiting dots for an unknown one.
/// Supply [color] to tint the dots with a custom accent.
class OneUiCircularProgressIndicator extends StatefulWidget {
  /// Creates a circular indicator with a ring for known progress and orbiting
  /// dots for indeterminate work.
  const OneUiCircularProgressIndicator({
    super.key,
    this.value,
    this.size = 60,
    double? strokeWidth,
    this.color,
    this.trackColor,
    this.semanticsLabel,
  }) : assert(value == null || (value >= 0 && value <= 1)),
       assert(size > 0 && size < double.infinity),
       assert(strokeWidth == null || (strokeWidth > 0 && strokeWidth <= size)),
       _strokeWidth = strokeWidth;

  /// Fraction complete between zero and one, inclusive. Null displays
  /// orbiting dots.
  final double? value;

  /// Preferred diameter in logical pixels. Parent constraints may reduce it.
  final double size;

  final double? _strokeWidth;

  /// Nominal determinate stroke for the requested [size].
  ///
  /// By default the actual stroke and inset follow the laid-out diameter
  /// and pixel density. Setting a width uses that stroke without extra inset.
  /// The orbiting dots are independent of this value.
  double get strokeWidth => _strokeWidth ?? _RingPreset.nominalWidth(size);

  /// Optional override for the ring fill or orbiting dots.
  final Color? color;

  /// Color of the unfilled ring when progress is determinate.
  final Color? trackColor;

  /// Accessible name for the operation in progress.
  final String? semanticsLabel;

  @override
  State<OneUiCircularProgressIndicator> createState() =>
      _OneUiCircularProgressIndicatorState();
}

class _OneUiCircularProgressIndicatorState
    extends State<OneUiCircularProgressIndicator>
    with SingleTickerProviderStateMixin {
  static const _period = Duration(milliseconds: 2000);
  final _phase = ValueNotifier(0.0);
  late final Ticker _ticker = createTicker(_tick);

  void _tick(Duration elapsed) {
    final period = _period.inMicroseconds;
    _phase.value = (elapsed.inMicroseconds % period) / period;
  }

  void _sync() {
    if (widget.value == null && !OneUiMotion.reduceMotionOf(context)) {
      if (!_ticker.isActive) _ticker.start();
    } else {
      _ticker.stop();
      _phase.value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(OneUiCircularProgressIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = OneUiTheme.of(context).colorScheme;
    return _progressSemantics(
      label: widget.semanticsLabel,
      value: widget.value,
      child: SizedBox.square(
        dimension: widget.size,
        child: CustomPaint(
          painter: widget.value == null
              ? _OrbitPainter(
                  animation: _phase,
                  accent:
                      widget.color ??
                      (colors.primary == OneUiColors.primary
                          ? null
                          : colors.primary),
                )
              : _CircularPainter(
                  value: widget.value!,
                  strokeOverride: widget._strokeWidth,
                  density: MediaQuery.maybeDevicePixelRatioOf(context) ?? 1,
                  color: widget.color ?? colors.primary,
                  trackColor:
                      widget.trackColor ??
                      (colors.brightness == Brightness.dark
                          ? const Color(0x26FCFCFF)
                          : const Color(0x1A17171A)),
                ),
        ),
      ),
    );
  }
}

// Keep adjacent indicators separate, including when both stop reporting
// percentages and switch to their indeterminate animations.
Widget _progressSemantics({
  required String? label,
  required double? value,
  required Widget child,
}) => Semantics(
  container: true,
  label: label,
  role: value == null
      ? ui.SemanticsRole.loadingSpinner
      : ui.SemanticsRole.progressBar,
  minValue: value == null ? null : '0',
  maxValue: value == null ? null : '100',
  value: value == null ? null : '${(value * 100).round()}%',
  child: child,
);

/// Four dots turn twice in two seconds and briefly settle before repeating.
class _OrbitPainter extends CustomPainter {
  _OrbitPainter({required this.animation, required this.accent})
    : super(repaint: animation);
  final ValueNotifier<double> animation;
  final Color? accent;

  static const _gather = Interval(
    0,
    633 / 2000,
    curve: Cubic(.497, 0, .833, .571),
  );
  static const _settle = Interval(
    633 / 2000,
    1099 / 2000,
    curve: Cubic(.344, .830, .605, 1),
  );
  static const _spread = Interval(
    1099 / 2000,
    1799 / 2000,
    curve: Cubic(.117, .126, .312, 1),
  );
  static const _rotation = Cubic(.54, 0, .38, 1);
  static const _grow = Interval(
    633 / 2000,
    1099 / 2000,
    curve: Cubic(.551, .039, .742, 1),
  );
  static const _shrink = Interval(
    1099 / 2000,
    1799 / 2000,
    curve: Cubic(.096, .075, .025, .965),
  );

  // Gradients are defined on unit circles. Rotate the canvas so their axes
  // turn with the dots without allocating four new shaders on every tick.
  static final _shaders = [
    ui.Gradient.linear(
      const Offset(.236, -.972),
      const Offset(-.236, .972),
      const [Color(0x9c387cfc), Color(0xc83a92db), Color(0xe03cb3ac)],
      const [0, .646, 1],
    ),
    ui.Gradient.linear(
      const Offset(.176, .984),
      const Offset(-.176, -.984),
      const [Color(0xe63a9ad0), Color(0xe6387aff), Color(0xd4387ff8)],
      const [0, .624, 1],
    ),
    ui.Gradient.linear(
      const Offset(.952, .307),
      const Offset(-.952, -.307),
      const [Color(0x993cb8a4), Color(0x993ca7be), Color(0x9938a0c7)],
      const [0, .66, 1],
    ),
    ui.Gradient.linear(
      const Offset(.896, -.445),
      const Offset(-.896, .445),
      const [Color(0xe63dc78f), Color(0xe63dcc87), Color(0xe63dcd87)],
      const [0, .813, 1],
    ),
  ];
  static const _directions = [
    Offset(1, 0),
    Offset(-1, 0),
    Offset(0, -1),
    Offset(0, 1),
  ];
  static const _depth = [.47, .57, .275, .275];
  static const _fade = [
    Interval(.3175, .5, curve: Cubic(.36, .55, .78, 1)),
    Interval(.3175, .5, curve: Cubic(.056, .056, .69, .96)),
    Interval(.3175, .5, curve: Cubic(.445, .792, .696, .937)),
  ];
  static const _recover = [
    Interval(.55, .9, curve: Cubic(.477, 1, .657, .976)),
    Interval(.55, .9, curve: Cubic(.593, 1, .667, .934)),
    Interval(.55, .9, curve: Cubic(.416, .585, .329, .955)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final phase = animation.value;
    final orbit =
        size.shortestSide *
        (.35 -
            .32 * _gather.transform(phase) +
            .01 * _settle.transform(phase) +
            .31 * _spread.transform(phase));
    final growth = _grow.transform(phase) - _shrink.transform(phase);
    final radius = size.shortestSide * (1 + growth) / 9;
    final paint = Paint();
    final tint = accent;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(_rotation.transform(phase) * 4 * math.pi);
    if (tint != null) {
      for (var i = 0; i < 4; i++) {
        paint.color = tint.withValues(
          alpha: tint.a * (i + 2) / 5 * (1 - .39 * growth),
        );
        canvas.drawCircle(_directions[i] * orbit, radius, paint);
      }
    } else {
      canvas.scale(radius);
      // The pale cyan dot sits behind the blues during the overlap.
      for (final i in const [2, 1, 0, 3]) {
        final curve = i == 3 ? 2 : i;
        final dim =
            _fade[curve].transform(phase) - _recover[curve].transform(phase);
        paint
          ..shader = _shaders[i]
          ..color = OneUiColors.white.withValues(alpha: 1 - _depth[i] * dim);
        final offset = _directions[i] * (orbit / radius);
        canvas.save();
        canvas.translate(offset.dx, offset.dy);
        canvas.drawCircle(Offset.zero, 1, paint);
        canvas.restore();
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OrbitPainter oldDelegate) =>
      oldDelegate.animation != animation || oldDelegate.accent != accent;
}

// Preserve the compiled dimension precision at pixel rounding boundaries.
// For example, the 16 dp ring's stroke is just under 2.3 dp.
enum _RingPreset {
  smallTitle(16, 2.2999878, .70000005),
  small(24, 3.5, 1),
  large(60, 8.799988, 2.5),
  extraLarge(75, 10.899994, 3.0999756);

  const _RingPreset(this.diameter, this.stroke, this.inset);

  final double diameter;
  final double stroke;
  final double inset;

  static double nominalWidth(double side) {
    for (final preset in values) {
      if (preset.diameter == side) return (preset.stroke * 10).round() / 10;
    }
    return side * (small.stroke / small.diameter);
  }

  // SeslProgressBar rounds width, truncates padding and scales all other
  // diameters using the 24 dp preset after converting it to whole pixels.
  static ({double stroke, double inset}) resolve(double side, double density) {
    int pixels(double dp) => math.max(1, (dp * density).round());
    final diameter = pixels(side);
    for (final preset in values) {
      if (diameter == pixels(preset.diameter)) {
        return (
          stroke: pixels(preset.stroke) / density,
          inset: (preset.inset * density).floor() / density,
        );
      }
    }
    final base = pixels(small.diameter);
    final stroke = pixels(small.stroke) * diameter ~/ base;
    final inset = (small.inset * density).floor() * diameter ~/ base;
    return (stroke: math.max(1, stroke) / density, inset: inset / density);
  }
}

class _CircularPainter extends CustomPainter {
  const _CircularPainter({
    required this.value,
    required this.strokeOverride,
    required this.density,
    required this.color,
    required this.trackColor,
  });
  final double value;
  final double? strokeOverride;
  final double density;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final side = size.shortestSide;
    final metrics = strokeOverride == null
        ? _RingPreset.resolve(side, density)
        : (stroke: strokeOverride!, inset: 0.0);
    final outer = side / 2 - metrics.inset;
    if (outer <= 0) return;
    // A tight parent can give even a custom stroke less room than requested.
    final strokeWidth = math.min(metrics.stroke, outer);
    final radius = outer - strokeWidth / 2;
    final center = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..color = trackColor;
    canvas.drawCircle(center, radius, paint);
    paint.color = color;
    const turn = 2 * math.pi;
    final amount = value;
    if (amount <= 0) return;
    if (amount >= 1) {
      canvas.drawCircle(center, radius, paint);
    } else {
      canvas.drawArc(rect, -math.pi / 2, turn * amount, false, paint);
    }
  }

  @override
  bool shouldRepaint(_CircularPainter oldDelegate) =>
      value != oldDelegate.value ||
      strokeOverride != oldDelegate.strokeOverride ||
      (strokeOverride == null && density != oldDelegate.density) ||
      color != oldDelegate.color ||
      trackColor != oldDelegate.trackColor;
}

/// A rounded linear progress indicator. An unknown value shows a train of
/// four staggered segments. Determinate changes ease out in 80 ms.
class OneUiLinearProgressIndicator extends StatefulWidget {
  /// Creates a horizontal progress indicator that can switch between a
  /// fraction and an indeterminate animation within the same slot.
  const OneUiLinearProgressIndicator({
    super.key,
    this.value,
    double? minHeight,
    this.color,
    this.trackColor,
    this.borderRadius = OneUiRadius.pillBorder,
    this.semanticsLabel,
  }) : assert(value == null || (value >= 0 && value <= 1)),
       assert(
         minHeight == null || minHeight > 0 && minHeight < double.infinity,
       ),
       minHeight = minHeight ?? 5,
       _trackHeight = minHeight ?? 5;

  /// Fraction complete between zero and one, inclusive. Null displays
  /// indeterminate progress.
  final double? value;

  /// The default 5dp slot keeps the surrounding layout stable during a mode
  /// change. Supplying a height sets both the track and the slot.
  final double minHeight;
  final double _trackHeight;

  /// Optional tint for the fill or moving progress marks.
  final Color? color;

  /// Optional tint for the track behind the indicator.
  final Color? trackColor;

  /// Shape of the track and its painted progress.
  final BorderRadiusGeometry borderRadius;

  /// Accessible name for the operation in progress.
  final String? semanticsLabel;

  @override
  State<OneUiLinearProgressIndicator> createState() =>
      _OneUiLinearProgressIndicatorState();
}

class _OneUiLinearProgressIndicatorState
    extends State<OneUiLinearProgressIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    value: widget.value ?? 0,
  );
  bool _reduced = false;

  void _sync({bool animate = false}) {
    final value = widget.value;
    if (_reduced) {
      _controller.value = value ?? .35;
    } else if (value == null) {
      _controller.value = 0;
      _controller.repeat(period: const Duration(milliseconds: 2000));
    } else if (animate) {
      _controller.animateTo(
        value,
        duration: const Duration(milliseconds: 80),
        curve: Curves.decelerate,
      );
    } else {
      _controller.value = value;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = OneUiMotion.reduceMotionOf(context);
    if (reduced != _reduced ||
        (widget.value == null && !_controller.isAnimating)) {
      _reduced = reduced;
      _sync();
    }
  }

  @override
  void didUpdateWidget(OneUiLinearProgressIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      _sync(animate: oldWidget.value != null);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = OneUiTheme.of(context).colorScheme;
    final direction = Directionality.of(context);
    final indeterminate = widget.value == null;
    final track = colors.brightness == Brightness.dark
        ? const Color(0x26FCFCFF)
        : const Color(0x1A17171A);
    return _progressSemantics(
      label: widget.semanticsLabel,
      value: widget.value,
      child: LayoutBuilder(
        builder: (context, constraints) => SizedBox(
          width: constraints.hasBoundedWidth ? constraints.maxWidth : 160,
          height: widget.minHeight,
          child: CustomPaint(
            painter: _LinearPainter(
              animation: _controller,
              indeterminate: indeterminate,
              trackHeight: widget._trackHeight,
              radius: widget.borderRadius.resolve(direction),
              color: widget.color ?? colors.primary,
              trackColor: widget.trackColor ?? track,
              rtl: direction == TextDirection.rtl,
            ),
          ),
        ),
      ),
    );
  }
}

class _LinearPainter extends CustomPainter {
  _LinearPainter({
    required this.animation,
    required this.indeterminate,
    required this.trackHeight,
    required this.radius,
    required this.color,
    required this.trackColor,
    required this.rtl,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final bool indeterminate;
  final double trackHeight;
  final BorderRadius radius;
  final Color color;
  final Color trackColor;
  final bool rtl;

  // Each dash has an independently eased front and tail. On the S25 the
  // first three stretch then shorten, and the last is a small trailing dot.
  static const _heads = [
    Interval(0, .410, curve: Cubic(.397, 0, .261, .648)),
    Interval(.182, .605, curve: Cubic(.374, 0, .236, .805)),
    Interval(.280, .762, curve: Cubic(.317, .094, .175, .868)),
    Interval(.359, .845, curve: Cubic(.328, .066, .174, .865)),
  ];
  static const _tails = [
    Interval(.2032, .6105, curve: Cubic(.278, .374, .318, .930)),
    Interval(.313, .728, curve: Cubic(.236, .457, .298, .922)),
    Interval(.365, .828, curve: Cubic(.144, .337, .228, .942)),
    Interval(.381, .901, curve: Cubic(.266, .137, .148, .925)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final height = math.min(trackHeight, size.height);
    final top = (size.height - height) / 2;
    final track = radius.toRRect(Rect.fromLTWH(0, top, size.width, height));
    final paint = Paint()..color = trackColor;
    canvas.drawRRect(track, paint);
    final t = animation.value;
    if (!indeterminate && t == 0) return;
    paint.color = color;
    canvas.save();
    canvas.clipRRect(track);
    if (rtl) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    void segment(double start, double end) {
      if (end <= start) return;
      final bounds = Rect.fromLTRB(
        start * size.width,
        top,
        end * size.width,
        top + height,
      );
      canvas.drawRRect(radius.toRRect(bounds), paint);
    }

    if (!indeterminate) {
      segment(0, t);
    } else {
      for (var i = 0; i < _heads.length; i++) {
        segment(_tails[i].transform(t), _heads[i].transform(t));
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LinearPainter oldDelegate) =>
      animation != oldDelegate.animation ||
      indeterminate != oldDelegate.indeterminate ||
      trackHeight != oldDelegate.trackHeight ||
      radius != oldDelegate.radius ||
      color != oldDelegate.color ||
      trackColor != oldDelegate.trackColor ||
      rtl != oldDelegate.rtl;
}
