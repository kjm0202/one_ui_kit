import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/physics.dart' show SpringSimulation;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../app/one_ui_fling.dart' show OneUiFling;
import '../foundation/foundation.dart';
import '../overlays/dialog_actions.dart';
import 'picker_dialog.dart';
import 'spinner_layout.dart';

/// A time of day without a date, time zone, or Material dependency.
@immutable
class OneUiTimeOfDay {
  /// Creates a wall-clock time from a 24-hour [hour] and a [minute], without
  /// a date or time zone.
  const OneUiTimeOfDay({required this.hour, required this.minute})
    : assert(hour >= 0 && hour < 24),
      assert(minute >= 0 && minute < 60);

  /// Hour counted from midnight, from zero to 23.
  final int hour;

  /// Minute within the hour, from zero to 59.
  final int minute;

  /// Hour from 1 to 12 for display with an AM or PM label.
  int get hourOfPeriod => hour % 12 == 0 ? 12 : hour % 12;

  /// Whether the time is at or after noon.
  bool get isPm => hour >= 12;

  /// Creates a time with either component replaced, preserving the omitted
  /// component.
  OneUiTimeOfDay replacing({int? hour, int? minute}) =>
      OneUiTimeOfDay(hour: hour ?? this.hour, minute: minute ?? this.minute);

  /// Formats as `HH:mm` in 24-hour mode or `h:mm AM/PM` in 12-hour mode. This
  /// uses English period labels.
  String format({bool use24HourFormat = false}) {
    final m = minute.toString().padLeft(2, '0');
    if (use24HourFormat) return '${hour.toString().padLeft(2, '0')}:$m';
    return '$hourOfPeriod:$m ${isPm ? 'PM' : 'AM'}';
  }

  @override
  bool operator ==(Object other) =>
      other is OneUiTimeOfDay && hour == other.hour && minute == other.minute;

  @override
  int get hashCode => Object.hash(hour, minute);

  @override
  String toString() => format(use24HourFormat: true);
}

/// The projection used to display the items of a [OneUiWheelPicker].
enum OneUiWheelPickerStyle {
  /// Curves items away from the center and reduces their opacity.
  cylindrical,

  /// Keeps items on a nearly planar surface and uses their text style opacity.
  flat,
}

/// A snapping, optionally looping text wheel. The selected index is zero-based.
class OneUiWheelPicker extends StatefulWidget {
  /// Creates a snapping wheel for a nonempty list of labels. [initialIndex]
  /// must be a valid index into [items].
  const OneUiWheelPicker({
    super.key,
    required this.items,
    this.initialIndex = 0,
    this.onSelectedItemChanged,
    this.looping = false,
    this.itemExtent = 76,
    this.height = 228,
    this.selectedTextStyle,
    this.unselectedTextStyle,
    this.semanticLabel,
    this.hapticFeedback = true,
    this.style = OneUiWheelPickerStyle.cylindrical,
  }) : _alarm = false,
       assert(items.length > 0),
       assert(initialIndex >= 0 && initialIndex < items.length),
       assert(itemExtent > 0),
       assert(height > 0);

  const OneUiWheelPicker._alarm({
    super.key,
    required this.items,
    required this.initialIndex,
    required this.onSelectedItemChanged,
    required this.looping,
    required this.itemExtent,
    required this.height,
    required this.selectedTextStyle,
    required this.semanticLabel,
  }) : _alarm = true,
       unselectedTextStyle = null,
       hapticFeedback = true,
       style = OneUiWheelPickerStyle.flat;

  final bool _alarm;

  /// Labels in scroll order. The list is repeated when [looping] is enabled.
  final List<String> items;

  /// Zero-based index of the initial selection. A changed index moves the
  /// wheel to that item.
  final int initialIndex;

  /// Reports the selected index into [items], including when the looping
  /// wheel wraps.
  final ValueChanged<int>? onSelectedItemChanged;

  /// Repeats the item list at either end of the wheel.
  final bool looping;

  /// Height of each item in logical pixels.
  final double itemExtent;

  /// Preferred height of the wheel's visible viewport, in logical pixels.
  final double height;

  /// Optional override for the centered label's text style.
  final TextStyle? selectedTextStyle;

  /// Optional override for the labels outside the center.
  final TextStyle? unselectedTextStyle;

  /// Accessible name for the value being selected, such as Hour.
  final String? semanticLabel;

  /// Requests platform selection feedback when the selected item changes.
  final bool hapticFeedback;

