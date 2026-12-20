import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Arbitrates track taps and horizontal adjustments with a surrounding list.
class SliderGestureDetector extends StatelessWidget {
  const SliderGestureDetector({
    super.key,
    required this.enabled,
    required this.onTap,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
    required this.child,
    this.onTapDown,
    this.onTapCancel,
    this.onDragDown,
    this.onDragCancel,
    this.eagerPress = false,
    this.trackImmediately = false,
    this.dragStartBehavior = DragStartBehavior.start,
  });

  final bool enabled;
  final ValueChanged<Offset> onTap, onDragStart, onDragUpdate;
  final ValueChanged<double> onDragEnd;
  final ValueChanged<Offset>? onTapDown;
  final VoidCallback? onTapCancel;
  final ValueChanged<Offset>? onDragDown;
  final VoidCallback? onDragCancel;
  final bool eagerPress;
  final bool trackImmediately;
  final DragStartBehavior dragStartBehavior;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final settings = MediaQuery.maybeGestureSettingsOf(context);
    final configuration = ScrollConfiguration.of(context);
    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      gestures: {
        if (enabled) ...{
          _SliderTap: GestureRecognizerFactoryWithHandlers<_SliderTap>(
            () => _SliderTap(debugOwner: this),
            (recognizer) {
              recognizer.gestureSettings = settings;
              recognizer.eagerPress = eagerPress;
              recognizer.onTapDown = onTapDown == null
                  ? null
                  : (details) => onTapDown!(details.localPosition);
              recognizer.onTapUp = (details) => onTap(details.localPosition);
              recognizer.onTapCancel = onTapCancel;
            },
          ),
          _SliderDrag: GestureRecognizerFactoryWithHandlers<_SliderDrag>(
            () => _SliderDrag(debugOwner: this),
            (recognizer) {
              // A standalone seek bar has already selected a value on
              // contact. If a vertical excursion disqualifies the tap,
              // keep tracking the pointer when the drag wins by default.
              recognizer.onlyAcceptDragOnThreshold = !trackImmediately;
              recognizer.gestureSettings = trackImmediately
                  ? const DeviceGestureSettings(touchSlop: 1)
                  : settings;
              recognizer.multitouchDragStrategy = configuration
                  .getMultitouchDragStrategy(context);
              recognizer.dragStartBehavior = dragStartBehavior;
              recognizer.onDragDown = onDragDown;
              recognizer.onStart = (details) =>
                  onDragStart(details.localPosition);
              recognizer.onUpdate = (details) =>
                  onDragUpdate(details.localPosition);
              recognizer.onEnd = (details) =>
                  onDragEnd(details.primaryVelocity ?? 0);
              recognizer.onCancel = onDragCancel;
            },
          ),
        },
      },
      child: child,
    );
  }
}

class _SliderTap extends TapGestureRecognizer {
  _SliderTap({super.debugOwner});

  bool eagerPress = false;

  @override
  Duration? get deadline => eagerPress ? null : super.deadline;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    final firstPointer = state == GestureRecognizerState.ready;
    super.addAllowedPointer(event);
    // Send visual feedback while the tap and drag still compete in the arena.
    if (eagerPress && firstPointer) didExceedDeadline();
  }
}

class _SliderDrag extends HorizontalDragGestureRecognizer {
  _SliderDrag({super.debugOwner}) {
    onDown = (details) {
      _origin = details.localPosition;
      onDragDown?.call(_origin);
    };
  }

  late Offset _origin;
  ValueChanged<Offset>? onDragDown;

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind kind,
    double? slop,
  ) {
    // A fast diagonal can cross both slop thresholds in one pointer event.
    // Leave a predominantly vertical movement to the list's drag recognizer.
    final travel = lastPosition.local - _origin;
    return travel.dx.abs() >= travel.dy.abs() &&
        super.hasSufficientGlobalDistanceToAccept(kind, slop);
  }
}
