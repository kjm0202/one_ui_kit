import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/foundation.dart';
import 'slider_gesture_detector.dart';

/// The lower and upper values selected by a [OneUiRangeSlider].
@immutable
class OneUiRangeValues {
  /// Creates an ordered pair of endpoints. [start] must be less than or equal
  /// to [end].
  const OneUiRangeValues(this.start, this.end) : assert(start <= end);

  /// Lower endpoint of the interval.
  final double start;

  /// Upper endpoint of the interval.
  final double end;

  @override
  bool operator ==(Object other) =>
      other is OneUiRangeValues && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'OneUiRangeValues($start, $end)';
}

/// Styling for a standard range control or a media trim track.
enum OneUiRangeSliderStyle {
  /// Samsung Health interval with two round thumbs. The default 14dp
  /// track has 21dp from each edge to the nearest thumb center at its limit.
  regular,

  /// Media trimmer with end handles and room for a thumbnail strip.
  trim,
}

/// A controlled slider with two independently adjustable endpoints.
class OneUiRangeSlider extends StatefulWidget {
  /// Creates a controlled range over finite, increasing bounds. Use
  /// [OneUiRangeSliderStyle.trim] to supply a custom [track].
  const OneUiRangeSlider({
    super.key,
    required this.values,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.onChangeStart,
    this.onChangeEnd,
    this.activeColor,
    this.inactiveColor,
    this.style = OneUiRangeSliderStyle.regular,
    this.track,
    double? trackHeight,
    this.startSemanticLabel = 'Lower value',
    this.endSemanticLabel = 'Upper value',
    this.semanticFormatterCallback,
  }) : trackHeight =
           trackHeight ?? (style == OneUiRangeSliderStyle.trim ? 36 : 14),
       assert(
         min > double.negativeInfinity && max < double.infinity && min < max,
       ),
       assert(divisions == null || divisions > 0),
       assert(
         trackHeight == null ||
             (trackHeight > 0 && trackHeight < double.infinity),
       ),
       assert(track == null || style == OneUiRangeSliderStyle.trim);

  /// Current interval, expressed in the same units as [min] and [max].
  final OneUiRangeValues values;

  /// Reports the interval as the user adjusts it. Rebuild with the new
  /// values. A null callback disables the slider.
  final ValueChanged<OneUiRangeValues>? onChanged;

  /// Reports the interval at the start of a user interaction.
  final ValueChanged<OneUiRangeValues>? onChangeStart;

  /// Reports the final interval when the interaction ends. Use this for an
  /// operation that should run once after dragging.
  final ValueChanged<OneUiRangeValues>? onChangeEnd;

  /// Inclusive lower bound for the two endpoints.
  final double min;

  /// Inclusive upper bound for the two endpoints.
  final double max;

  /// Painted lane height in logical pixels. Defaults to the height for
  /// [style].
  final double trackHeight;

  /// Selects the interval slider or media trimmer presentation.
  final OneUiRangeSliderStyle style;

  /// Optional thumbnail strip for the trim style, laid out across the lane.
  final Widget? track;

  /// Number of equal intervals between [min] and [max]. Null allows
  /// continuous values.
  final int? divisions;

  /// Color override for the selected interval when enabled.
  final Color? activeColor;

  /// Color override for the unselected regions of the lane.
  final Color? inactiveColor;

  /// Accessible name for the lower endpoint.
  final String startSemanticLabel;

  /// Accessible name for the upper endpoint.
  final String endSemanticLabel;

  /// Formats an endpoint's value for assistive technology, including a unit
  /// if relevant.
  final String Function(double)? semanticFormatterCallback;

  @override
  State<OneUiRangeSlider> createState() => _OneUiRangeSliderState();
}

enum _Thumb { start, end }

class _StepRangeThumbIntent extends Intent {
  const _StepRangeThumbIntent(this.direction);

  final int direction;
}

class _OneUiRangeSliderState extends State<OneUiRangeSlider> {
  static const _thumbSize = 20.0;
  static const _touchTarget = 44.0;

  OneUiRangeValues? _gestureValues;
  _Thumb? _activeThumb, _focusedThumb;
  late double _dragPosition;
  double? _previousDragX;

  bool get _enabled => widget.onChanged != null;
  bool get _isTrim => widget.style == OneUiRangeSliderStyle.trim;
  double get _range => widget.max - widget.min;