  /// Controls wheel projection and the appearance of neighboring labels.
  final OneUiWheelPickerStyle style;

  @override
  State<OneUiWheelPicker> createState() => _OneUiWheelPickerState();
}

class _OneUiWheelPickerState extends State<OneUiWheelPicker>
    with SingleTickerProviderStateMixin {
  static const _colorTime = Duration(milliseconds: 200);
  static const _colorDelay = Duration(milliseconds: 100);
  static const _alarmAccent = Color(0xFF5F5EE5);

  late int _centerItem = widget.initialIndex;
  int get _selected => _centerItem % widget.items.length;
  late final _controller = FixedExtentScrollController(
    initialItem: _selected,
    keepScrollOffset: false,
  );
  int? _pendingItem;
  final _focus = FocusNode();
  AnimationController? _alarmColor;
  Timer? _fadeDelay;
  bool _dragging = false;
  bool _flinging = false;

  double get _stride =>
      widget._alarm ? widget.itemExtent * (242 / 229) : widget.itemExtent;

  AnimationController get _fade =>
      _alarmColor ??= AnimationController(vsync: this, duration: _colorTime);

  void _beginColor() {
    _fadeDelay?.cancel();
    _flinging = false;
    if (!OneUiMotion.reduceMotionOf(context)) _fade.forward();
  }

  void _beginFling(double settleTime) {
    if (!_dragging) return;
    _flinging = true;
    _fadeDelay?.cancel();
    final delay = Duration(milliseconds: (settleTime * 1000).round());
    _fadeDelay = Timer(delay + _colorDelay, () => _fade.reverse());
  }

  void _endColor() {
    if (_flinging ||
        _alarmColor == null ||
        !_fade.isAnimating && _fade.value == 0) {
      return;
    }
    _fadeDelay?.cancel();
    _fadeDelay = Timer(_colorDelay, () => _fade.reverse());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_alarmColor != null && OneUiMotion.reduceMotionOf(context)) {
      _fadeDelay?.cancel();
      _fade.value = 0;
    }
  }

  @override
  void didUpdateWidget(covariant OneUiWheelPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    final itemsChanged =
        widget.looping != oldWidget.looping ||
        widget.items.length != oldWidget.items.length;
    final extentChanged =
        widget.itemExtent != oldWidget.itemExtent ||
        widget._alarm != oldWidget._alarm;
    final externalSelection =
        widget.initialIndex != oldWidget.initialIndex &&
        widget.initialIndex != _selected;
    if (!itemsChanged && !extentChanged && !externalSelection) return;
    var target = itemsChanged || externalSelection
        ? widget.initialIndex
        : _selected;
    if (widget.looping && _controller.hasClients) {
      final current = _controller.selectedItem;
      final length = widget.items.length;
      final cycle = ((current - target) / length).round();
      target += cycle * length;
    }
    if (_pendingItem == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _controller.hasClients) {
          _controller.jumpToItem(_pendingItem!);
        }
        _pendingItem = null;
      });
    }
    _pendingItem = target;
    _centerItem = target;
  }

  @override
  void dispose() {
    _fadeDelay?.cancel();
    _alarmColor?.dispose();
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _changed(int item) {
    if (_pendingItem != null || _centerItem == item) return;
    final index = item % widget.items.length;
    final changedSelection = _selected != index;
    setState(() => _centerItem = item);
    if (!changedSelection) return;
    if (widget.hapticFeedback) HapticFeedback.selectionClick();
    widget.onSelectedItemChanged?.call(index);
  }

  void _moveTo(int target) {
    if (!_controller.hasClients) return;
    final index = widget.looping
        ? target
        : target.clamp(0, widget.items.length - 1);
    if (OneUiMotion.reduceMotionOf(context)) {
      _controller.jumpToItem(index);
    } else {
      final movement = _controller.animateToItem(
        index,
        duration: widget._alarm
            ? const Duration(milliseconds: 500)
            : OneUiMotion.normal,
        curve: widget._alarm ? const _AlarmTapCurve() : OneUiMotion.standard,
      );
      if (widget._alarm) {
        _beginColor();
        unawaited(
          movement.whenComplete(() {
            if (mounted && !_dragging) _endColor();
          }),
        );
      }
    }
  }

  void _step(int delta) {
    if (_controller.hasClients) _moveTo(_controller.selectedItem + delta);
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final selectedStyle = theme.textTheme.body
        .copyWith(
          fontSize: 42,
          fontWeight: FontWeight.w500,
          color: colors.onSurface,
          fontFeatures: const [FontFeature.tabularFigures()],
        )
        .merge(widget.selectedTextStyle);
    final unselectedStyle = selectedStyle
        .copyWith(color: colors.onSurfaceVariant, fontWeight: FontWeight.w400)
        .merge(widget.unselectedTextStyle);
    final alarmBaseline = theme.fontFamily == OneUiTypography.defaultFontFamily
        ? 6.5
        : 5.0;
    final duration = OneUiMotion.resolveDuration(context, OneUiMotion.fast);
    Widget buildItem(BuildContext context, int item) {
      final index = item % widget.items.length;
      final active = item == _centerItem;
      return Semantics(
        selected: active,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            _focus.requestFocus();
            _moveTo(item);
          },
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: widget._alarm
                  ? Transform.translate(
                      offset: Offset(
                        0,
                        alarmBaseline / 229 * widget.itemExtent,
                      ),
                      child: Text(
                        widget.items[index],
                        maxLines: 1,
                        style: selectedStyle,
                      ),
                    )
                  : AnimatedDefaultTextStyle(
                      duration: duration,
                      style: active ? selectedStyle : unselectedStyle,
                      child: Text(widget.items[index], maxLines: 1),
                    ),
            ),
          ),
        ),
      );
    }

    final flat = widget.style == OneUiWheelPickerStyle.flat;
    final wheel = ListWheelScrollView.useDelegate(
      controller: _controller,
      physics: widget._alarm
          ? _AlarmWheelPhysics(
              itemExtent: _stride,
              reduceMotion: OneUiMotion.reduceMotionOf(context),
              onFling: _beginFling,
            )
          : const FixedExtentScrollPhysics(),
      itemExtent: _stride,
      diameterRatio: flat ? 30 : 2.5,
      perspective: flat ? .00001 : .001,
      overAndUnderCenterOpacity: flat ? 1 : .5,
      onSelectedItemChanged: _changed,
      childDelegate: ListWheelChildBuilderDelegate(
        childCount: widget.looping ? null : widget.items.length,
        builder: buildItem,
      ),
    );

    return Focus(
      focusNode: _focus,
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent || event is KeyRepeatEvent) {
          if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
            _step(-1);
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
            _step(1);
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Semantics(
        label: widget.semanticLabel,
        value: widget.items[_selected],
        increasedValue: widget.items[(_selected + 1) % widget.items.length],
        decreasedValue: widget.items[(_selected - 1) % widget.items.length],
        onIncrease: widget.looping || _selected < widget.items.length - 1
            ? () => _step(1)
            : null,
        onDecrease: widget.looping || _selected > 0 ? () => _step(-1) : null,
        child: SizedBox(
          height: widget.height,
          child: NotificationListener<ScrollStartNotification>(
            onNotification: (notification) {
              if (notification.depth == 0 && notification.dragDetails != null) {
                _focus.requestFocus();
              }
              return false;
            },
            child: widget._alarm ? _paintAlarmWheel(wheel, colors) : wheel,
          ),
        ),
      ),
    );
  }

  Color _alarmActiveColor(Color idle, double progress) {
    if (progress == 0) return idle;
    if (progress == 1) return _alarmAccent;
    // The Android number picker interpolates RGB in linear light.
    double channel(double from, double to) {
      const gamma = 2.2;
      final linear =
          math.pow(from, gamma) * (1 - progress) +
          math.pow(to, gamma) * progress;
      return math.pow(linear, 1 / gamma).toDouble();
    }

    return Color.from(
      alpha: idle.a + (_alarmAccent.a - idle.a) * progress,
      red: channel(idle.r, _alarmAccent.r),
      green: channel(idle.g, _alarmAccent.g),
      blue: channel(idle.b, _alarmAccent.b),
    );
  }

  Widget _paintAlarmWheel(Widget wheel, OneUiColorScheme colors) {
    final idle = colors.brightness == Brightness.light
        ? OneUiColors.darkBackground
        : colors.onSurface;
    final background = colors.background;
    final upperIdle = Color.lerp(
      background,
      Color.lerp(idle, _alarmAccent, .28),
      .20,
    )!;
    final edge = (1 - _stride / widget.height) / 2;
    return Listener(
      onPointerDown: (_) => _beginColor(),
      onPointerUp: (_) => _endColor(),
      onPointerCancel: (_) => _endColor(),
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification is ScrollStartNotification &&
              notification.dragDetails != null) {
            _dragging = true;
          } else if (notification is ScrollEndNotification) {
            _dragging = false;
            if (_flinging) {
              _flinging = false;
              if (_fadeDelay?.isActive ?? false) _endColor();
            }
          }
          return false;
        },
        child: AnimatedBuilder(
          animation: _fade,
          child: wheel,
          builder: (context, child) {
            final active = _alarmActiveColor(idle, _fade.value);
            final opacity = .20 + .22 * _fade.value;
            final faded = Color.lerp(background, active, opacity)!;
            final above = colors.brightness == Brightness.light
                ? Color.lerp(upperIdle, faded, _fade.value)!
                : faded;
            return ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) => LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [above, above, active, active, faded, faded],
                stops: [0, edge, edge, 1 - edge, 1 - edge, 1],
              ).createShader(bounds),
              child: child,
            );
          },
        ),
      ),
    );
  }
}

