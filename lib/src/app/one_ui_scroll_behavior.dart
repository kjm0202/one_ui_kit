import 'dart:math' as math;

import 'package:flutter/foundation.dart' show precisionErrorTolerance;
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'one_ui_fling.dart';
import 'one_ui_scroll_touch.dart';

/// One UI scrolling with elastic stretch on mobile platforms.
class OneUiScrollBehavior extends ScrollBehavior {
  /// Creates the default One UI scroll behavior.
  const OneUiScrollBehavior({this.useTransformStretch = false});

  /// Stretch a clipped viewport with a single transform at the scroll edge.
  ///
  /// Useful for image grids with multiple blurred overlays. This trades the
  /// native effect's varying distortion for a uniform scale along the axis.
  final bool useTransformStretch;

  @override
  bool shouldNotify(covariant OneUiScrollBehavior oldDelegate) =>
      oldDelegate.useTransformStretch != useTransformStretch ||
      super.shouldNotify(oldDelegate);

  bool _mobile(BuildContext context) => switch (getPlatform(context)) {
    TargetPlatform.android ||
    TargetPlatform.iOS ||
    TargetPlatform.fuchsia => true,
    _ => false,
  };

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => _mobile(context)
      ? const OneUiClampingPhysics(
          parent: AlwaysScrollableScrollPhysics(
            parent: RangeMaintainingScrollPhysics(),
          ),
        )
      : super.getScrollPhysics(context);

  @override
  GestureVelocityTrackerBuilder velocityTrackerBuilder(BuildContext context) {
    final fallback = super.velocityTrackerBuilder(context);
    return getPlatform(context) == TargetPlatform.android
        ? OneUiScrollTouch.trackerBuilder(context, fallback)
        : fallback;
  }

  Widget _observe(BuildContext context, Widget child) =>
      getPlatform(context) == TargetPlatform.android
      ? OneUiScrollTouch.observe(context, child)
      : child;

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => super.buildScrollbar(context, _observe(context, child), details);

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    if (!_mobile(context) ||
        MediaQuery.maybeDisableAnimationsOf(context) == true) {
      return _observe(context, child);
    }
    return _observe(
      context,
      _EdgeStretch(
        direction: details.direction,
        useTransform: useTransformStretch,
        child: child,
      ),
    );
  }
}

// OverscrollIndicatorNotification only exposes its result to SDK tests.
class _StretchRequest extends OverscrollIndicatorNotification {
  _StretchRequest({required super.leading});

  bool allowed = true;

  @override
  void disallowIndicator() {
    allowed = false;
    super.disallowIndicator();
  }
}

// Simulate the pull in viewport units. Apply resistance after sampling the
// spring so a long pull recoils more slowly than a short one.
class _EdgeStretch extends StatefulWidget {
  const _EdgeStretch({
    required this.direction,
    required this.useTransform,
    required this.child,
  });

  final AxisDirection direction;
  final bool useTransform;
  final Widget child;

  @override
  State<_EdgeStretch> createState() => _EdgeStretchState();
}