  double _snap(double value) {
    final fraction = ((value - widget.min) / _range).clamp(0.0, 1.0);
    final divisions = widget.divisions;
    final snapped = divisions == null
        ? fraction
        : (fraction * divisions).round() / divisions;
    return lerpDouble(widget.min, widget.max, snapped)!;
  }

  OneUiRangeValues _setThumb(
    OneUiRangeValues values,
    _Thumb thumb,
    double value,
  ) => switch (thumb) {
    _Thumb.start => OneUiRangeValues(math.min(value, values.end), values.end),
    _Thumb.end => OneUiRangeValues(values.start, math.max(value, values.start)),
  };

  double _valueOf(OneUiRangeValues values, _Thumb thumb) =>
      thumb == _Thumb.start ? values.start : values.end;

  OneUiRangeValues _stepped(_Thumb thumb, int direction) => _setThumb(
    widget.values,
    thumb,
    _snap(
      _valueOf(widget.values, thumb) +
          direction * _range / (widget.divisions ?? 20),
    ),
  );

  void _adjust(_Thumb thumb, int direction) {
    if (!_enabled) return;
    final current = widget.values;
    final next = _stepped(thumb, direction);
    if (next == current) return;
    widget.onChangeStart?.call(current);
    widget.onChanged?.call(next);
    widget.onChangeEnd?.call(next);
  }

  _Thumb _nearest(double position) {
    final lowerDistance = (position - widget.values.start).abs();
    final upperDistance = (position - widget.values.end).abs();
    return lowerDistance < upperDistance ? _Thumb.start : _Thumb.end;
  }

  void _startGesture(double position, {double? dragHitRange}) {
    final values = widget.values;
    final nearer = _nearest(position);
    final thumbValue = _valueOf(values, nearer);
    final grabbed =
        dragHitRange != null && (thumbValue - position).abs() <= dragHitRange;
    setState(() {
      _gestureValues = values;
      _dragPosition = grabbed ? thumbValue : position;
      _activeThumb = values.start == values.end ? null : nearer;
    });
    widget.onChangeStart?.call(values);
    if (!grabbed) _updateGesture(position);
  }

  void _updateGesture(double position) {
    final values = _gestureValues;
    if (values == null) return;
    final snapped = _snap(position);
    var thumb = _activeThumb;
    if (thumb == null) {
      if (position == values.start) return;
      thumb = position < values.start ? _Thumb.start : _Thumb.end;
    }
    final next = _setThumb(values, thumb, snapped);
    // Coincident handles stay uncommitted until a direction can change a value.
    if (next == values) return;
    setState(() {
      _activeThumb = thumb;
      _gestureValues = next;
    });
    widget.onChanged?.call(next);
  }

  void _endGesture() {
    _previousDragX = null;
    final values = _gestureValues;
    if (values == null && _activeThumb == null) return;
    setState(() {
      _gestureValues = null;
      _activeThumb = null;
    });
    if (values != null) widget.onChangeEnd?.call(values);
  }