class _AlarmTapCurve extends Curve {
  const _AlarmTapCurve();

  static final _normalization = 1 / _viscousProgress(1);

  static double _viscousProgress(double time) {
    final progress = time * 8;
    if (progress < 1) return progress - 1 + math.exp(-progress);
    final start = 1 / math.e;
    return start + (1 - math.exp(1 - progress)) * (1 - start);
  }

  @override
  double transformInternal(double t) => _viscousProgress(t) * _normalization;
}

class _AlarmWheelPhysics extends FixedExtentScrollPhysics {
  const _AlarmWheelPhysics({
    super.parent,
    required this.itemExtent,
    required this.reduceMotion,
    required this.onFling,
  });

  final double itemExtent;
  final bool reduceMotion;
  final ValueChanged<double> onFling;

  // Galaxy S25 at 3 physical pixels per logical pixel.
  static const _flingThreshold = 1700 / 3;

  @override
  _AlarmWheelPhysics applyTo(ScrollPhysics? ancestor) => _AlarmWheelPhysics(
    parent: buildParent(ancestor),
    itemExtent: itemExtent,
    reduceMotion: reduceMotion,
    onFling: onFling,
  );

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    final ratio = position.devicePixelRatio;
    final physicalOffset =
        super.applyPhysicsToUserOffset(position, offset) * ratio;
    // Allow a small error on short updates when resampling Android motion.
    final tolerance = offset.abs() <= 2 ? .2 : 0.0;
    return (physicalOffset.abs() + tolerance).floorToDouble() *
        physicalOffset.sign /
        ratio;
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (!reduceMotion && velocity.abs() > _flingThreshold) {
      final simulation = _fling(position, velocity);
      if (simulation != null) onFling(simulation.settleTime);
      return simulation;
    }
    final target = ((position.pixels / itemExtent).round() * itemExtent).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((target - position.pixels).abs() < 1e-6) return null;
    return _AlarmWheelSnap(position.pixels, target, reduceMotion ? .001 : .3);
  }

  _AlarmWheelFling? _fling(ScrollMetrics position, double velocity) {
    final direction = velocity.sign;
    final speed = math.min(velocity.abs(), 2000.0);
    final travel = OneUiFling(
      ClampingScrollSimulation(position: 0, velocity: speed),
    ).x(double.infinity);
    final release = position.pixels * direction / itemExtent;
    // The S25 wheel slows near release. Flutter usually advances farther,
    // so a release just past a row may still be on the preceding row on the
    // device. Blend only after crossing the row.
    final wholeRows = release.floor();
    final phase = release - wholeRows;
    final crossed = wholeRows - (1 - phase / .15).clamp(0.0, 1.0);
    // The median visible lead was about 1/8 of a row in mirrored gestures.
    // Projecting twice the offset doubles that to 1/4 of a row. Ramp the
    // correction up from zero between the snap threshold and twice its speed.
    final excess = (speed / _flingThreshold - 1).clamp(0.0, 1.0);
    final lead = .25 * excess * excess;
    // The SESL projection adds the current offset twice, including a half-row
    // origin. Subtract one signed row to account for that origin.
    final projected = 2 * release - crossed + travel / itemExtent - direction;
    final row = math.max(wholeRows + 1, (projected - lead).round());
    final target = (direction * row * itemExtent).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((target - position.pixels) * direction <= 0) return null;
    return _AlarmWheelFling(
      position.pixels,
      target,
      speed * direction,
      position.devicePixelRatio,
    );
  }
}

