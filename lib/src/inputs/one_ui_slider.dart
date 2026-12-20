import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import '../icons/icons.dart';
import 'slider_gesture_detector.dart';

/// Visual treatment of a One UI slider.
enum OneUiSliderStyle {
  /// Rounded track with a continuous fill. Supply divisions to constrain it
  /// to stops.
  regular,

  /// Rounded track with visible stops. Defaults to four intervals.
  notched,

  /// Thick fill with space for a brightness glyph inside the track.
  brightness,

  /// The Samsung Android framework SeekBar with a thin track and outlined knob.
  seekBar,

  /// A neutral rail with an outlined thumb and evenly spaced steps, as in
  /// Galaxy Settings' font size and screen zoom controls. Defaults to four
  /// intervals (five stops) when [OneUiSlider.divisions] is omitted.
  stepped,
}

/// A controlled slider with directional keyboard and drag interaction.
class OneUiSlider extends StatefulWidget {
  /// Creates a controlled slider. Keep [value] in the inclusive [min]–[max]
  /// range and update it from [onChanged].
  const OneUiSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.style = OneUiSliderStyle.regular,
    this.icon,
    this.showThumb = true,
    this.thumbSize,
    double? trackHeight,
    EdgeInsetsGeometry? trackPadding,
    this.onChangeStart,
    this.onChangeEnd,
    this.activeColor,
    this.inactiveColor,
    this.semanticLabel,
    this.focusNode,
    this.autofocus = false,
  }) : trackHeight =
           trackHeight ??
           (style == OneUiSliderStyle.brightness ||
                   style == OneUiSliderStyle.stepped
               ? 14
               : style == OneUiSliderStyle.seekBar
               ? 3
               : 14),
       trackPadding =
           trackPadding ??
           (style == OneUiSliderStyle.seekBar
               ? const EdgeInsets.symmetric(horizontal: 16)
               : style == OneUiSliderStyle.stepped
               ? const EdgeInsets.symmetric(horizontal: 8)
               : EdgeInsets.zero),
       assert(min < max),
       assert(value >= min && value <= max),
       assert(divisions == null || divisions > 0),
       assert(
         thumbSize == null || (thumbSize > 0 && thumbSize < double.infinity),
       ),
       assert(
         trackHeight == null ||
             (trackHeight > 0 && trackHeight < double.infinity),
       );

  /// Current value within [min] and [max].
  final double value;

  /// Inclusive lower endpoint of the slider.
  final double min;

  /// Inclusive upper endpoint of the slider. Must be greater than [min].
  final double max;

  /// Height of the painted track, in logical pixels. Defaults to the height
  /// for [style].
  final double trackHeight;

  /// Insets the painted track and thumb without shrinking the gesture area.
  /// A tap in the leading or trailing margin selects the nearest endpoint.
  final EdgeInsetsGeometry trackPadding;

  /// Number of equal intervals across the range. Null uses the style's
  /// default, including four intervals for notched and stepped sliders.
  final int? divisions;

  /// Controls track paint, grip, snapping, and thumb presentation.
  final OneUiSliderStyle style;

  /// Optional glyph painted in the brightness track.
  final OneUiIconData? icon;

  /// Controls whether the slider paints its thumb where the style supports
  /// one.
  final bool showThumb;

  /// Requests keyboard focus when the enabled slider first appears.
  final bool autofocus;

  /// Optional thumb diameter; defaults to the style's standard size.
  final double? thumbSize;

  /// Reports values chosen by touch, keyboard, or assistive actions. A null
  /// callback disables input.
  final ValueChanged<double>? onChanged;

  /// Called with the starting value before the slider applies a user change.
  final ValueChanged<double>? onChangeStart;

  /// Called with the final value when the user finishes changing the slider.
  final ValueChanged<double>? onChangeEnd;

  /// Override for the filled track or selected thumb, depending on [style].
  final Color? activeColor;

  /// Override for the unfilled track.
  final Color? inactiveColor;

  /// Accessible name of the quantity being adjusted.
  final String? semanticLabel;

  /// Optional caller-owned focus node for keyboard interaction.
  final FocusNode? focusNode;

  @override
  State<OneUiSlider> createState() => _OneUiSliderState();
}

