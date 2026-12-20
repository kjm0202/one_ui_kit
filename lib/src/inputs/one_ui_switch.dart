import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../foundation/control_scope.dart';
import '../foundation/foundation.dart';
import 'slider_gesture_detector.dart';

/// A controlled One UI pill switch.
///
/// Store the setting in the parent and pass the updated value back on
/// rebuild. A localized label helps a screen reader describe the setting.
///
/// ```dart
/// class NotificationsSwitch extends StatefulWidget {
///   const NotificationsSwitch({super.key});
///
///   @override
///   State<NotificationsSwitch> createState() => _NotificationsSwitchState();
/// }
///
/// class _NotificationsSwitchState extends State<NotificationsSwitch> {
///   bool _enabled = false;
///
///   @override
///   Widget build(BuildContext context) => OneUiSwitch(
///     value: _enabled,
///     onChanged: (value) => setState(() => _enabled = value),
///     semanticsLabel: 'Allow notifications',
///   );
/// }
/// ```
class OneUiSwitch extends StatefulWidget {
  /// Creates a controlled switch. Rebuild with the value reported by
  /// [onChanged] to keep the thumb in sync.
  const OneUiSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
    this.inactiveColor,
    this.compact = false,
    this.semanticsLabel,
    this.focusNode,
    this.autofocus = false,
  });

  /// Whether the switch is on.
  final bool value;

  /// Reports the requested on or off state. A null callback disables
  /// interaction.
  final ValueChanged<bool>? onChanged;

  /// Track color when on. Defaults to the theme accent.
  final Color? activeColor;

  /// Track color override when off.
  final Color? inactiveColor;

  /// Uses the Galaxy Clock thumb compression motion on the SESL track.
  final bool compact;

  /// Accessible name of the setting controlled by this switch.
  final String? semanticsLabel;

  /// Optional caller-owned focus node for keyboard interaction.
  final FocusNode? focusNode;

  /// Requests initial keyboard focus for the enabled switch.
  final bool autofocus;

  @override
  State<OneUiSwitch> createState() => _OneUiSwitchState();
}