class _AlarmWheelFling extends Simulation {
  _AlarmWheelFling(double from, double to, double velocity, double pixelRatio)
    : _spring = SpringSimulation(_description, from, to, velocity) {
    // Settle when movement falls under half a physical pixel per 120 Hz tick.
    final settleVelocity = 60 / pixelRatio;
    var lower = 0.0;
    var upper = 6.0;
    for (var i = 0; i < 16; i++) {
      final time = (lower + upper) / 2;
      if (_springVelocity(time) * velocity.sign > settleVelocity) {
        lower = time;
      } else {
        upper = time;
      }
    }
    settleTime = upper;
    _snap = _AlarmWheelSnap(_spring.x(_springTime(settleTime)), to, .3);
  }

  static final _description = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 7,
    ratio: .99,
  );

  final SpringSimulation _spring;
  late final double settleTime;
  late final _AlarmWheelSnap _snap;

  // Approximate Clock's release with a time shift capped at two 120 Hz frames.
  // Keep the initial finger velocity and avoid a pause at the handoff.
  // The derivative starts at 1, dips to about .85, then returns to 1.
  static const _lag = 2 / 120;
  static const _response = 5 / 120;

  static double _springTime(double time) {
    final u = time / _response;
    return time - _lag * (1 - (1 + u) * math.exp(-u));
  }

  double _springVelocity(double time) {
    final u = time / _response;
    final rate = 1 - _lag / _response * u * math.exp(-u);
    return _spring.dx(_springTime(time)) * rate;
  }

  @override
  double x(double time) => time < settleTime
      ? _spring.x(_springTime(time))
      : _snap.x(time - settleTime);

  @override
  double dx(double time) =>
      time < settleTime ? _springVelocity(time) : _snap.dx(time - settleTime);

  @override
  bool isDone(double time) => _snap.isDone(time - settleTime);
}

