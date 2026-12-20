import 'dart:async';

import 'package:flutter/gestures.dart' show computeHitSlop, kPrimaryButton;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'one_ui_motion.dart';
import 'one_ui_shapes.dart';
import 'one_ui_theme.dart';

/// Shared One UI tactile interaction, keyboard activation and accessibility.
class OneUiTappable extends StatefulWidget {
  /// Creates an interactive surface around [child].
  const OneUiTappable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.enabled = true,
    this.pressScale = 0.96,
    this.pressDuration = const Duration(milliseconds: 100),
    this.releaseDuration = const Duration(milliseconds: 350),
    this.pressCurve = Curves.linear,
    Curve? releaseCurve,
    this.pressedOverlay,
    this.pressRipple = false,
    this.listRipple = false,
    this.pressRippleRadius,
    this.hitPadding = EdgeInsets.zero,
    this.shape,
    this.borderRadius = BorderRadius.zero,
    this.semanticsLabel,
    this.semanticsButton = true,
    this.semanticsSelected,
    this.semanticsChecked,
  }) : releaseCurve = releaseCurve ?? OneUiMotion.standard,
       _tintReleaseCurve =
           releaseCurve ??
           (listRipple || (!pressRipple && pressedOverlay == null)
               ? OneUiMotion.sineOut33
               : OneUiMotion.standard),
       assert(pressScale > 0 && pressScale <= 1),
       assert(
         pressRippleRadius == null ||
             (pressRipple &&
                 pressRippleRadius > 0 &&
                 pressRippleRadius < double.infinity),
       );

  /// Content receiving press feedback.
  final Widget child;

  /// Invoked on tap or keyboard activation.
  final VoidCallback? onTap;

  /// Invoked on a recognized long press.
  final VoidCallback? onLongPress;

  /// Whether user interaction is allowed.
  final bool enabled;

  /// Scale factor applied while pressed.
  final double pressScale;

  /// Time for the overlay and scale to reach the held state.
  final Duration pressDuration;

  /// Time for feedback to fade after release or cancellation.
  final Duration releaseDuration;

  /// Curve for the press transition.
  final Curve pressCurve;

  /// Release curve for scale and, when specified, tint. By default SESL
  /// feedback fades with [OneUiMotion.sineOut33] as the scale recovers
  /// with [OneUiMotion.standard].
  final Curve releaseCurve;
  final Curve _tintReleaseCurve;

  /// Pressed tint, defaulting to the theme's overlay color.
  final Color? pressedOverlay;

  /// Whether the press tint spreads from the pointer within the surface shape.
  final bool pressRipple;

  /// Uses the SESL list tint for press, hover and keyboard focus, in that
  /// order of priority. The keyboard focus outline remains independent.
  final bool listRipple;

  /// Fixed radius for a circular background ripple, in logical pixels.
  ///
  /// Requires [pressRipple]. The circle is centered on the hit area and can
  /// extend beyond it. Leave null to fill [shape] over the child instead.
  final double? pressRippleRadius;

  /// Extra tappable space outside the child and its visual feedback.
  ///
  /// Both the focus ring and the press animation stay centered on the child.
  /// For example, a toolbar button can extend its hit area to the screen edge.
  final EdgeInsetsGeometry hitPadding;

  /// Optional shape for the feedback overlay and focus ring.
  final OutlinedBorder? shape;

  /// Radii used when [shape] is omitted.
  final BorderRadiusGeometry borderRadius;

  /// Accessible label for the interaction.
  final String? semanticsLabel;

  /// Whether to expose a button role.
  final bool semanticsButton;

  /// Optional selection state for accessibility.
  final bool? semanticsSelected;

  /// Optional checked state for accessibility.
  final bool? semanticsChecked;

  @override
  State<OneUiTappable> createState() => _OneUiTappableState();
}