class _EdgeStretchState extends State<_EdgeStretch>
    with SingleTickerProviderStateMixin {
  late final _pull = AnimationController.unbounded(vsync: this);
  // Four Galaxy ScrollView pulls gave natural frequencies between 23.9
  // and 24.8 radians/s, with damping ratios between .97 and .98.
  static final _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 608,
    ratio: .98,
  );
  // A unit impulse peaks at .0151 with this spring. The resistance curve
  // below has a maximum slope of .148, so an impact below 220 physical
  // pixels/s moves the edge by less than half a pixel. Starting a full-screen
  // filter for that residual velocity can stall the last frame of a fling.
  static const _minImpactPixelsPerSecond = 220.0;
  bool? _accepted;

  @override
  void dispose() {
    _pull.dispose();
    super.dispose();
  }

  void _release([double velocity = 0]) {
    if (_pull.isAnimating || (_pull.value == 0 && velocity == 0)) return;
    _pull.animateWith(
      ScrollSpringSimulation(_spring, _pull.value, 0, velocity),
    );
  }

  bool _onScroll(ScrollNotification event) {
    final metrics = event.metrics;
    if (event.depth != 0 || metrics.axisDirection != widget.direction) {
      return false;
    }
    if (event is OverscrollNotification && metrics.viewportDimension > 0) {
      if (_accepted == null) {
        final indicator = _StretchRequest(leading: event.overscroll < 0)
          ..dispatch(context);
        _accepted = indicator.allowed;
      }
      if (_accepted == true) {
        final extent = metrics.viewportDimension;
        if (event.dragDetails != null) {
          _pull.value = (_pull.value + event.overscroll / extent).clamp(
            -1.0,
            1.0,
          );
        } else if (event.velocity != 0) {
          final speed = event.velocity.abs() * metrics.devicePixelRatio;
          if (_pull.value != 0 || speed >= _minImpactPixelsPerSecond) {
            _release((event.velocity / extent).clamp(-6.0, 6.0));
          }
        }
      }
    } else if (event is ScrollStartNotification ||
        event is ScrollEndNotification ||
        event is ScrollUpdateNotification) {
      _accepted = null;
      _release();
    }
    return false;
  }

  @override
  Widget build(
    BuildContext context,
  ) => NotificationListener<ScrollNotification>(
    onNotification: _onScroll,
    child: ClipRect(
      child: AnimatedBuilder(
        animation: _pull,
        child: widget.child,
        builder: (context, child) {
          final vertical =
              axisDirectionToAxis(widget.direction) == Axis.vertical;
          final leading =
              (_pull.value < 0) != axisDirectionIsReversed(widget.direction);
          final distance = _pull.value.abs();
          final amount =
              .016 * (distance + 1 - math.exp(-math.e / .33 * distance));
          if (!widget.useTransform) {
            return StretchEffect(
              axis: vertical ? Axis.vertical : Axis.horizontal,
              stretchStrength: leading ? amount : -amount,
              child: child!,
            );
          }
          // Avoid switching on a full-screen filter for complex photo grids.
          final scale = 1 + amount;
          return Transform.scale(
            scaleX: vertical ? 1 : scale,
            scaleY: vertical ? scale : 1,
            alignment: vertical
                ? (leading ? Alignment.topCenter : Alignment.bottomCenter)
                : (leading ? Alignment.centerLeft : Alignment.centerRight),
            child: child,
          );
        },
      ),
    ),
  );
}

/// Preserves animated scroll destinations inside a collapsing header.
///
/// Pair this controller with [OneUiHeaderScrollPhysics] if the list uses
/// [animateTo] or [Scrollable.ensureVisible]. An explicit destination takes
/// precedence over header settling, while a drag can still interrupt it.
/// A resize during settling preserves the chosen header endpoint.
class OneUiHeaderScrollController extends ScrollController {
  /// Creates a controller for a scroll view with a collapsing header. Dispose
  /// it from the owning state when the scroll view is removed.
  OneUiHeaderScrollController({
    super.initialScrollOffset,
    super.keepScrollOffset,
    super.debugLabel,
    super.onAttach,
    super.onDetach,
  });

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _HeaderPosition(
    physics: physics,
    context: context,
    initialPixels: initialScrollOffset,
    keepScrollOffset: keepScrollOffset,
    oldPosition: oldPosition,
    debugLabel: debugLabel,
  );
}

typedef _HeaderSnap = ({bool expand, _HeaderSettle motion});

/// Settings uses the same short easing when expanding and collapsing after a
/// drag. Unlike a spring it finishes at a fixed time and cannot overshoot.
class _HeaderSettle extends Simulation {
  _HeaderSettle(this.from, this.to, {double elapsed = 0})
    : _elapsed = elapsed,
      _start = _progress(elapsed);