class _AlarmWheelSnap extends Simulation {
  _AlarmWheelSnap(this.from, this.to, this.duration);

  static const _curve = Cubic(.4, 0, .3, 1);
  final double from, to, duration;

  @override
  double x(double time) =>
      from + (to - from) * _curve.transform((time / duration).clamp(0.0, 1.0));

  @override
  double dx(double time) => (x(time + .001) - x(time - .001)) / .002;

  @override
  bool isDone(double time) => time >= duration;
}

/// Typography and row spacing for a wheel-based time picker.
enum OneUiTimePickerStyle {
  /// Large standalone digits and smaller neighboring values.
  standard,

  /// Compact wheels used by Samsung's SESL time picker dialog.
  sesl,
}

/// A One UI wheel-based time picker with 12- and 24-hour modes.
///
/// Minutes not aligned to [minuteInterval] are rounded down to the nearest
/// available minute. Intervals between 1 and 60 are supported.
class OneUiTimePicker extends StatefulWidget {
  /// Creates an inline time wheel. Turn off [showActions] to use it as a
  /// standalone control driven by [onTimeChanged].
  const OneUiTimePicker({
    super.key,
    required this.initialTime,
    this.style = OneUiTimePickerStyle.standard,
    this.use24HourFormat = false,
    this.minuteInterval = 1,
    this.onTimeChanged,
    this.onCancel,
    this.onDone,
    this.showActions = true,
    this.periodOnLeft = false,
    this.showSelectionOverlay = false,
    this.cancelLabel = 'Cancel',
    this.doneLabel = 'Done',
    this.title,
  }) : _alarm = false,
       assert(minuteInterval >= 1 && minuteInterval <= 60);

  /// A 24-hour Clock alarm wheel with the measured S25 column geometry.
  /// The wheels sit directly on the screen background, above the options card.
  const OneUiTimePicker.alarm({
    super.key,
    required this.initialTime,
    this.minuteInterval = 1,
    this.onTimeChanged,
  }) : style = OneUiTimePickerStyle.standard,
       use24HourFormat = true,
       onCancel = null,
       onDone = null,
       showActions = false,
       periodOnLeft = false,
       showSelectionOverlay = false,
       cancelLabel = 'Cancel',
       doneLabel = 'Done',
       title = null,
       _alarm = true,
       assert(minuteInterval >= 1 && minuteInterval <= 60);

  final bool _alarm;

  /// The alarm constructor uses the Clock app’s dedicated wheel geometry.
  final OneUiTimePickerStyle style;