class _OneUiTappableState extends State<OneUiTappable>
    with SingleTickerProviderStateMixin {
  static const _quickTapDuration = Duration(milliseconds: 50);
  Duration get _rippleExpansion => widget.pressRippleRadius == null
      ? const Duration(milliseconds: 225)
      : const Duration(milliseconds: 175);

  // The dial pad keeps the expanded circle visible before fading on a tap.
  Duration get _minimumRippleTime => widget.pressRippleRadius == null
      ? _rippleExpansion
      : const Duration(milliseconds: 210);

  late final _pressAge = WidgetsBinding.instance.samplingClock.stopwatch();
  late final _feedbackAge = WidgetsBinding.instance.samplingClock.stopwatch()
    ..start();
  final _tintTrack = _TintTrack();
  Timer? _release;
  Duration? _releaseStart;
  AnimationController? _ripple;
  Offset? _rippleOrigin;
  int? _ripplePointer;
  Offset? _downPosition;

  bool _visible = true;
  bool _pressed = false;
  bool _hovered = false;
  bool _focused = false;

  bool get _enabled =>
      widget.enabled && (widget.onTap != null || widget.onLongPress != null);

  Duration get _quickPressDuration => widget.pressDuration < _quickTapDuration
      ? widget.pressDuration
      : _quickTapDuration;

  void _press(bool value, {Duration? releaseAt, Offset? origin}) {
    final newPress = value && (!_pressed || _release != null);
    _release?.cancel();
    _release = null;
    if (!mounted || (value && (!_visible || !_enabled))) return;
    if (newPress) {
      _pressAge
        ..reset()
        ..start();
      if (widget.pressRipple && !OneUiMotion.reduceMotionOf(context)) {
        final ripple = _ripple ??= AnimationController(vsync: this);
        final padding = widget.hitPadding.resolve(
          Directionality.maybeOf(context),
        );
        _rippleOrigin = origin?.translate(-padding.left, -padding.top);
        ripple
          ..duration = _rippleExpansion
          ..forward(from: 0);
      }
    }
    if (_pressed != value || newPress) {
      setState(() {
        _pressed = value;
        _releaseStart = value ? null : releaseAt ?? _pressAge.elapsed;
      });
    }
  }

  void _releasePress() {
    // In a scrollable the tap can win directly on pointer-up. Both callbacks
    // then run before a frame, so retain a confirmed press briefly.
    if (_pressed &&
        widget.onTap != null &&
        !OneUiMotion.reduceMotionOf(context)) {
      final minimum = widget.pressRipple
          ? _minimumRippleTime
          : _quickPressDuration;
      final remaining = minimum - _pressAge.elapsed;
      if (remaining > Duration.zero) {
        _release = Timer(remaining, () => _press(false, releaseAt: minimum));
        return;
      }
    }
    _press(false);
  }

  // A fixed circle starts on contact even if a parent scroll view is still
  // competing for the tap. GestureDetector alone handles the actual action.
  void _beginCircle(PointerDownEvent event) {
    if (_ripplePointer != null || event.buttons != kPrimaryButton) return;
    _ripplePointer = event.pointer;
    _downPosition = event.position;
    _press(true, origin: event.localPosition);
  }

  void _moveCircle(PointerMoveEvent event) {
    if (event.pointer != _ripplePointer) return;
    final slop = computeHitSlop(
      event.kind,
      MediaQuery.maybeGestureSettingsOf(context),
    );
    if ((event.position - _downPosition!).distance > slop) _endCircle(event);
  }

  void _endCircle(PointerEvent event) {
    if (event.pointer != _ripplePointer) return;
    _ripplePointer = null;
    _downPosition = null;
    _releasePress();
  }

  void _clearPress() {
    _ripplePointer = null;
    _downPosition = null;
    _release?.cancel();
    _release = null;
    _releaseStart = null;
    _pressed = false;
    _ripple?.value = 1;
    _rippleOrigin = null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled;
    final reduced = OneUiMotion.reduceMotionOf(context);
    if (!_visible || (_release != null && reduced)) {
      _clearPress();
    } else if (reduced) {
      _ripple?.value = 1;
    }
  }

  @override
  void didUpdateWidget(OneUiTappable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled ||
        oldWidget.pressRipple != widget.pressRipple ||
        oldWidget.pressRippleRadius != widget.pressRippleRadius) {
      _clearPress();
    }
    if (!_enabled) {
      _hovered = false;
      _focused = false;
    }
  }

  @override
  void dispose() {
    _release?.cancel();
    _ripple?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = OneUiTheme.of(context).colorScheme;
    final feedbackDuration = _pressed
        ? (_release == null || widget.pressRipple
              ? widget.pressDuration
              : _quickPressDuration)
        : widget.releaseDuration;
    var duration = _enabled && _visible
        ? OneUiMotion.resolveDuration(context, feedbackDuration)
        : Duration.zero;
    // Implicit animations start when their new target is built. A skipped
    // frame must not restart a release that should already have finished.
    if (_releaseStart case final start?) {
      _releaseStart = null;
      final remaining = duration + start - _pressAge.elapsed;
      duration = Duration(
        microseconds: remaining.inMicroseconds.clamp(
          0,
          duration.inMicroseconds,
        ),
      );
    }
    final base =
        widget.shape ?? OneUiSquircleBorder(borderRadius: widget.borderRadius);
    final radius = widget.pressRippleRadius;
    final trackTap = _enabled && radius == null;
    final trackHold = trackTap && widget.onLongPress != null;
    final tint =
        widget.pressedOverlay ??
        (widget.listRipple ? colors.listRipple : colors.pressedOverlay);
    final recoil =
        widget.listRipple ||
        (!widget.pressRipple && widget.pressedOverlay == null);
    final recoilHighlight = recoil && (_hovered || _focused);
    // SeslRecoilDrawable checks press before hover before focus, then
    // truncates the resulting alpha to a byte.
    final overlay = !_enabled
        ? null
        : _pressed
        ? tint
        : _hovered && !widget.listRipple
        ? colors.hoverOverlay
        : recoilHighlight
        ? tint.withValues(
            alpha: (tint.a * 255 * (_hovered ? .6 : .8)).floor() / 255,
          )
        : null;
    final focusRing = _enabled && _focused
        ? ShapeDecoration(
            shape: base.copyWith(
              side: BorderSide(color: colors.primary, width: 2),
            ),
          )
        : null;
    final scale = _enabled && _pressed && duration != Duration.zero
        ? widget.pressScale
        : 1.0;
    final now = _feedbackAge.elapsed;
    final tintEntering = _pressed || recoilHighlight;
    final tintDuration =
        recoilHighlight && !_pressed && duration != Duration.zero
        ? widget.pressDuration
        : duration;
    final feedback = AnimatedContainer(
      // This is paint only. Recreate a fading decoration when motion stops
      // even if its target was already transparent.
      key: ValueKey(tintDuration == Duration.zero),
      duration: tintDuration,
      curve: _tintTrack.resolve(
        (overlay, focusRing),
        tintEntering ? widget.pressCurve : widget._tintReleaseCurve,
        now,
        tintDuration,
      ),
      decoration: ShapeDecoration(
        color: overlay,
        shape: radius == null
            ? base.copyWith(side: BorderSide.none)
            : const CircleBorder(),
      ),
      foregroundDecoration: widget.pressRipple ? null : focusRing,
    );
    final feedbackLayer = Positioned.fill(
      child: IgnorePointer(
        child: widget.pressRipple
            ? ClipOval(
                clipper: _PressRippleClipper(
                  _rippleOrigin,
                  _ripple ?? const AlwaysStoppedAnimation(1.0),
                  radius,
                ),
                child: radius == null
                    ? feedback
                    : OverflowBox(
                        minWidth: radius * 2,
                        maxWidth: radius * 2,
                        minHeight: radius * 2,
                        maxHeight: radius * 2,
                        child: feedback,
                      ),
              )
            : feedback,
      ),
    );
    final content = _RecoilScale(
      scale: scale,
      duration: duration,
      curve: _pressed ? widget.pressCurve : widget.releaseCurve,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          if (radius != null) feedbackLayer,
          widget.child,
          if (radius == null) feedbackLayer,
          if (widget.pressRipple && focusRing != null)
            Positioned.fill(
              child: IgnorePointer(child: DecoratedBox(decoration: focusRing)),
            ),
        ],
      ),
    );
    final target = widget.hitPadding == EdgeInsets.zero
        ? content
        : Padding(padding: widget.hitPadding, child: content);
    return Semantics(
      container: true,
      button: widget.semanticsButton,
      label: widget.semanticsLabel,
      enabled: _enabled,
      selected: widget.semanticsSelected,
      checked: widget.semanticsChecked,
      onTap: _enabled ? widget.onTap : null,
      onLongPress: _enabled ? widget.onLongPress : null,
      child: FocusableActionDetector(
        enabled: _enabled,
        mouseCursor: _enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (value) {
          if (mounted && _focused != value) setState(() => _focused = value);
        },
        onShowHoverHighlight: (value) {
          if (mounted && _hovered != value) setState(() => _hovered = value);
        },
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              if (_enabled) widget.onTap?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: _enabled ? widget.onTap : null,
          onTapDown: trackTap
              ? (details) => _press(true, origin: details.localPosition)
              : null,
          onTapUp: trackTap ? (_) => _releasePress() : null,
          onTapCancel: trackTap ? () => _press(false) : null,
          onLongPress: _enabled ? widget.onLongPress : null,
          onLongPressStart: trackHold
              ? (details) => _press(true, origin: details.localPosition)
              : null,
          onLongPressEnd: trackHold ? (_) => _press(false) : null,
          onLongPressCancel: trackHold ? () => _press(false) : null,
          child: radius == null
              ? target
              : Listener(
                  onPointerDown: _enabled ? _beginCircle : null,
                  onPointerMove: _enabled ? _moveCircle : null,
                  onPointerUp: _enabled ? _endCircle : null,
                  onPointerCancel: _enabled ? _endCircle : null,
                  behavior: HitTestBehavior.opaque,
                  child: target,
                ),
        ),
      ),
    );
  }
}