  @override
  void didUpdateWidget(OneUiRangeSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled) {
      _gestureValues = null;
      _activeThumb = null;
      _previousDragX = null;
    } else if (_gestureValues != null &&
        (oldWidget.values != widget.values ||
            oldWidget.min != widget.min ||
            oldWidget.max != widget.max)) {
      final thumb = _activeThumb;
      if (thumb == null) {
        final nearer = _nearest(_dragPosition);
        _dragPosition = _valueOf(widget.values, nearer);
        if (widget.values.start != widget.values.end) _activeThumb = nearer;
      } else if (_valueOf(_gestureValues!, thumb) !=
              _valueOf(widget.values, thumb) ||
          oldWidget.min != widget.min ||
          oldWidget.max != widget.max) {
        // Rebase only for external corrections. Ordinary controlled updates
        // must retain any movement smaller than a step.
        _dragPosition = _valueOf(widget.values, thumb);
      }
      _gestureValues = widget.values;
    }
  }

  String _describe(double value) =>
      widget.semanticFormatterCallback?.call(value) ??
      '${((value - widget.min) / _range * 100).round()}%';

  Widget _thumb(
    _Thumb thumb, {
    required bool rtl,
    required Color activeColor,
    required OneUiColorScheme colors,
    required Duration duration,
  }) {
    // Health's tracker_sport_fcfcff_010102 has no night override.
    final thumbFill =
        colors.brightness == Brightness.dark &&
            MediaQuery.highContrastOf(context)
        ? const Color(0xFF010102)
        : const Color(0xFFFCFCFF);
    final current = _valueOf(widget.values, thumb);
    final increased = _valueOf(_stepped(thumb, 1), thumb);
    final decreased = _valueOf(_stepped(thumb, -1), thumb);
    final position = thumb.index.toDouble();
    final leftHandle = (thumb == _Thumb.start) != rtl;
    return FocusTraversalOrder(
      order: NumericFocusOrder(position),
      child: Semantics(
        container: true,
        sortKey: OrdinalSortKey(position),
        slider: true,
        enabled: _enabled,
        label: thumb == _Thumb.start
            ? widget.startSemanticLabel
            : widget.endSemanticLabel,
        value: _describe(current),
        increasedValue: _enabled && increased != current
            ? _describe(increased)
            : null,
        decreasedValue: _enabled && decreased != current
            ? _describe(decreased)
            : null,
        onIncrease: _enabled && increased != current
            ? () => _adjust(thumb, 1)
            : null,
        onDecrease: _enabled && decreased != current
            ? () => _adjust(thumb, -1)
            : null,
        child: FocusableActionDetector(
          enabled: _enabled,
          onShowFocusHighlight: (visible) {
            if (!mounted || (!visible && _focusedThumb != thumb)) return;
            setState(() => _focusedThumb = visible ? thumb : null);
          },
          shortcuts: {
            const SingleActivator(LogicalKeyboardKey.arrowRight):
                _StepRangeThumbIntent(rtl ? -1 : 1),
            const SingleActivator(LogicalKeyboardKey.arrowLeft):
                _StepRangeThumbIntent(rtl ? 1 : -1),
            const SingleActivator(LogicalKeyboardKey.arrowUp):
                const _StepRangeThumbIntent(1),
            const SingleActivator(LogicalKeyboardKey.arrowDown):
                const _StepRangeThumbIntent(-1),
          },
          actions: {
            _StepRangeThumbIntent: CallbackAction<_StepRangeThumbIntent>(
              onInvoke: (intent) => _adjust(thumb, intent.direction),
            ),
          },
          child: Center(
            child: AnimatedScale(
              scale:
                  _isTrim &&
                      (_activeThumb == thumb || _focusedThumb == thumb) &&
                      duration != Duration.zero
                  ? 1.12
                  : 1,
              duration: duration,
              child: _isTrim
                  ? Container(
                      width: 16,
                      height: widget.trackHeight,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: activeColor,
                        borderRadius: BorderRadius.horizontal(
                          left: Radius.circular(leftHandle ? 4 : 0),
                          right: Radius.circular(leftHandle ? 0 : 4),
                        ),
                      ),
                      child: Container(
                        width: 2,
                        height: math.min(14, widget.trackHeight * .28),
                        decoration: BoxDecoration(
                          color: activeColor.computeLuminance() > .5
                              ? const Color(0xFF6D6D70)
                              : colors.onPrimary,
                          borderRadius: OneUiRadius.pillBorder,
                        ),
                      ),
                    )
                  : DecoratedBox(
                      decoration: BoxDecoration(
                        color: _focusedThumb == thumb
                            ? Color.alphaBlend(
                                activeColor.withValues(alpha: .16),
                                thumbFill,
                              )
                            : thumbFill,
                        border: Border.all(color: activeColor, width: 2),
                        shape: BoxShape.circle,
                      ),
                      child: const SizedBox.square(dimension: _thumbSize),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _track({
    required double width,
    required double start,
    required double end,
    required Color active,
    required Color inactive,
  }) {
    final left = math.min(start, end);
    final right = math.max(start, end);
    final height = widget.trackHeight;
    final mask = const Color(0xFF000000).withValues(alpha: .48);
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: _isTrim ? OneUiRadius.xsBorder : OneUiRadius.pillBorder,
        child: SizedBox(
          width: width,
          height: height,
          child: ColoredBox(
            color: inactive,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ?widget.track,
                if (_isTrim) ...[
                  Positioned(
                    left: 0,
                    width: left,
                    top: 0,
                    bottom: 0,
                    child: ColoredBox(color: mask),
                  ),
                  Positioned(
                    left: right,
                    right: 0,
                    top: 0,
                    bottom: 0,
                    child: ColoredBox(color: mask),
                  ),
                ] else
                  Positioned(
                    left: left - height / 2,
                    width: right - left + height,
                    top: 0,
                    bottom: 0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: active,
                        borderRadius: OneUiRadius.pillBorder,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    assert(
      widget.values.start >= widget.min && widget.values.end <= widget.max,
    );
    final colors = OneUiTheme.of(context).colorScheme;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final dark = colors.brightness == Brightness.dark;
    final active = !_enabled && !_isTrim
        ? (dark ? const Color(0xFF5A5A5D) : const Color(0xFFDEDEE1))
        : widget.activeColor ?? (_isTrim ? OneUiColors.white : colors.primary);
    final inactive =
        widget.inactiveColor ??
        (_isTrim
            ? colors.component
            : !MediaQuery.highContrastOf(context)
            ? const Color(0xFFC9C9CC)
            : dark
            ? const Color(0x26FCFCFF)
            : const Color(0x1A17171A));
    final duration = OneUiMotion.resolveDuration(context, OneUiMotion.fast);

    return FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: Opacity(
        opacity: _enabled || !_isTrim ? 1 : .4,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.hasBoundedWidth
                ? constraints.maxWidth
                : 240.0;
            // BaseSlider adds half the excess over its 4dp reference track
            // to mtrl_slider_track_side_padding. Rounded ends extend past
            // the end centers by the radius of the track, not the thumb.
            final inset = math.min(
              width / 2,
              _isTrim
                  ? 8.0
                  : 16.0 + math.max(0.0, (widget.trackHeight - 4) / 2),
            );
            final trackInset = _isTrim
                ? 0.0
                : math.max(0.0, inset - widget.trackHeight / 2);
            final span = width - 2 * inset;
            final targetWidth = math.min(width, _touchTarget);
            double physical(double value) {
              final fraction = (value - widget.min) / _range;
              return inset + span * (rtl ? 1 - fraction : fraction);
            }

            double logical(Offset position) {
              if (span <= 0) return widget.values.start;
              final fraction = (position.dx - inset) / span;
              return widget.min + _range * (rtl ? 1 - fraction : fraction);
            }

            final start = physical(widget.values.start);
            final end = physical(widget.values.end);
            return SliderGestureDetector(
              enabled: _enabled,
              dragStartBehavior: DragStartBehavior.down,
              onTapDown: (local) {
                // Preview a held handle without committing a value. The list
                // can still win a vertical drag, or the handles may coincide.
                if (span <= 0 || start == end) return;
                final thumb = _nearest(logical(local));
                final center = thumb == _Thumb.start ? start : end;
                if ((local.dx - center).abs() <= targetWidth / 2) {
                  setState(() => _activeThumb = thumb);
                }
              },
              onDragCancel: _endGesture,
              onTap: (local) {
                if (span <= 0) return;
                _startGesture(logical(local));
                _endGesture();
              },
              onDragStart: (local) {
                if (span <= 0) return;
                _previousDragX = local.dx;
                _startGesture(
                  logical(local),
                  dragHitRange: _range * targetWidth / 2 / span,
                );
              },
              onDragUpdate: (local) {
                final previous = _previousDragX;
                if (previous == null) return;
                _previousDragX = local.dx;
                if (span <= 0) return;
                final delta = (local.dx - previous) / span * _range;
                _dragPosition += rtl ? -delta : delta;
                _updateGesture(_dragPosition);
              },
              onDragEnd: (_) => _endGesture(),
              child: SizedBox(
                width: width,
                height: math.max(48, widget.trackHeight),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    _track(
                      width: width - 2 * trackInset,
                      start: start - trackInset,
                      end: end - trackInset,
                      active: active,
                      inactive: inactive,
                    ),
                    for (final thumb in _Thumb.values)
                      Positioned(
                        left:
                            (thumb == _Thumb.start ? start : end) -
                            targetWidth / 2,
                        width: targetWidth,
                        height: _isTrim
                            ? math.max(_touchTarget, widget.trackHeight)
                            : _touchTarget,
                        child: _thumb(
                          thumb,
                          rtl: rtl,
                          activeColor: active,
                          colors: colors,
                          duration: duration,
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