  /// Time used to initialize the wheels. A changed value resets the
  /// selection.
  final OneUiTimeOfDay initialTime;

  /// Shows hours from 00 to 23 and hides the AM/PM wheel. Returned times
  /// always use a 24-hour hour field.
  final bool use24HourFormat;

  /// Distance between available minutes, from 1 to 60. A selection between
  /// stops is rounded down.
  final int minuteInterval;

  /// Reports the time when the user moves a wheel.
  final ValueChanged<OneUiTimeOfDay>? onTimeChanged;

  /// Enables and handles the cancel action in the inline footer.
  final VoidCallback? onCancel;

  /// Enables the confirmation action and receives the current time.
  final ValueChanged<OneUiTimeOfDay>? onDone;

  /// Shows the footer with cancel and confirmation actions.
  final bool showActions;

  /// Places the period wheel before the hour wheel in 12-hour mode.
  final bool periodOnLeft;

  /// Draws a rounded selection background behind the wheel's central row.
  final bool showSelectionOverlay;

  /// Visible cancel action label.
  final String cancelLabel;

  /// Visible confirmation action label.
  final String doneLabel;

  /// Optional title displayed above the wheels.
  final String? title;

  @override
  State<OneUiTimePicker> createState() => _OneUiTimePickerState();
}

class _OneUiTimePickerState extends State<OneUiTimePicker> {
  late OneUiTimeOfDay _time = _normalize(widget.initialTime);

  OneUiTimeOfDay _normalize(OneUiTimeOfDay time) => time.replacing(
    minute: time.minute ~/ widget.minuteInterval * widget.minuteInterval,
  );

