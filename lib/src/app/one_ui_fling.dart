import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

import 'one_ui_scroll_touch.dart';

/// Retain the framework's boundary checks, scroll chaining, and springs.
/// Page views and fixed-extent wheels use their own target selection.
class OneUiClampingPhysics extends ClampingScrollPhysics {
  const OneUiClampingPhysics({super.parent});

  @override
  OneUiClampingPhysics applyTo(ScrollPhysics? ancestor) =>
      OneUiClampingPhysics(parent: buildParent(ancestor));

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) =>
      super.applyPhysicsToUserOffset(
        position,
        OneUiScrollTouch.adjust(position, offset),
      );

  // Flutter checks the distance in the velocity tracker's last 100 ms.
  // Requiring another touch slop there drops slow flings even after a long
  // drag. S25 ScrollView uses the release velocity once the drag is accepted.
  @override
  double get minFlingDistance => 0;

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final result = super.createBallisticSimulation(position, velocity);
    if (result is! ClampingScrollSimulation ||
        position is PageMetrics ||
        position is FixedExtentMetrics ||
        velocity == 0) {
      return result;
    }
    return OneUiFling(result);
  }
}

/// Free travel after releasing a list on Galaxy S25. Speed is in logical
/// pixels per second. Interpolating distance / speed avoids a discontinuity
/// when reversing direction or releasing slowly near a list boundary.
class OneUiFling extends Simulation {
  OneUiFling(ClampingScrollSimulation source)
    : _start = source.position,
      _velocity = source.velocity,
      super(tolerance: source.tolerance) {
    final speed = _velocity.abs();
    var i = 1;
    while (i < _samples.length - 1 && _samples[i].speed < speed) {
      i++;
    }
    final a = _samples[i - 1];
    final b = _samples[i];
    final u = ((speed - a.speed) / (b.speed - a.speed)).clamp(0.0, 1.0);
    final travel = lerpDouble(a.travel, b.travel, u)!;
    _duration = lerpDouble(a.duration, b.duration, u)!;
    _distance = travel * _velocity;
    // Choose the first tangent to continue the finger's release velocity.
    // The final horizontal tangent stops the list without a discontinuity.
    _y1 = _x1 * _duration / travel;
    _x2 = math.max(.31, travel / _duration);
  }

  // Distance / speed and settling time in seconds. Calibrated from native
  // OverScroller samples and separate ScrollView releases at 120Hz.
  static const _samples = [
    (speed: 0, travel: .025, duration: .1),
    (speed: 60, travel: .061, duration: .19),
    (speed: 100, travel: .087, duration: .28),
    (speed: 150, travel: .118, duration: .395),
    (speed: 200, travel: .142, duration: .495),
    (speed: 300, travel: .187, duration: .675),
    (speed: 450, travel: .237, duration: .875),
    (speed: 600, travel: .277, duration: 1.025),
    (speed: 1000, travel: .353, duration: 1.335),
    (speed: 1500, travel: .411, duration: 1.585),
    (speed: 2000, travel: .440, duration: 1.735),
    (speed: 3000, travel: .485, duration: 1.975),
    (speed: 4000, travel: .510, duration: 2.135),
    (speed: 5500, travel: .556, duration: 2.405),
    (speed: 7000, travel: .616, duration: 2.705),
    (speed: 8000, travel: .670, duration: 2.965),
  ];

  static const _x1 = .16;
  final double _start;
  final double _velocity;
  late final double _duration, _distance, _y1, _x2;

  static double _point(double u, double a, double b) {
    final v = 1 - u;
    return u * (3 * v * (a * v + b * u) + u * u);
  }

  static double _slope(double u, double a, double b) {
    final v = 1 - u;
    return 3 * (v * v * a + 2 * v * u * (b - a) + u * u * (1 - b));
  }

  // Invert the time coordinate of the cubic. Using the same parameter for
  // position and velocity also keeps a restarted fling smooth on resize.
  double _parameter(double time) {
    final t = (time / _duration).clamp(0.0, 1.0);
    var u = t * (1.8 - .8 * t);
    for (var i = 0; i < 4; i++) {
      u -= (_point(u, _x1, _x2) - t) / _slope(u, _x1, _x2);
    }
    return u;
  }

  @override
  double x(double time) {
    if (isDone(time)) return _start + _distance;
    return _start + _distance * _point(_parameter(time), _y1, 1);
  }

  @override
  double dx(double time) {
    if (isDone(time)) return 0;
    final u = _parameter(time);
    return _distance / _duration * _slope(u, _y1, 1) / _slope(u, _x1, _x2);
  }

  @override
  bool isDone(double time) => time >= _duration;
}