class _OneUiSwitchState extends State<OneUiSwitch>
    with SingleTickerProviderStateMixin {
  late final _position = AnimationController(
    vsync: this,
    value: widget.value ? 1 : 0,
  );
  bool _pressed = false;
  bool _focused = false;
  bool _dragging = false;
  double _lastX = 0;
  double _thresholdTravel = 0;
  late Duration _duration;
  bool _parentEnabled = true;
  bool get _enabled => _parentEnabled && widget.onChanged != null;

  void _toggle() {
    if (_enabled) widget.onChanged!(!widget.value);
  }

  void _press(bool value) => setState(() => _pressed = value);

  void _settle() {
    final target = widget.value ? 1.0 : 0.0;
    if (_duration == Duration.zero || _position.value == target) {
      _position.value = target;
    } else {
      _position.animateTo(
        target,
        duration: _duration,
        curve: OneUiMotion.standard,
      );
    }
  }

  void _endDrag() {
    if (!_dragging) return;
    setState(() {
      _dragging = false;
      _pressed = false;
    });
    _settle();
  }

  void _cancelIfDisabled() {
    if (_enabled) return;
    _pressed = false;
    if (_dragging) {
      _dragging = false;
      _settle();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _duration = OneUiMotion.resolveDuration(
      context,
      const Duration(milliseconds: 300),
    );
    _parentEnabled = ControlScope.enabledOf(context);
    _cancelIfDisabled();
    if (!_dragging && _duration == Duration.zero) _settle();
  }

  @override
  void didUpdateWidget(OneUiSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    _cancelIfDisabled();
    if (!_dragging && oldWidget.value != widget.value) {
      _settle();
    }
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = OneUiTheme.of(context).colorScheme;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    const trackWidth = 32.0;
    const trackHeight = 20.0;
    const inset = 2.0;
    const thumbSize = 16.0;
    final direction = rtl ? -1.0 : 1.0;
    final travel = trackWidth - trackHeight;
    final press = _pressed && _duration != Duration.zero;
    final dark = colors.brightness == Brightness.dark;
    final disabled = _parentEnabled && !_enabled;
    final thumb = BoxDecoration(
      color: disabled && dark
          ? const Color(0xFF858585)
          : const Color(0xFFFCFCFF),
      borderRadius: OneUiRadius.pillBorder,
    );
    final inactive =
        widget.inactiveColor ??
        (colors.brightness == Brightness.dark
            ? const Color(0xFF636368)
            : const Color(0xFFA3A3A7));
    final offTrack = !disabled
        ? inactive
        : widget.inactiveColor != null
        ? inactive.withValues(alpha: inactive.a * .4)
        : dark
        ? const Color(0x66636368)
        : const Color(0x6699999E);
    final active = widget.activeColor ?? colors.primary;
    final onTrack = !disabled
        ? active
        : active.withValues(alpha: active.a * .4);
    return Semantics(
      container: true,
      label: widget.semanticsLabel,
      toggled: widget.value,
      enabled: _enabled,
      onTap: _enabled ? _toggle : null,
      child: FocusableActionDetector(
        enabled: _enabled,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        mouseCursor: _enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _toggle();
              return null;
            },
          ),
        },
        child: SliderGestureDetector(
          enabled: _enabled,
          onTap: (_) {
            _press(false);
            _toggle();
          },
          onTapDown: (_) => _press(true),
          onTapCancel: () {
            if (!_dragging) _press(false);
          },
          onDragDown: (point) => _lastX = point.dx,
          onDragStart: (point) => setState(() {
            // Preserve the currently visible position on takeover. Include
            // the movement used to win the gesture only when choosing the
            // final value, so a short, deliberate swipe can still toggle.
            _position.stop();
            _thresholdTravel = point.dx - _lastX;
            _lastX = point.dx;
            _dragging = true;
            _pressed = true;
          }),
          onDragUpdate: (point) {
            final delta = point.dx - _lastX;
            _lastX = point.dx;
            if (delta * _thresholdTravel < 0) _thresholdTravel = 0;
            _position.value += delta * direction / travel;
          },
          onDragEnd: (velocity) {
            if (!_dragging) return;
            final projected =
                _position.value + _thresholdTravel * direction / travel;
            final next = velocity.abs() > 150
                ? velocity * direction > 0
                : projected >= .5;
            _endDrag();
            if (_enabled && next != widget.value) widget.onChanged!(next);
          },
          onDragCancel: _endDrag,
          child: Opacity(
            opacity: 1,
            child: SizedBox(
              width: 50,
              height: 44,
              child: Center(
                child: AnimatedBuilder(
                  animation: _position,
                  builder: (context, _) {
                    final thumbLayers = Stack(
                      clipBehavior: Clip.none,
                      fit: StackFit.expand,
                      children: [
                        if (!disabled)
                          Positioned.fill(
                            left: -2,
                            right: -2,
                            top: -2,
                            bottom: -2,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: OneUiRadius.pillBorder,
                                border: Border.all(
                                  width: 2,
                                  color: Color.lerp(
                                    dark
                                        ? const Color(0xFF8F8F8F)
                                        : const Color(0xFF8C8C8C),
                                    active,
                                    _position.value,
                                  )!,
                                ),
                              ),
                            ),
                          ),
                        DecoratedBox(decoration: thumb),
                      ],
                    );
                    final thumbWidget = widget.compact
                        ? AnimatedScale(
                            scale: press ? .8 : 1,
                            duration: OneUiMotion.resolveDuration(
                              context,
                              const Duration(milliseconds: 200),
                            ),
                            curve: Curves.easeInOut,
                            child: SizedBox.square(
                              dimension: thumbSize,
                              child: thumbLayers,
                            ),
                          )
                        : AnimatedContainer(
                            duration: OneUiMotion.resolveDuration(
                              context,
                              OneUiMotion.fast,
                            ),
                            curve: OneUiMotion.standard,
                            width: press ? thumbSize + 3 : thumbSize,
                            height: thumbSize,
                            child: thumbLayers,
                          );
                    return AnimatedContainer(
                      duration: _dragging
                          ? Duration.zero
                          : OneUiMotion.resolveDuration(
                              context,
                              const Duration(milliseconds: 150),
                            ),
                      curve: OneUiMotion.standard,
                      width: trackWidth,
                      height: trackHeight,
                      decoration: BoxDecoration(
                        color: Color.lerp(
                          offTrack,
                          onTrack,
                          _dragging ? _position.value : (widget.value ? 1 : 0),
                        ),
                        borderRadius: OneUiRadius.pillBorder,
                        border: _focused && _enabled
                            ? Border.all(color: colors.onSurface, width: 1)
                            : null,
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(inset),
                        child: Align(
                          alignment: AlignmentDirectional(
                            _position.value * 2 - 1,
                            0,
                          ),
                          child: thumbWidget,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