  static const _seconds = .265;
  static const _curve = Cubic(.2, .26, .185, 1);
  static double _progress(double t) =>
      _curve.transform((t / _seconds).clamp(0.0, 1.0));

  final double from;
  final double to;
  final double _elapsed;
  final double _start;
  double _lastTime = 0;

  // If the viewport changes size, continue the unfinished part of the
  // original curve from the newly scaled offset.
  double get elapsed => _elapsed + _lastTime;

  double _position(double time) {
    if (isDone(time) || _start == 1) return to;
    final fraction = (_progress(time + _elapsed) - _start) / (1 - _start);
    return from + (to - from) * fraction;
  }

  @override
  double x(double time) {
    _lastTime = time;
    return _position(time);
  }

  @override
  double dx(double time) {
    if (isDone(time)) return 0;
    const step = 1 / 240;
    final before = math.max(0.0, time - step);
    return (_position(time + step) - _position(before)) /
        (time + step - before);
  }

  @override
  bool isDone(double time) => time + _elapsed >= _seconds;
}

/// A list can coast back to the toolbar. Expanding the viewing area needs
/// the finger to cross into it, not just momentum from the rows below.
class _ReturnToToolbar extends Simulation {
  _ReturnToToolbar(this.fling, this.toolbar);

  final Simulation fling;
  final double toolbar;

  @override
  double x(double time) => math.max(toolbar, fling.x(time));

  @override
  double dx(double time) => isDone(time) ? 0 : fling.dx(time);

  @override
  bool isDone(double time) => fling.isDone(time) || fling.x(time) <= toolbar;
}

class _HeaderPosition extends ScrollPositionWithSingleContext {
  _HeaderPosition({
    required super.physics,
    required super.context,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
    super.debugLabel,
  });

  // Flutter may start a drag activity even if a tap never moves. Retain
  // actual drag intent through holds and flings, but not explicit reveals.
  bool dragged = false;
  double? dragOrigin;
  _HeaderSnap? _snap;
  _HeaderSnap? _snapBeforeResize;

  @override
  void absorb(ScrollPosition other) {
    super.absorb(other);
    dragged = other is _HeaderPosition && other.dragged;
    dragOrigin = other is _HeaderPosition ? other.dragOrigin : null;
    _snap = other is _HeaderPosition ? other._snap : null;
  }

  @override
  void applyNewDimensions() {
    _snapBeforeResize = activity is BallisticScrollActivity ? _snap : null;
    try {
      super.applyNewDimensions();
    } finally {
      _snapBeforeResize = null;
    }
  }

  @override
  void goBallistic(double velocity) {
    _snap = null;
    super.goBallistic(velocity);
  }

  @override
  void applyUserOffset(double delta) {
    final before = pixels;
    super.applyUserOffset(delta);
    // Flutter can accept an uncontested drag inside touch slop. Preserve a
    // programmatic header position until the drag actually moves the list.
    // A listener can also end the drag synchronously with jumpTo.
    if (activity is DragScrollActivity && pixels != before) {
      dragOrigin ??= before;
      dragged = true;
    }
  }

  @override
  void beginActivity(ScrollActivity? newActivity) {
    if (newActivity is DragScrollActivity) dragOrigin = null;
    if (newActivity is IdleScrollActivity ||
        newActivity is DrivenScrollActivity) {
      dragged = false;
      dragOrigin = null;
    }
    super.beginActivity(newActivity);
  }
}

/// Settles a partially collapsed header at the start of a vertical list.
///
/// Set [collapseExtent] to the expanded header height minus the toolbar
/// height. A slow release settles at the nearer end of the header, accounting
/// for the remaining fling distance. A flick inside the viewing area selects
/// the endpoint in its direction. A drag into the rows or a long fling keeps
/// the enclosing scroll behavior's momentum. Coasting from the rows back
/// to the toolbar stops there unless the drag itself opened the header.
/// With reduced motion, releases follow the enclosing scroll physics.
class OneUiHeaderScrollPhysics extends ScrollPhysics {
  /// Creates settling physics for a scroll view with a leading header.
  const OneUiHeaderScrollPhysics({required this.collapseExtent, super.parent})
    : assert(collapseExtent >= 0 && collapseExtent < double.infinity);

