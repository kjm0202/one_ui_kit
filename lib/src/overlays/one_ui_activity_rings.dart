import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../icons/one_ui_icon_data.dart' show parseOneUiSvgPath;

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
    // DailyActivityTileView4x2.c / 2x2.b use .0001 of the 300-frame
    // composition for positive goals up to 1%. One cycle spans 100 frames.
    double target(double value) => value > 0 && value <= .01 ? .0003 : value;

    return Semantics(
      label:
          semanticsLabel ??
          'Steps ${percent(steps)}, active time ${percent(activeTime)}, '
              'active calories ${percent(calories)}',
      child: TweenAnimationBuilder<_Fractions>(
        tween: _ActivityTween((
          target(steps),
          target(activeTime),
          target(calories),
        )),
        duration: OneUiMotion.resolveDuration(
          context,
          const Duration(milliseconds: 1083),
        ),
        curve: const _GoalCurve(),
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

// DailyActivityTileView2x2 / 4x2 delay the ring animators by 83ms.
// ValueAnimator's default AccelerateDecelerateInterpolator is a cosine.
class _GoalCurve extends Curve {
  const _GoalCurve();
  @override
  double transformInternal(double t) =>
      t <= 83 / 1083 ? 0 : (1 - math.cos(math.pi * (t * 1083 - 83) / 1000)) / 2;
}

typedef _Palette = ({Color track, Color base, Color highlight});

// The stroke and animated shadow share each cubic. The two controls
// correspond to this keyframe's outgoing and next keyframe's incoming
// tangent, already added to their respective anchors.
class _Knot {
  const _Knot(
    this.frame,
    this.point, [
    this.first,
    this.second,
    this.shadowDx = 0,
  ]);
  final double frame;
  final Offset point;
  final Offset? first;
  final Offset? second;
  final double shadowDx;

  void append(Path path, Offset next, {bool shadow = false}) {
    if (first case final a?) {
      final b = second!;
      path.cubicTo(
        a.dx + (shadow ? shadowDx : 0),
        a.dy,
        b.dx,
        b.dy,
        next.dx,
        next.dy,
      );
    } else {
      path.lineTo(next.dx, next.dy);
    }
  }
}

class _Ring {
  _Ring({
    required String outline,
    required this.centerline,
    required this.light,
    required this.dark,
    required this.opacity,
    required this.maskScale,
    required this.shadowOffset,
  }) : background = parseOneUiSvgPath(outline) {
    final start = centerline.first.point;
    path.moveTo(start.dx, start.dy);
    for (final (i, knot) in centerline.indexed) {
      final next = centerline[(i + 1) % centerline.length].point;
      knot.append(path, next);
      final section = Path()..moveTo(knot.point.dx, knot.point.dy);
      knot.append(section, next, shadow: true);
      _sections.add(section.computeMetrics().first);
    }
    path.close();
  }

  final List<_Knot> centerline;
  final Path background;
  final Path path = Path();
  late final ui.PathMetric metric = path.computeMetrics().first;
  final _sections = <ui.PathMetric>[];
  final _Palette light;
  final _Palette dark;
  final double opacity;
  final double maskScale;
  final Offset shadowOffset;

  // Layer 7 ks.p uses linear timing (both easing controls have x == y).
  // Lottie samples distance within each segment, not across the full path.
  Offset shadowCenter(double frame) {
    if (frame >= 100) return centerline.first.point + shadowOffset;
    final index = centerline.lastIndexWhere((knot) => knot.frame <= frame);
    final from = centerline[index];
    final until = index + 1 < centerline.length
        ? centerline[index + 1].frame
        : 100.0;
    final section = _sections[index];
    final fraction = (frame - from.frame) / (until - from.frame);
    final tangent = section.getTangentForOffset(section.length * fraction);
    return (tangent?.position ?? from.point) + shadowOffset;
  }
}

// Health da_atype_{light,dark}_{3,2,1}. The unfilled shape has its own
// contours. Cubic controls are absolute, relative to the 310 × 280 center.
// The 344 × 344 precomposition's anchor (172,172) is placed at (155,134.776).
final _rings = [
  // Step
  _Ring(
    light: (
      track: const Color(0xFF57C900),
      base: const Color(0xFF57C900),
      highlight: const Color(0xFF80C500),
    ),
    dark: (
      track: const Color(0xFFB1FF51),
      base: const Color(0xFFA5FF36),
      highlight: const Color(0xFFCEFF72),
    ),
    opacity: 0.3,
    maskScale: 0.48,
    shadowOffset: const Offset(-0.001, -0.66),
    centerline: const [
      _Knot(0, Offset(-0.058, -122.046)),
      _Knot(
        0.418,
        Offset(3.333, -123.263),
        Offset(14.492, -127.267),
        Offset(26.442, -129.384),
      ),
      _Knot(
        4.521,
        Offset(37.892, -129.384),
        Offset(77.03, -129.384),
        Offset(115.388, -105.358),
      ),
      _Knot(18.289, Offset(133.341, -69.598)),
      _Knot(
        18.443,
        Offset(133.929, -68.423),
        Offset(152.076, -31.102),
        Offset(147.21, 9.844),
      ),
      _Knot(32.355, Offset(120.573, 43.922)),
      // Shadow to.x = -21.500, stroke outgoing x = -21.501.
      _Knot(
        32.486,
        Offset(119.876, 44.801),
        Offset(98.375, 71.022),
        Offset(71.918, 95.106),
        .001,
      ),
      _Knot(
        44.898,
        Offset(41.239, 116.382),
        Offset(29.107, 124.805),
        Offset(14.857, 129.256),
      ),
      _Knot(50, Offset(0.024, 129.256)),
      _Knot(
        50.008,
        Offset(-0.045, 129.256),
        Offset(-14.844, 129.256),
        Offset(-29.094, 124.793),
      ),
      _Knot(
        55.109,
        Offset(-41.255, 116.351),
        Offset(-71.837, 95.142),
        Offset(-98.207, 71.163),
      ),
      _Knot(
        67.475,
        Offset(-119.643, 45.072),
        Offset(-119.831, 44.831),
        Offset(-120.03, 44.598),
      ),
      _Knot(67.582, Offset(-120.238, 44.375)),
      _Knot(
        67.633,
        Offset(-120.517, 44.04),
        Offset(-147.2, 9.835),
        Offset(-152.088, -31.163),
      ),
      _Knot(
        81.566,
        Offset(-133.926, -68.469),
        Offset(-116.232, -104.907),
        Offset(-77.676, -129.384),
      ),
      _Knot(
        95.48,
        Offset(-37.981, -129.384),
        Offset(-26.443, -129.384),
        Offset(-14.501, -127.271),
      ),
      _Knot(99.58, Offset(-3.446, -123.272)),
    ],
    outline:
        'M-46.94,124.565'
        'C-33.114,134.164 -16.88,139.256 -0.027,139.256'
        'L0.042,139.256'
        'C16.895,139.256 33.129,134.199 46.955,124.6'
        'C78.357,102.822 105.459,78.189 127.678,51.078'
        'L128.469,50.08'
        'C157.566,12.855 162.829,-31.939 142.915,-72.846'
        'L142.296,-74.085'
        'C122.691,-113.134 80.731,-139.384 37.91,-139.384'
        'C25.253,-139.384 12.148,-137.044 -0.027,-132.675'
        'C-12.202,-137.079 -25.307,-139.384 -37.964,-139.384'
        'C-81.369,-139.384 -123.571,-112.652 -142.9,-72.846'
        'C-162.814,-31.939 -157.551,12.889 -128.282,50.321'
        'L-127.766,50.94'
        'C-127.732,51.009 -127.663,51.078 -127.594,51.147'
        'C-127.525,51.181 -127.491,51.25 -127.491,51.25'
        'C-105.444,78.12 -78.342,102.787 -46.94,124.565Z'
        'M-111.842,37.901'
        'C-111.876,37.867 -111.945,37.798 -111.945,37.798'
        'L-111.98,37.798'
        'L-112.323,37.385'
        'C-136.399,6.593 -140.836,-30.288 -124.499,-63.867'
        'C-108.506,-96.689 -73.767,-118.776 -38.032,-118.776'
        'C-27.37,-118.776 -16.329,-116.746 -6.08,-112.927'
        'L-3.707,-112.033'
        'C-1.368,-111.173 1.177,-111.173 3.516,-112.033'
        'L5.889,-112.927'
        'C16.138,-116.746 27.213,-118.776 37.875,-118.776'
        'C73.129,-118.776 107.695,-97.102 123.826,-64.968'
        'L124.376,-63.832'
        'C140.713,-30.288 136.277,6.593 112.442,37.11'
        'C112.098,37.523 111.72,38.004 111.582,38.176'
        'C90.705,63.566 65.012,86.927 35.158,107.604'
        'C24.805,114.794 12.596,118.613 -0.027,118.613'
        'C-12.65,118.613 -24.825,114.794 -35.212,107.604'
        'C-65.066,86.927 -90.793,63.567 -111.842,37.901Z',
  ),
  // Time
  _Ring(
    light: (
      track: const Color(0xFF08B5FC),
      base: const Color(0xFF06B4FF),
      highlight: const Color(0xFF1EC1E5),
    ),
    dark: (
      track: const Color(0xFF10DBFF),
      base: const Color(0xFF10DBFF),
      highlight: const Color(0xFF7EECFF),
    ),
    opacity: 0.3,
    maskScale: 0.48,
    shadowOffset: const Offset(-0.001, -0.16),
    centerline: const [
      _Knot(0, Offset(0.009, -94.317)),
      _Knot(
        0.682,
        Offset(4.309, -96.375),
        Offset(7.844, -98.066),
        Offset(20.662, -103.584),
      ),
      _Knot(
        5.527,
        Offset(37.146, -103.584),
        Offset(67.537, -103.584),
        Offset(97.118, -84.823),
      ),
      _Knot(
        18.645,
        Offset(110.755, -56.9),
        Offset(124.573, -28.588),
        Offset(120.781, 2.615),
      ),
      _Knot(31.689, Offset(100.355, 28.734)),
      _Knot(31.775, Offset(99.97, 29.19)),
      _Knot(
        31.83,
        Offset(99.736, 29.487),
        Offset(80.162, 53.292),
        Offset(55.848, 75.303),
      ),
      _Knot(
        45.818,
        Offset(27.471, 94.907),
        Offset(19.369, 100.499),
        Offset(9.867, 103.456),
      ),
      _Knot(49.998, Offset(-0.006, 103.456)),
      _Knot(
        50.004,
        Offset(-0.04, 103.456),
        Offset(-9.89, 103.456),
        Offset(-19.382, 100.499),
      ),
      _Knot(
        54.18,
        Offset(-27.488, 94.904),
        Offset(-55.767, 75.356),
        Offset(-80.063, 53.369),
      ),
      _Knot(
        68.154,
        Offset(-99.695, 29.558),
        Offset(-99.85, 29.361),
        Offset(-100.009, 29.173),
      ),
      _Knot(68.26, Offset(-100.168, 28.994)),
      _Knot(
        68.27,
        Offset(-100.212, 28.938),
        Offset(-120.742, 2.774),
        Offset(-124.609, -28.539),
      ),
      _Knot(
        81.352,
        Offset(-110.765, -56.902),
        Offset(-97.129, -84.823),
        Offset(-67.549, -103.584),
      ),
      _Knot(
        94.469,
        Offset(-37.158, -103.584),
        Offset(-20.773, -103.584),
        Offset(-7.863, -98.057),
      ),
      _Knot(99.316, Offset(-4.297, -96.363)),
    ],
    outline:
        'M-33.164,103.134'
        'C-23.394,109.877 -11.939,113.456 -0.037,113.456'
        'L-0.002,113.456'
        'C11.935,113.456 23.389,109.877 33.159,103.134'
        'C62.193,83.076 87.236,60.438 107.463,35.838'
        'C107.497,35.804 107.739,35.494 107.739,35.494'
        'L108.117,35.047'
        'C131.096,5.768 135.327,-29.36 119.744,-61.288'
        'C104.47,-92.562 71.275,-113.584 37.15,-113.584'
        'C18.987,-113.584 4.745,-107.667 -0.002,-105.396'
        'C-4.784,-107.667 -18.991,-113.584 -37.154,-113.584'
        'C-71.279,-113.584 -104.475,-92.562 -119.749,-61.288'
        'C-135.332,-29.36 -131.1,5.768 -108.018,35.184'
        'L-107.743,35.528'
        'C-107.709,35.528 -107.502,35.803 -107.502,35.803'
        'C-87.24,60.403 -62.232,83.041 -33.164,103.134Z'
        'M-101.345,-52.24'
        'C-89.443,-76.599 -63.677,-92.906 -37.223,-92.906'
        'C-20.849,-92.906 -8.155,-86.335 -8.155,-86.335'
        'L-4.956,-84.615'
        'C-1.894,-82.964 1.821,-82.964 4.883,-84.615'
        'L8.047,-86.335'
        'C8.15,-86.404 20.81,-92.941 37.15,-92.941'
        'C63.604,-92.941 89.369,-76.599 101.271,-52.24'
        'C113.242,-27.709 109.871,-0.529 91.983,22.213'
        'L91.605,22.661'
        'C72.513,45.816 48.915,67.181 21.395,86.138'
        'C15.065,90.507 7.635,92.813 -0.071,92.813'
        'C-7.777,92.813 -15.172,90.507 -21.502,86.138'
        'C-49.022,67.181 -72.62,45.815 -91.506,22.901'
        'L-91.988,22.317'
        'C-109.945,-0.528 -113.351,-27.709 -101.345,-52.24Z',
  ),
  // Cal
  _Ring(
    light: (
      track: const Color(0xFFB960FF),
      base: const Color(0xFF9731FF),
      highlight: const Color(0xFFBC63FF),
    ),
    dark: (
      track: const Color(0xFFA048FD),
      base: const Color(0xFFA048FD),
      highlight: const Color(0xFFCD8BFF),
    ),
    opacity: 0.35,
    maskScale: 0.3,
    shadowOffset: const Offset(0.501, -0.41),
    centerline: const [
      _Knot(0, Offset(0.044, -64.496)),
      _Knot(
        1.244,
        Offset(5.634, -68.252),
        Offset(14.898, -74.477),
        Offset(25.424, -77.767),
      ),
      _Knot(
        7.23,
        Offset(36.074, -77.767),
        Offset(57.302, -77.767),
        Offset(78.012, -64.654),
      ),
      _Knot(
        19.098,
        Offset(87.61, -45.136),
        Offset(97.196, -25.645),
        Offset(94.363, -3.965),
      ),
      _Knot(30.842, Offset(79.839, 14.344)),
      _Knot(
        30.926,
        Offset(79.558, 14.698),
        Offset(61.79, 36.04),
        Offset(39.787, 55.755),
      ),
      _Knot(
        47.221,
        Offset(14.155, 73.297),
        Offset(10.014, 76.14),
        Offset(5.142, 77.639),
      ),
      _Knot(49.99, Offset(0.057, 77.639)),
      _Knot(
        50.236,
        Offset(-1.271, 77.639),
        Offset(-5.854, 77.399),
        Offset(-10.248, 75.919),
      ),
      _Knot(
        52.764,
        Offset(-14.052, 73.324),
        Offset(-39.581, 55.841),
        Offset(-61.5, 36.238),
      ),
      _Knot(68.979, Offset(-79.192, 15.062)),
      _Knot(
        69.145,
        Offset(-79.749, 14.357),
        Offset(-94.459, -4.254),
        Offset(-97.211, -25.382),
      ),
      _Knot(
        80.904,
        Offset(-87.496, -45.135),
        Offset(-77.899, -64.653),
        Offset(-57.187, -77.767),
      ),
      _Knot(
        92.77,
        Offset(-35.959, -77.767),
        Offset(-25.266, -77.767),
        Offset(-14.746, -74.48),
      ),
      _Knot(98.754, Offset(-5.538, -68.264)),
    ],
    outline:
        'M-19.746,81.567'
        'C-13.898,85.557 -7.086,87.656 0,87.656'
        'L0,87.622'
        'C7.086,87.622 13.932,85.523 19.746,81.533'
        'C46.234,63.404 68.972,43.005 87.376,20.851'
        'C87.41,20.782 87.583,20.611 87.617,20.542'
        'C104.645,-0.924 107.878,-26.484 96.526,-49.566'
        'C85.277,-72.442 60.957,-87.784 36.017,-87.784'
        'C23.323,-87.784 10.905,-83.897 0,-76.57'
        'C-10.905,-83.932 -23.323,-87.784 -36.017,-87.784'
        'C-60.957,-87.784 -85.277,-72.442 -96.526,-49.566'
        'C-107.878,-26.484 -104.645,-0.958 -87.651,20.542'
        'C-87.617,20.611 -87.376,20.885 -87.342,20.954'
        'C-69.007,43.004 -46.268,63.404 -19.746,81.567Z'
        'M-78.019,-40.415'
        'C-70.141,-56.411 -53.355,-67.11 -36.086,-67.11'
        'C-26.901,-67.11 -17.888,-64.048 -10.01,-58.303'
        'L-6.158,-55.482'
        'C-2.512,-52.833 2.408,-52.833 6.02,-55.482'
        'L9.873,-58.303'
        'C17.785,-64.048 26.797,-67.11 35.982,-67.11'
        'C53.251,-67.11 70.142,-56.377 77.985,-40.415'
        'C85.794,-24.522 83.454,-7.391 71.483,7.745'
        'C54.283,28.419 32.956,47.546 8.05,64.608'
        'C3.303,67.876 -3.371,67.876 -8.118,64.608'
        'C-33.024,47.511 -54.352,28.419 -71.483,7.779'
        'C-83.489,-7.426 -85.828,-24.557 -78.019,-40.415Z',
  ),
];

// The eight alpha ramps in gradient_map_json are shared across all six
// assets. Record their composition once, then rotate the mask around the
// 768 × 768 gradient map's anchor on each active stroke.
final _highlightMask = _recordHighlightMask();

ui.Picture _recordHighlightMask() {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  const bounds = Rect.fromLTRB(-384, -384, 384, 384);
  void ramp(
    Offset start,
    Offset end,
    List<double> stops,
    List<double> alpha, [
    double opacity = 1,
  ]) {
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = ui.Gradient.linear(start, end, [
          for (final a in alpha)
            const Color(0xFFFFFFFF).withValues(alpha: a * opacity),
        ], stops),
    );
  }

  canvas.save();
  canvas.translate(0, 35);
  canvas.scale(1, 1.3);
  ramp(
    const Offset(-1, -87),
    const Offset(-0.5, 117.5),
    const [0, 0.27, 0.637, 0.785, 1],
    const [1, 0.65, 0.3, 0.15, 0],
  );
  canvas.restore();
  ramp(
    const Offset(6, -385),
    const Offset(1, 3),
    const [0, 0.208, 0.493, 0.699, 1],
    const [1, 0.65, 0.3, 0.15, 0],
  );
  ramp(
    const Offset(-380, -379),
    const Offset(1, 3),
    const [0, 0.24, 0.568, 0.731, 1],
    const [1, 0.65, 0.3, 0.15, 0],
  );
  ramp(
    const Offset(-380, 1),
    const Offset(1, 3),
    const [0, 0.151, 0.357, 0.584, 1],
    const [1, 0.785, 0.57, 0.285, 0],
  );
  ramp(
    const Offset(-56, 443),
    const Offset(-3, -3),
    const [0, 0.202, 0.477, 0.637, 1],
    const [1, 0.605, 0.21, 0.105, 0],
  );
  ramp(
    const Offset(-408, 653),
    const Offset(-3, -3),
    const [0, 0.177, 0.417, 0.709, 1],
    const [1, 0.6, 0.2, 0.1, 0],
  );
  ramp(
    const Offset(92, 665),
    const Offset(-3, -3),
    const [0, 0.177, 0.417, 0.709, 1],
    const [1, 0.6, 0.2, 0.1, 0],
  );
  ramp(
    const Offset(478, 183),
    const Offset(-3, -3),
    const [0, 0.3, 1],
    const [1, 0.5, 0],
    .57,
  );

  return recorder.endRecording();
}

class _ActivityPainter extends CustomPainter {
  _ActivityPainter(this.progress, this.dark, this.contrast);

  final _Fractions progress;
  final bool dark;
  final bool contrast;

  // One shared local shader, moved to the animated layer 7 center.
  static final _shadowPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 20
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..shader = ui.Gradient.radial(
      Offset.zero,
      398 * .07,
      const [Color(0x99000000), Color(0x4D000000), Color(0x00000000)],
      const [.2, .538, 1],
    );
  static const _bounds = Rect.fromLTRB(-155, -140, 155, 140);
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
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 20
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    // DailyActivityTileElementGenerator scales a centered FIT_CENTER view.
    canvas.scale(size.shortestSide * .9009009 / 310);
    for (var i = 0; i < _rings.length; i++) {
      final ring = _rings[i];
      final palette = dark ? ring.dark : ring.light;
      canvas.drawPath(
        ring.background,
        Paint()
          ..color = contrast
              ? (dark ? const Color(0xFF363639) : const Color(0xFFE1E1E4))
              : palette.track.withValues(alpha: ring.opacity),
      );
      final fraction = values[i];
      if (fraction <= 0) continue;
      // Tile progress divides by three. The first 100 frames of 300 represent
      // one goal, with a tiny nonzero end on frame 1 (Trim Paths).
      final frame = fraction * 100;
      final end = frame <= 1
          ? frame * .00001
          : .00001 + (frame - 1) * .99999 / 99;
      final length = ring.metric.length;
      final segment = fraction == 1
          ? ring.path
          : ring.metric.extractPath(0, end * length);
      stroke.color = contrast
          ? Color.lerp(
              dark ? _bright[i] : _deep[i],
              dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000),
              .32,
            )!
          : palette.base;
      canvas.drawPath(segment, stroke);
      if (contrast) continue;
      final center = ring.shadowCenter(frame);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.drawPath(segment.shift(-center), _shadowPaint);
      canvas.restore();
      final start = frame <= 87 ? 0.0 : (frame - 87) * .12 / 13;
      stroke.color = palette.highlight;
      canvas.saveLayer(_bounds, Paint());
      canvas.drawPath(
        start == 0
            ? segment
            : ring.metric.extractPath(start * length, end * length),
        stroke,
      );
      canvas.saveLayer(_bounds, Paint()..blendMode = BlendMode.dstIn);
      canvas.translate(0, -5.224);
      canvas.rotate((26 + 360 * fraction) * math.pi / 180);
      canvas.scale(ring.maskScale);
      canvas.drawPicture(_highlightMask);
      canvas.restore();
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ActivityPainter oldDelegate) =>
      progress != oldDelegate.progress ||
      dark != oldDelegate.dark ||
      contrast != oldDelegate.contrast;
}