  @override
  void didUpdateWidget(covariant OneUiTimePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTime != oldWidget.initialTime) {
      _time = _normalize(widget.initialTime);
    } else if (widget.minuteInterval != oldWidget.minuteInterval) {
      _time = _normalize(_time);
    }
  }

  void _update(OneUiTimeOfDay time) {
    if (_time == time) return;
    setState(() => _time = time);
    widget.onTimeChanged?.call(time);
  }

  @override
  Widget build(BuildContext context) {
    final theme = OneUiTheme.of(context);
    final colors = theme.colorScheme;
    final sesl = widget.style == OneUiTimePickerStyle.sesl;
    final shortest = MediaQuery.sizeOf(context).shortestSide;
    final seslHeight = shortest >= 360 ? 164.0 : 144.0;
    // sesl_time_picker_spinner_dialog applies these margins around the
    // wheel group, between the optional heading and the footer.
    final hasFooter =
        widget.showActions &&
        (widget.onCancel != null || widget.onDone != null);
    final wheelWidth = switch (widget.style) {
      OneUiTimePickerStyle.sesl when shortest >= 673 => 340.0,
      OneUiTimePickerStyle.sesl when shortest >= 480 => 300.0,
      _ => widget._alarm ? 748 / 3 : double.infinity,
    };
    final hours = List.generate(
      widget.use24HourFormat ? 24 : 12,
      (i) => widget.use24HourFormat
          ? i.toString().padLeft(2, '0')
          : (i + 1).toString(),
    );
    final minutes = [
      for (var i = 0; i < 60; i += widget.minuteInterval)
        i.toString().padLeft(2, '0'),
    ];
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 412),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: widget._alarm
              ? null
              : sesl
              ? pickerSurface(colors)
              : colors.containerBackground,
          borderRadius: BorderRadius.circular(sesl ? 26 : 28),
        ),
        child: Padding(
          padding: sesl
              ? EdgeInsets.fromLTRB(
                  0,
                  widget.title == null ? 18 : 20,
                  0,
                  hasFooter
                      ? AlertSpacing.forWindow(MediaQuery.sizeOf(context))
                            .actionsBottom
                      : 16,
                )
              : const EdgeInsets.all(20),
          child: DefaultTextStyle(
            style: theme.textTheme.body.copyWith(color: colors.onSurface),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.title != null) ...[
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: sesl ? 20 : 0),
                    child: Text(
                      widget.title!,
                      style: sesl
                          ? dialogHeading(theme)
                          : theme.textTheme.heading,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  SizedBox(height: sesl ? 18 : 16),
                ],
                Align(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: wheelWidth),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final scale = math.min(
                          1.0,
                          constraints.maxWidth /
                              (widget._alarm
                                  ? 748 / 3
                                  : widget.use24HourFormat
                                  ? 220
                                  : 330),
                        );
                        final extent = sesl
                            ? seslHeight / 3
                            : (widget._alarm ? 229 / 3 : 82.0) * scale;
                        final wheelHeight = widget._alarm
                            ? 725 / 3 * scale
                            : extent * 3;
                        final usesSystemDigits =
                            widget._alarm &&
                            theme.fontFamily ==
                                OneUiTypography.defaultFontFamily;
                        final digits = sesl
                            ? const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w600,
                                fontFeatures: [FontFeature.tabularFigures()],
                              )
                            : TextStyle(
                                fontFamily: usesSystemDigits
                                    ? OneUiTypography.fixedNumericFontFamily
                                    : null,
                                fontFamilyFallback: usesSystemDigits
                                    ? const [
                                        OneUiTypography.numericFontFamily,
                                        ...OneUiTypography.fontFamilyFallback,
                                      ]
                                    : null,
                                fontSize:
                                    (usesSystemDigits
                                        ? 48
                                        : widget._alarm
                                        ? 47.7
                                        : 66) *
                                    scale,
                                height: widget._alarm ? 1 : null,
                                fontWeight: usesSystemDigits
                                    ? FontWeight.w600
                                    : widget._alarm
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                fontVariations: usesSystemDigits
                                    ? const [FontVariation('wght', 600)]
                                    : null,
                                letterSpacing: usesSystemDigits
                                    ? -.24 * scale
                                    : null,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              );
                        final options = sesl
                            ? null
                            : TextStyle(fontSize: 42 * scale);
                        Widget timeWheel({
                          required Key key,
                          required List<String> items,
                          required int initialIndex,
                          required String label,
                          required bool looping,
                          required ValueChanged<int> onChanged,
                        }) {
                          return widget._alarm
                              ? OneUiWheelPicker._alarm(
                                  key: key,
                                  items: items,
                                  initialIndex: initialIndex,
                                  looping: looping,
                                  semanticLabel: label,
                                  itemExtent: extent,
                                  height: wheelHeight,
                                  selectedTextStyle: digits,
                                  onSelectedItemChanged: onChanged,
                                )
                              : OneUiWheelPicker(
                                  key: key,
                                  items: items,
                                  initialIndex: initialIndex,
                                  looping: looping,
                                  semanticLabel: label,
                                  itemExtent: extent,
                                  height: wheelHeight,
                                  selectedTextStyle: digits,
                                  unselectedTextStyle: options,
                                  onSelectedItemChanged: onChanged,
                                );
                        }

                        // sesl_time_picker_spinner and the non-dateTimeMode
                        // branch of Clock's SeslTimePicker delegate (v1.j).
                        final fullDay = widget.use24HourFormat;
                        final outer = sesl
                            ? spinnerShares(
                                (constraints.maxWidth *
                                        MediaQuery.devicePixelRatioOf(context))
                                    .round(),
                                fullDay
                                    ? const [560, 3080, 560]
                                    : widget.periodOnLeft
                                    ? const [270, 1260, 2700, 270]
                                    : const [270, 2700, 1260, 270],
                              )
                            : null;
                        final inner = outer == null
                            ? null
                            : spinnerShares(
                                outer[!fullDay && widget.periodOnLeft ? 2 : 1],
                                fullDay
                                    ? const [1260, 560, 1260]
                                    : const [1260, 180, 1260],
                              );
                        final period = Expanded(
                          flex: outer == null || fullDay
                              ? 3
                              : outer[widget.periodOnLeft ? 1 : 2],
                          child: OneUiWheelPicker(
                            key: const ValueKey('one-ui-period-wheel'),
                            items: const ['am', 'pm'],
                            initialIndex: _time.isPm ? 1 : 0,
                            semanticLabel: 'Period',
                            itemExtent: extent,
                            height: wheelHeight,
                            selectedTextStyle: sesl
                                ? const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w600,
                                  )
                                : TextStyle(fontSize: 52 * scale),
                            unselectedTextStyle: options,
                            onSelectedItemChanged: (index) => _update(
                              _time.replacing(
                                hour: _time.hour % 12 + index * 12,
                              ),
                            ),
                          ),
                        );
                        return Directionality(
                          textDirection: TextDirection.ltr,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              if (widget.showSelectionOverlay)
                                Container(
                                  key: const ValueKey(
                                    'one-ui-time-selection-overlay',
                                  ),
                                  height: extent,
                                  decoration: BoxDecoration(
                                    color: colors.component.withValues(
                                      alpha: .24,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                              Row(
                                children: [
                                  if (outer != null) Spacer(flex: outer.first),
                                  if (!widget.use24HourFormat &&
                                      widget.periodOnLeft)
                                    period,
                                  Expanded(
                                    flex: inner?.first ?? 4,
                                    child: timeWheel(
                                      key: ValueKey(
                                        'one-ui-hour-wheel-${widget.use24HourFormat}',
                                      ),
                                      items: hours,
                                      initialIndex: widget.use24HourFormat
                                          ? _time.hour
                                          : _time.hourOfPeriod - 1,
                                      looping: true,
                                      label: 'Hour',
                                      onChanged: (index) => _update(
                                        _time.replacing(
                                          hour: widget.use24HourFormat
                                              ? index
                                              : (index + 1) % 12 +
                                                    (_time.isPm ? 12 : 0),
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (widget._alarm)
                                    SizedBox(
                                      width: 136 / 3 * scale,
                                      child: Transform.translate(
                                        offset: Offset(0, -3.6 * scale),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            for (var i = 0; i < 2; i++) ...[
                                              if (i > 0)
                                                SizedBox(height: 11 * scale),
                                              SizedBox.square(
                                                dimension: 7.2 * scale,
                                                child: DecoratedBox(
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color:
                                                        colors.brightness ==
                                                            Brightness.light
                                                        ? OneUiColors
                                                              .darkBackground
                                                        : colors.onSurface,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    )
                                  else if (inner != null)
                                    Expanded(
                                      flex: inner[1],
                                      child: const Center(
                                        child: Padding(
                                          padding: EdgeInsets.only(bottom: 6),
                                          child: Text(
                                            ':',
                                            style: TextStyle(
                                              fontSize: 32,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                        ),
                                      ),
                                    )
                                  else
                                    Text(':', style: digits),
                                  Expanded(
                                    flex: inner?.last ?? 4,
                                    child: timeWheel(
                                      key: ValueKey(
                                        'one-ui-minute-wheel-${widget.minuteInterval}',
                                      ),
                                      items: minutes,
                                      initialIndex:
                                          _time.minute ~/ widget.minuteInterval,
                                      looping: minutes.length > 1,
                                      label: 'Minute',
                                      onChanged: (index) => _update(
                                        _time.replacing(
                                          minute: index * widget.minuteInterval,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (!widget.use24HourFormat &&
                                      !widget.periodOnLeft)
                                    period,
                                  if (outer != null) Spacer(flex: outer.last),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
                if (hasFooter) ...[
                  SizedBox(height: sesl ? 16 : 20),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: sesl ? 24 : 0),
                    child: DialogActions(
                      sesl: sesl,
                      horizontalMinHeight: sesl ? 36 : 44,
                      actions: [
                        OneUiDialogAction(
                          label: widget.cancelLabel,
                          onPressed: widget.onCancel,
                        ),
                        OneUiDialogAction(
                          label: widget.doneLabel,
                          onPressed: widget.onDone == null
                              ? null
                              : () => widget.onDone!(_time),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens a bottom-aligned time picker and returns the time on confirmation.
///
/// The result always stores an hour from 0 to 23, regardless of [use24HourFormat].
/// An [initialTime] between minute stops is rounded down to the nearest
/// available stop for [minuteInterval]. Cancellation returns null.
Future<OneUiTimeOfDay?> showOneUiTimePicker({
  required BuildContext context,
  required OneUiTimeOfDay initialTime,
  OneUiTimePickerStyle style = OneUiTimePickerStyle.standard,
  bool use24HourFormat = false,
  int minuteInterval = 1,
  String? title,
  bool periodOnLeft = false,
  bool showSelectionOverlay = false,
  bool barrierDismissible = true,
}) {
  assert(minuteInterval >= 1 && minuteInterval <= 60);
  return showPickerDialog<OneUiTimeOfDay>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: 'Dismiss time picker',
    builder: (context) => OneUiTimePicker(
      initialTime: initialTime,
      style: style,
      use24HourFormat: use24HourFormat,
      minuteInterval: minuteInterval,
      title: title,
      periodOnLeft: periodOnLeft,
      showSelectionOverlay: showSelectionOverlay,
      onCancel: () => Navigator.of(context).pop(),
      onDone: (time) => Navigator.of(context).pop(time),
    ),
  );
}