  /// Distance from the start of the list to the fully collapsed toolbar.
  final double collapseExtent;

  // S25 Settings starts coasting at about 100 dp/s, twice the threshold of
  // a plain ScrollView. Filter releases here so resizing an active fling
  // doesn't stop it as the velocity decays below the threshold.
  @override
  double get minFlingVelocity =>
      collapseExtent > 0 && parent is OneUiClampingPhysics
      ? math.max(100.0, super.minFlingVelocity)
      : super.minFlingVelocity;

  @override
  OneUiHeaderScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      OneUiHeaderScrollPhysics(
        collapseExtent: collapseExtent,
        parent: buildParent(ancestor),
      );

  @override
  bool shouldUpdate(covariant OneUiHeaderScrollPhysics old) =>
      super.shouldUpdate(old) || old.collapseExtent != collapseExtent;

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final fling = super.createBallisticSimulation(position, velocity);
    final header = position is _HeaderPosition ? position : null;
    final start = position.minScrollExtent;
    final end = math.min(start + collapseExtent, position.maxScrollExtent);
    if (position.axis != Axis.vertical || position.outOfRange || start >= end) {
      return fling;
    }
    if (position is ScrollPosition) {
      final media = position.context.notificationContext
          ?.getInheritedWidgetOfExactType<MediaQuery>();
      // The header controller retains drag intent through a stationary hold,
      // even when another recognizer wins the tap. A regular position can
      // distinguish a touch drag from a wheel tick or jump by pointer input.
      final fromDrag = header?.dragged ?? position.shouldIgnorePointer;
      if (!fromDrag || media?.data.disableAnimations == true) return fling;
    }

    final previousSnap = header?._snapBeforeResize;
    final bool expand;
    if (previousSnap != null) {
      expand = previousSnap.expand;
    } else {
      // In Settings a flick released over the last part of the header stops
      // at the toolbar. Once the finger has scrolled into the rows, keep the
      // list's momentum. Allow for the small difference in touch slop at the
      // boundary only when this drag began inside the header.
      final landing = fling?.x(double.infinity) ?? position.pixels;
      if (!landing.isFinite) return fling;
      final clamping = fling is ClampingScrollSimulation || fling is OneUiFling;
      if (fling != null &&
          clamping &&
          position.pixels > end &&
          landing <= end) {
        return _ReturnToToolbar(fling, end);
      }
      // At the compact position a downward flick opens the header. The
      // opposite direction starts scrolling the rows and keeps its inertia.
      final origin = header?.dragOrigin ?? position.pixels;
      final beganInside =
          origin < end ||
          (velocity < 0 && origin - end < precisionErrorTolerance);
      final flick =
          velocity.abs() >= 150 &&
          position.pixels > start &&
          position.pixels < end + (header == null ? 0 : 8) &&
          beganInside &&
          clamping &&
          (landing - position.pixels).abs() < end - start;
      if (flick) {
        // On a fast pull that is already within about three 120 Hz frames
        // of full expansion, Settings runs into the top edge at speed.
        // Starting the full 265 ms settle here leaves a visible slow tail.
        if (velocity <= -300 &&
            landing <= start &&
            position.pixels - start <= -velocity * .026) {
          return fling;
        }
        expand = velocity < 0;
      } else {
        if (landing <= start || landing >= end) return fling;
        expand = landing - start < end - landing;
      }
    }

    final target = expand ? start : end;
    if (previousSnap != null && position.pixels == target) return null;
    final motion = _HeaderSettle(
      position.pixels,
      target,
      elapsed: previousSnap?.motion.elapsed ?? 0,
    );
    header?._snap = (expand: expand, motion: motion);
    return motion;
  }
}