class _OneUiSliderState extends State<OneUiSlider>
    with TickerProviderStateMixin {
  static const _seekPressDuration = Duration(milliseconds: 100);
  static const _seekPressCurve = Curves.linear;
  static const _seekReleaseDuration = Duration(milliseconds: 300);
  static const _trackDuration = Duration(milliseconds: 250);
  static const _snapDuration = Duration(milliseconds: 300);
  static const _seekTapHold = Duration(milliseconds: 20);
  static const _haloEnter = Duration(milliseconds: 225);
  static const _haloExit = Duration(milliseconds: 150);

  // Keep the official nominal thumb diameter at rest.
  static const _seekIdleScale = 1.0;

  late final _seekPress = AnimationController(vsync: this);
  late final _visualValue = AnimationController(vsync: this, value: _fraction)
    ..addListener(_refreshVisualValue);
  late final _seekScale = Tween<double>(
    begin: _seekIdleScale,
    end: 13 / 12,
  ).animate(_seekPress);
  Timer? _seekTapRelease;
  double _haloReleasePhase = 0;
  bool _pressed = false, _focused = false, _reduceMotion = false;
  bool _dragging = false;
  double? _last;
  double? _previousDragX;
  late double _dragValue;
  bool get _enabled => widget.onChanged != null;
  bool get _stepped => widget.style == OneUiSliderStyle.stepped;
  bool get _hasNotches => _stepped || widget.style == OneUiSliderStyle.notched;
  int? get _divisions => widget.divisions ?? (_hasNotches ? 4 : null);
  double get _range => widget.max - widget.min;
  bool get _isSeekBar => widget.style == OneUiSliderStyle.seekBar;
  bool get _animatesSnap => (_isSeekBar || _stepped) && _divisions != null;
  double get _fraction =>
      ((widget.value - widget.min) / _range).clamp(0.0, 1.0);
  void _refreshVisualValue() => setState(() {});
  bool get _keepsGrab =>
      widget.style == OneUiSliderStyle.regular ||
      widget.style == OneUiSliderStyle.notched;

  void _releaseSeekThumb() {
    _seekPress.animateBack(
      0,
      duration: _seekReleaseDuration,
      curve: OneUiMotion.sineInOut90,
    );
  }

  void _updatePress(bool pressed, {bool tap = false}) {
    if (_pressed == pressed && !tap) return;
    if (_pressed != pressed) setState(() => _pressed = pressed);
    if (_stepped) {
      if (_reduceMotion) {
        _seekPress.value = pressed ? 1 : 0;
      } else if (pressed) {
        _seekPress.value = 0;
        _seekPress.animateTo(1, duration: _haloEnter);
      } else {
        // A short tap can finish before the ripple clears the thumb. Keep
        // expanding during the fade, using the same ticker for both phases.
        _haloReleasePhase = _seekPress.value;
        _seekPress.value = 1;
        _seekPress.animateBack(0, duration: _haloExit);
      }
      return;
    }
    if (!_isSeekBar) return;
    _seekTapRelease?.cancel();
    if (_reduceMotion) return;
    if (pressed) {
      _seekPress.animateTo(
        1,
        duration: _seekPressDuration,
        curve: _seekPressCurve,
      );
    } else if (tap) {
      _seekPress.value = 1;
      _seekTapRelease = Timer(_seekTapHold, _releaseSeekThumb);
    } else {
      _releaseSeekThumb();
    }
  }

  Widget _stepHalo(bool dark) => CustomPaint(
    size: const Size.square(32),
    painter: _StepHaloPainter(
      _seekPress,
      _pressed,
      _haloReleasePhase,
      dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000),
    ),
  );

  double _snap(double v) {
    final fraction = ((v - widget.min) / _range).clamp(0.0, 1.0);
    final n = _divisions;
    final snapped = n == null ? fraction : (fraction * n).round() / n;
    return lerpDouble(widget.min, widget.max, snapped)!;
  }

  double _step(int direction) =>
      _snap(widget.value + direction * _range / (_divisions ?? 20));

  void _adjust(int direction) {
    if (!_enabled) return;
    final next = _step(direction);
    if (next == widget.value) return;
    widget.onChangeStart?.call(widget.value);
    widget.onChanged?.call(next);
    widget.onChangeEnd?.call(next);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = OneUiMotion.reduceMotionOf(context);
    if (_reduceMotion) _visualValue.value = _fraction;
    if ((_isSeekBar || _stepped) && _reduceMotion) _resetSeekThumb();
  }

  @override
  void didUpdateWidget(OneUiSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value ||
        oldWidget.min != widget.min ||
        oldWidget.max != widget.max ||
        oldWidget.style != widget.style ||
        oldWidget.divisions != widget.divisions) {
      if (_animatesSnap &&
          !_reduceMotion &&
          !_dragging &&
          !_pressed &&
          _enabled) {
        _visualValue.animateTo(
          _fraction,
          duration: _snapDuration,
          curve: OneUiMotion.sineInOut90,
        );
      } else {
        _visualValue.value = _fraction;
      }
    }
    if (oldWidget.style != widget.style &&
        (oldWidget.style == OneUiSliderStyle.seekBar ||
            oldWidget.style == OneUiSliderStyle.stepped ||
            _stepped)) {
      _resetSeekThumb();
    }
    if (!_enabled) {
      _visualValue.value = _fraction;
      _pressed = false;
      _dragging = false;
      _previousDragX = null;
      _last = null;
      if (_isSeekBar || _stepped) _resetSeekThumb();
    } else if (_last != null &&
        (oldWidget.value != widget.value ||
            oldWidget.min != widget.min ||
            oldWidget.max != widget.max)) {
      if (_previousDragX != null && widget.value != _last) {
        _dragValue = widget.value;
      }
      _last = widget.value;
    }
  }

  void _resetSeekThumb() {
    _seekTapRelease?.cancel();
    _seekPress.value = _stepped && _pressed ? 1 : 0;
  }

  @override
  void dispose() {
    _seekTapRelease?.cancel();
    _seekPress.dispose();
    _visualValue.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    assert(widget.trackPadding.isNonNegative);
    final colors = OneUiTheme.of(context).colorScheme;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final dark = colors.brightness == Brightness.dark;
    final seekGesture = _isSeekBar || _stepped;
    final highContrast = _stepped && MediaQuery.highContrastOf(context);
    final eagerSelection =
        seekGesture && Scrollable.maybeOf(context, axis: Axis.vertical) == null;
    final duration = OneUiMotion.resolveDuration(context, OneUiMotion.fast);
    final active = _enabled
        ? widget.activeColor ?? colors.primary
        : dark
        ? const Color(0xFF5A5A5D)
        : const Color(0xFFDEDEE1);
    final brightness = widget.style == OneUiSliderStyle.brightness;
    final expandsTrack = !brightness && !_stepped;
    final nominalThumbSize =
        widget.thumbSize ??
        switch (widget.style) {
          OneUiSliderStyle.brightness || OneUiSliderStyle.stepped => 20.0,
          OneUiSliderStyle.seekBar => 13.0,
          _ => 20.0,
        };
    final inactive =
        widget.inactiveColor ??
        (highContrast
            ? colors.component
            : dark
            ? const Color(0x26FCFCFF)
            : const Color(0x1A17171A));
    final thumbColor = dark ? const Color(0xFF010102) : const Color(0xFFFCFCFF);
    final stepColor = !_stepped
        ? null
        : highContrast
        ? colors.onSurface
        : _enabled
        ? (dark ? const Color(0xFF636368) : const Color(0xFFA3A3A7))
        : (dark ? const Color(0xFF77777A) : const Color(0xFFA6A6A9));
    final value = _animatesSnap ? _visualValue.value : _fraction;
    String describe(double v) =>
        '${((v - widget.min) / _range * 100).round()}%';
    return Semantics(
      container: true,
      slider: true,
      enabled: _enabled,
      label: widget.semanticLabel,
      value: describe(widget.value),
      increasedValue: _enabled ? describe(_step(1)) : null,
      decreasedValue: _enabled ? describe(_step(-1)) : null,
      onIncrease: _enabled && widget.value < widget.max
          ? () => _adjust(1)
          : null,
      onDecrease: _enabled && widget.value > widget.min
          ? () => _adjust(-1)
          : null,
      child: FocusableActionDetector(
        enabled: _enabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor: _enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.arrowRight):
              DirectionalFocusIntent(TraversalDirection.right),
          SingleActivator(LogicalKeyboardKey.arrowLeft): DirectionalFocusIntent(
            TraversalDirection.left,
          ),
          SingleActivator(LogicalKeyboardKey.arrowUp): DirectionalFocusIntent(
            TraversalDirection.up,
          ),
          SingleActivator(LogicalKeyboardKey.arrowDown): DirectionalFocusIntent(
            TraversalDirection.down,
          ),
        },
        actions: {
          DirectionalFocusIntent: CallbackAction<DirectionalFocusIntent>(
            onInvoke: (intent) {
              final direction = switch (intent.direction) {
                TraversalDirection.right => rtl ? -1 : 1,
                TraversalDirection.left => rtl ? 1 : -1,
                TraversalDirection.up => 1,
                TraversalDirection.down => -1,
              };
              _adjust(direction);
              return null;
            },
          ),
        },
        child: Opacity(
          opacity: 1,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.hasBoundedWidth
                  ? constraints.maxWidth
                  : 240.0;
              return SizedBox(
                width: width,
                child: Row(
                  children: [
                    if (widget.icon != null) ...[
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: width / 2),
                        child: OneUiIcon(widget.icon!, color: colors.onSurface),
                      ),
                      SizedBox(width: math.min(12.0, width / 4)),
                    ],
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final padding = widget.trackPadding.resolve(
                            Directionality.of(context),
                          );
                          final trackWidth = math.max(
                            0.0,
                            constraints.maxWidth - padding.horizontal,
                          );
                          final thumbSize = math.min(
                            nominalThumbSize,
                            trackWidth,
                          );
                          final inset = _stepped
                              ? math.min(trackWidth, widget.trackHeight) / 2
                              : _isSeekBar
                              ? 0.0
                              : math.min(
                                      trackWidth,
                                      widget.showThumb
                                          ? math.max(
                                              widget.trackHeight,
                                              thumbSize,
                                            )
                                          : widget.trackHeight,
                                    ) /
                                    2;
                          final span = trackWidth - inset * 2;
                          double position(Offset local) {
                            if (span == 0) return widget.value;
                            final fraction =
                                (local.dx - padding.left - inset) / span;
                            return widget.min +
                                (rtl ? 1 - fraction : fraction) * _range;
                          }

                          void update(double position) {
                            final next = _snap(position);
                            if (next != (_last ?? widget.value)) {
                              widget.onChanged?.call(next);
                            }
                            _last = next;
                          }

                          void start(
                            Offset local, {
                            bool grabbedThumb = false,
                          }) {
                            if (_last == null) {
                              widget.onChangeStart?.call(widget.value);
                              _updatePress(true);
                            }
                            if (grabbedThumb) {
                              _last = widget.value;
                            } else {
                              update(position(local));
                            }
                          }

                          void end({bool tap = false}) {
                            final last = _last;
                            if (last == null) return;
                            _last = null;
                            _updatePress(false, tap: tap);
                            widget.onChangeEnd?.call(last);
                          }

                          // Android positions a discrete SeekBar drawable at
                          // whole pixels. Keep the input mapping unrounded.
                          var thumbOffset = span * value;
                          if (seekGesture &&
                              _divisions != null &&
                              value > 0 &&
                              value < 1) {
                            final ratio = MediaQuery.devicePixelRatioOf(
                              context,
                            );
                            thumbOffset = math.min(
                              span,
                              (thumbOffset * ratio).roundToDouble() / ratio,
                            );
                          }
                          final thumbX =
                              inset + (rtl ? span - thumbOffset : thumbOffset);
                          final thumb = Container(
                            width: thumbSize,
                            height: thumbSize,
                            decoration: BoxDecoration(
                              color: seekGesture && _focused
                                  ? Color.alphaBlend(
                                      active.withValues(alpha: .16),
                                      thumbColor,
                                    )
                                  : thumbColor,
                              shape: BoxShape.circle,
                              border: Border.all(color: active, width: 2),
                            ),
                          );
                          return SliderGestureDetector(
                            enabled: _enabled,
                            eagerPress: seekGesture,
                            trackImmediately: eagerSelection,
                            dragStartBehavior: _keepsGrab
                                ? DragStartBehavior.down
                                : DragStartBehavior.start,
                            onTapDown: brightness
                                ? null
                                : (local) {
                                    if (eagerSelection) {
                                      start(local);
                                    } else {
                                      _updatePress(true);
                                    }
                                  },
                            onDragCancel: () {
                              // Wait for an up event to resolve as a tap.
                              // A rejected tap alone may still become a drag.
                              scheduleMicrotask(() {
                                if (!mounted || _dragging) return;
                                if (_last == null) {
                                  _updatePress(false);
                                } else {
                                  end();
                                }
                              });
                            },
                            onTap: (local) {
                              start(local);
                              end(tap: true);
                            },
                            onDragStart: (local) {
                              _dragging = true;
                              if (_animatesSnap) _visualValue.value = _fraction;
                              if (!_keepsGrab) {
                                start(local);
                                return;
                              }
                              final point = position(local);
                              final grabbedThumb =
                                  widget.showThumb &&
                                  span > 0 &&
                                  (point - widget.value).abs() /
                                          _range *
                                          span <=
                                      thumbSize / 2;
                              _previousDragX = local.dx;
                              _dragValue = grabbedThumb ? widget.value : point;
                              start(local, grabbedThumb: grabbedThumb);
                            },
                            onDragUpdate: (local) {
                              final previous = _previousDragX;
                              if (previous == null) {
                                update(position(local));
                                return;
                              }
                              _previousDragX = local.dx;
                              if (span <= 0) return;
                              final delta =
                                  (local.dx - previous) / span * _range;
                              _dragValue += rtl ? -delta : delta;
                              update(_dragValue);
                            },
                            onDragEnd: (_) {
                              if (!_dragging) return;
                              _dragging = false;
                              _previousDragX = null;
                              end();
                            },
                            child: SizedBox(
                              height: math.max(
                                widget.trackHeight,
                                seekGesture ? 48 : 40,
                              ),
                              child: Padding(
                                padding: padding,
                                child: Stack(
                                  clipBehavior: seekGesture
                                      ? Clip.none
                                      : Clip.hardEdge,
                                  alignment: Alignment.center,
                                  children: [
                                    Positioned.fill(
                                      child: TweenAnimationBuilder<double>(
                                        tween: Tween<double>(
                                          end:
                                              expandsTrack &&
                                                  _pressed &&
                                                  !_reduceMotion
                                              ? widget.trackHeight +
                                                    (_isSeekBar ? 10 : 8)
                                              : widget.trackHeight,
                                        ),
                                        duration: expandsTrack && !_reduceMotion
                                            ? _trackDuration
                                            : Duration.zero,
                                        curve: OneUiMotion.sineInOut80,
                                        builder: (context, height, _) =>
                                            CustomPaint(
                                              painter: _TrackPainter(
                                                value,
                                                rtl,
                                                active,
                                                inactive,
                                                height,
                                                inset,
                                                dark
                                                    ? const Color(0x66FFFFFF)
                                                    : const Color(0x4D000000),
                                                _hasNotches ? _divisions : null,
                                                brightness
                                                    ? const Color(0xFFF7C0BD)
                                                    : null,
                                                stepColor: stepColor,
                                              ),
                                            ),
                                      ),
                                    ),
                                    if (_stepped &&
                                        widget.showThumb &&
                                        thumbSize > 0)
                                      Positioned(
                                        left: thumbX - 16,
                                        child: _stepHalo(dark),
                                      ),
                                    if (widget.showThumb && thumbSize > 0)
                                      Positioned(
                                        left: thumbX - thumbSize / 2,
                                        child: _stepped
                                            ? thumb
                                            : _isSeekBar
                                            ? ScaleTransition(
                                                scale: _seekScale,
                                                child: thumb,
                                              )
                                            : AnimatedScale(
                                                scale:
                                                    (_pressed || _focused) &&
                                                        duration !=
                                                            Duration.zero
                                                    ? 1.12
                                                    : 1,
                                                duration: duration,
                                                child: thumb,
                                              ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _StepHaloPainter extends CustomPainter {
  _StepHaloPainter(this.progress, this.pressed, this.releasePhase, this.color)
    : super(repaint: progress);

  final Animation<double> progress;
  final bool pressed;
  final double releasePhase;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (!pressed && t == 0) return;
    final phase = pressed
        ? t
        : releasePhase +
              (1 - t) *
                  _OneUiSliderState._haloExit.inMilliseconds /
                  _OneUiSliderState._haloEnter.inMilliseconds;
    final radius =
        size.shortestSide /
        2 *
        Curves.fastOutSlowIn.transform(phase.clamp(0.0, 1.0));
    canvas.drawCircle(
      size.center(Offset.zero),
      radius,
      Paint()..color = color.withAlpha(pressed ? 27 : (27 * t).round()),
    );
  }

  @override
  bool shouldRepaint(_StepHaloPainter old) =>
      old.progress != progress ||
      old.pressed != pressed ||
      old.releasePhase != releasePhase ||
      old.color != color;
}

class _TrackPainter extends CustomPainter {
  const _TrackPainter(
    this.value,
    this.rtl,
    this.active,
    this.inactive,
    this.height,
    this.inset,
    this.inactiveNotchColor,
    this.notches,
    this.highRangeColor, {
    this.stepColor,
  });
  final double value, height, inset;
  final bool rtl;
  final Color active, inactive, inactiveNotchColor;
  final int? notches;
  final Color? highRangeColor, stepColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final y = size.height / 2;
    final h = height.clamp(0.0, size.height);
    final start = inset;
    final end = size.width - inset;
    final radius = Radius.circular(h / 2);
    const left = 0.0;
    final right = size.width;
    final track = RRect.fromRectAndRadius(
      Rect.fromLTRB(left, y - h / 2, right, y + h / 2),
      radius,
    );
    canvas.drawRRect(track, Paint()..color = inactive);
    canvas.save();
    canvas.clipRRect(track);
    if (highRangeColor case final color?) {
      final edge = size.width * .15;
      canvas.drawRect(
        Rect.fromLTRB(
          rtl ? 0 : right - edge,
          y - h / 2,
          rtl ? edge : right,
          y + h / 2,
        ),
        Paint()..color = color,
      );
    }
    if (stepColor == null && value > 0) {
      final x = start + (end - start) * (rtl ? 1 - value : value);
      final cap = math.max(h / 2, inset);
      final fill = rtl
          ? Rect.fromLTRB(x - cap, y - h / 2, right, y + h / 2)
          : Rect.fromLTRB(left, y - h / 2, x + cap, y + h / 2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(fill, radius),
        Paint()..color = active,
      );
    }
    if (notches case final n?) {
      final dot = Paint();
      final dotRadius = stepColor == null ? 3.0 : math.min(4.0, h / 2);
      for (var i = 0; i <= n; i++) {
        final fraction = i / n;
        final x = start + (end - start) * (rtl ? 1 - fraction : fraction);
        canvas.drawCircle(
          Offset(x, y),
          dotRadius,
          dot
            ..color =
                stepColor ??
                (fraction <= value && value > 0
                    ? const Color(0x66FFFFFF)
                    : inactiveNotchColor),
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TrackPainter oldDelegate) =>
      value != oldDelegate.value ||
      rtl != oldDelegate.rtl ||
      active != oldDelegate.active ||
      inactive != oldDelegate.inactive ||
      height != oldDelegate.height ||
      inset != oldDelegate.inset ||
      inactiveNotchColor != oldDelegate.inactiveNotchColor ||
      notches != oldDelegate.notches ||
      stepColor != oldDelegate.stepColor ||
      highRangeColor != oldDelegate.highRangeColor;
}