// An explicit scale can finish immediately while returning to 1. Replacing
// the subtree to cancel an implicit animation would reset focus and edits.
class _RecoilScale extends StatefulWidget {
  const _RecoilScale({
    required this.scale,
    required this.duration,
    required this.curve,
    required this.child,
  });

  final double scale;
  final Duration duration;
  final Curve curve;
  final Widget child;

  @override
  State<_RecoilScale> createState() => _RecoilScaleState();
}

class _RecoilScaleState extends State<_RecoilScale>
    with SingleTickerProviderStateMixin {
  late final _scale = AnimationController.unbounded(
    vsync: this,
    value: widget.scale,
  );

  @override
  void didUpdateWidget(_RecoilScale oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration == Duration.zero) {
      if (_scale.isAnimating || _scale.value != widget.scale) {
        _scale.value = widget.scale;
      }
    } else if (oldWidget.scale != widget.scale) {
      _scale.animateTo(
        widget.scale,
        curve: widget.curve,
        duration: widget.duration,
      );
    }
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _scale, child: widget.child);

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }
}

class _TintTrack {
  (Color?, ShapeDecoration?)? _target;
  Curve _curve = Curves.linear;
  Curve? _desired;
  Duration _end = Duration.zero;

  Curve resolve(
    (Color?, ShapeDecoration?) target,
    Curve desired,
    Duration now,
    Duration duration,
  ) {
    final running = now < _end && duration != Duration.zero;
    if (target == _target && running) return _curve;
    if (running && _desired != desired) {
      // Implicit animations evaluate their old tween with the incoming
      // curve. Keep the previous curve for this frame, then switch in place.
      final retarget = _RecoilRetargetCurve(_curve, desired);
      _curve = retarget;
      WidgetsBinding.instance.addPostFrameCallback((_) => retarget.finish());
    } else {
      _curve = desired;
    }
    _desired = desired;
    _end = _target == null || target == _target ? now : now + duration;
    _target = target;
    return _curve;
  }
}

