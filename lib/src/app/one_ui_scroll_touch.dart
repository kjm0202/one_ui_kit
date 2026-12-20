import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// One touch sequence per Scrollable, even when several positions share a
/// controller. The weak key is the Scrollable's storage context. No controller
/// or pointer route is installed, and no widget is kept alive by the value.
class OneUiScrollTouch {
  static final _contacts = Expando<OneUiScrollTouch>();

  static bool _eligible(BuildContext context) {
    final widget = context.widget;
    return widget is Scrollable &&
        axisDirectionToAxis(widget.axisDirection) == Axis.vertical &&
        widget.dragStartBehavior == DragStartBehavior.start &&
        widget.controller is! PageController &&
        widget.controller is! FixedExtentScrollController;
  }

  static Widget observe(BuildContext context, Widget child) {
    if (child is _TouchListener || !_eligible(context)) return child;
    return _TouchListener(_contacts[context] ??= OneUiScrollTouch(), child);
  }

  static GestureVelocityTrackerBuilder trackerBuilder(
    BuildContext context,
    GestureVelocityTrackerBuilder fallback,
  ) {
    return (event) {
      final contact = _contacts[context];
      if (contact == null ||
          event.kind != PointerDeviceKind.touch ||
          context is! StatefulElement ||
          context.state is! ScrollableState ||
          !_eligible(context)) {
        return fallback(event);
      }
      final position = (context.state as ScrollableState).position;
      if (position is! ScrollPositionWithSingleContext ||
          position is PageMetrics ||
          position is FixedExtentMetrics) {
        return fallback(event);
      }
      // Flutter builds this tracker before putting the previous fling on hold.
      // A touch interrupting motion should take control immediately.
      contact._pending = position.isScrollingNotifier.value
          ? null
          : event.pointer;
      contact._stop = null;
      return _Velocity(contact, event.pointer);
    };
  }

  static double adjust(ScrollMetrics position, double offset) {
    if (position is! ScrollPositionWithSingleContext ||
        position.axis != Axis.vertical ||
        position is PageMetrics ||
        position is FixedExtentMetrics) {
      return offset;
    }
    final contact = _contacts[position.context.storageContext];
    final limit = contact?._limit;
    if (contact == null || limit == null) return offset;
    contact._limit = null;
    if ((offset.abs() - contact._delta).abs() > .0001) return offset;
    return offset.sign * math.min(offset.abs(), limit);
  }

  final _active = <int>{};
  int? _pending, _stop;
  double? _origin, _limit;
  double _delta = 0;

  void _down(PointerDownEvent e) {
    _active.add(e.pointer);
    _origin = _active.length == 1 && _pending == e.pointer
        ? e.localPosition.dy
        : null;
    _pending = null;
    _limit = null;
  }

  void _move(PointerMoveEvent e, double slop) {
    _limit = null;
    if (_origin == null || e.synthesized) return;
    final distance = (e.localPosition.dy - _origin!).abs();
    _delta = e.localDelta.dy.abs();
    // Only cap the current move. If a tap competes with the drag, Flutter
    // consumes this move itself, and the next frame must keep its full delta.
    _limit = math.max(0.0, distance - slop);
    if (distance > slop) _origin = null;
  }

  void _end(PointerEvent e) {
    _active.remove(e.pointer);
    _stop = e is PointerCancelEvent || _origin != null ? e.pointer : null;
    _origin = null;
    _limit = null;
  }
}

class _TouchListener extends StatelessWidget {
  const _TouchListener(this.contact, this.child);
  final OneUiScrollTouch contact;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final slop = MediaQuery.maybeGestureSettingsOf(context)?.touchSlop ?? 8.0;
    return Listener(
      onPointerDown: contact._down,
      onPointerMove: (e) => contact._move(e, slop),
      onPointerUp: contact._end,
      onPointerCancel: contact._end,
      child: child,
    );
  }
}

class _Velocity extends VelocityTracker {
  _Velocity(this.contact, this.pointer)
    : super.withKind(PointerDeviceKind.touch);
  final OneUiScrollTouch contact;
  final int pointer;
  @override
  VelocityEstimate? getVelocityEstimate() =>
      contact._stop == pointer ? null : super.getVelocityEstimate();
}