/// Preserves the painted value when an implicit recoil reverses mid-flight.
class _RecoilRetargetCurve extends Curve {
  _RecoilRetargetCurve(Curve current, this._target)
    : _slot = _CurveSlot(current);

  final _CurveSlot _slot;
  final Curve _target;

  void finish() => _slot.curve = _target;

  @override
  double transformInternal(double t) => _slot.curve.transform(t);
}

class _CurveSlot {
  _CurveSlot(this.curve);
  Curve curve;
}

class _PressRippleClipper extends CustomClipper<Rect> {
  _PressRippleClipper(this.origin, this.progress, this.radius)
    : super(reclip: progress);

  final Offset? origin;
  final Animation<double> progress;
  final double? radius;

  @override
  Rect getClip(Size size) {
    final center = size.center(Offset.zero);
    final targetRadius = radius ?? center.distance;
    final initialRadius = radius == null
        ? size.longestSide * .3
        : targetRadius * .6;
    final displacement = (origin ?? center) - center;
    final distance = displacement.distance;
    final maxDisplacement = targetRadius - initialRadius;
    final start = distance > maxDisplacement
        ? center + displacement * (maxDisplacement / distance)
        : center + displacement;
    // The S25 dial ripple accelerates around 21 ms, then settles at 80 dp.
    // The tangents on both sides of the join have the same slope.
    final curve = radius == null
        ? Curves.fastOutSlowIn
        : const ThreePointCubic(
            Offset(.08, .04),
            Offset(.10, .06),
            Offset(.12, .26),
            Offset(.138, .44),
            Offset(.39, 1),
          );
    final position = curve.transform(progress.value);
    return Rect.fromCircle(
      center: Offset.lerp(start, center, position)!,
      radius: initialRadius + (targetRadius - initialRadius) * position,
    );
  }

  @override
  bool shouldReclip(_PressRippleClipper oldClipper) =>
      origin != oldClipper.origin ||
      progress != oldClipper.progress ||
      radius != oldClipper.radius;
}
